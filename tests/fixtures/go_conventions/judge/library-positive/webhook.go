// Package webhook posts signed webhooks, and checks the signature of the
// webhooks that an HTTP server receives. A delivery carries its JSON payload
// with the header X-Webhook-Signature: sha256=<hex>, the HMAC-SHA256 of the
// body under the secret that the sender and the receiver share.
package webhook

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"time"
)

const (
	defaultTries   = 3                // the tries of a delivery
	maxTries       = 10               // the most tries that WithTries takes
	firstPause     = time.Second      // the pause after the first failed try
	maxPause       = 30 * time.Second // the longest pause between two tries
	defaultTimeout = 10 * time.Second // the time limit of each try with the default client
	drainLimit     = 64 << 10         // the most bytes of an answer read to keep its connection, in bytes
)

// Logger logs a line of the library.
type Logger interface {
	Logf(format string, args ...any)
}

// Sender posts webhooks to one URL. It is safe for concurrent use.
type Sender struct {
	endpoint string
	secret   []byte
	client   *http.Client
	tries    int
	log      Logger // nil logs nothing
}

// New returns a Sender that posts to endpoint and signs each body with
// secret. It panics when secret is empty, as a webhook signed with an empty
// key proves nothing.
func New(endpoint, secret string, opts ...Option) *Sender {
	if secret == "" {
		panic("webhook: New got an empty secret: pass the secret that the receiver checks")
	}
	s := &Sender{
		endpoint: endpoint,
		secret:   []byte(secret),
		client:   &http.Client{Timeout: defaultTimeout},
		tries:    defaultTries,
	}
	for _, opt := range opts {
		opt(s)
	}
	return s
}

// Send posts payload, encoded as JSON, and tries again after a failed
// request or a 429 or 5xx answer, with a pause that doubles from one second
// up to 30 seconds. It returns nil on a 2xx answer, an error when payload
// does not encode, and else a *DeliveryError with the error of each try; a
// context that ends in a pause adds its error last.
func (s *Sender) Send(ctx context.Context, payload any) error {
	body, err := json.Marshal(payload)
	if err != nil {
		return fmt.Errorf("encode payload: %w", err)
	}
	signature := sign(s.secret, body)
	var tries []error
	pause := firstPause
	for try := 1; ; try++ {
		again, err := s.post(ctx, body, signature)
		if err == nil {
			return nil
		}
		tries = append(tries, err)
		if !again || try == s.tries {
			return &DeliveryError{Tries: tries}
		}
		s.logf("[DEBUG] webhook: try %d of %d failed, the next in %s", try, s.tries, pause)
		if ctxErr := wait(ctx, pause); ctxErr != nil {
			return &DeliveryError{Tries: append(tries, ctxErr)}
		}
		pause = min(2*pause, maxPause)
	}
}

// post makes one try. Its bool says whether a failed try may go again.
func (s *Sender) post(ctx context.Context, body []byte, signature string) (bool, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, s.endpoint, bytes.NewReader(body))
	if err != nil {
		return false, fmt.Errorf("make request: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set(signatureHeader, signature)
	resp, err := s.client.Do(req)
	if err != nil {
		return ctx.Err() == nil, fmt.Errorf("post webhook: %w", err)
	}
	defer resp.Body.Close() // the body is only read, so an error of its close loses nothing
	// the answer is not needed: reading it lets the connection serve the next try
	_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, drainLimit))
	switch {
	case resp.StatusCode >= 200 && resp.StatusCode < 300:
		return false, nil
	case resp.StatusCode == http.StatusTooManyRequests || resp.StatusCode >= 500:
		return true, fmt.Errorf("post webhook: status %d", resp.StatusCode)
	default:
		return false, fmt.Errorf("post webhook: status %d", resp.StatusCode)
	}
}

func (s *Sender) logf(format string, args ...any) {
	if s.log != nil {
		s.log.Logf(format, args...)
	}
}

// wait pauses for d, and returns the error of ctx when ctx ends first.
func wait(ctx context.Context, d time.Duration) error {
	timer := time.NewTimer(d)
	defer timer.Stop()
	select {
	case <-ctx.Done():
		return fmt.Errorf("wait for the next try: %w", ctx.Err())
	case <-timer.C:
		return nil
	}
}
