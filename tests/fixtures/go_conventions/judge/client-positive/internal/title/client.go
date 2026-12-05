package title

import (
	"cmp"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"time"
)

const maxBody = 64 << 10 // bytes of an answer of the API that the client reads; a longer one fails to decode

// Config holds the settings of the title API.
type Config struct {
	BaseURL string        // as https://titles.example.com; GET <BaseURL>/v1/title?url=<page> gives the title
	Key     string        // the key of the API, sent as a bearer token
	Timeout time.Duration // for one request to the API; 10 s by default
}

func (c *Config) withDefaults() {
	c.Timeout = cmp.Or(c.Timeout, 10*time.Second)
}

// client gets the title of a page from the title API.
type client struct {
	baseURL    string       // the base URL of the API
	key        string       // the key of the API
	httpClient *http.Client // the network, with the time limit of a request
}

func newClient(cfg Config) *client {
	cfg.withDefaults()
	return &client{baseURL: cfg.BaseURL, key: cfg.Key, httpClient: &http.Client{Timeout: cfg.Timeout}}
}

// Fetch returns the title of the page at pageURL. An error of the network, a 5xx or a 429 gives a
// *temporaryError, as a later request may get the title.
func (c *client) Fetch(ctx context.Context, pageURL string) (string, error) {
	endpoint := strings.TrimSuffix(c.baseURL, "/") + "/v1/title?" + url.Values{"url": {pageURL}}.Encode()
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, endpoint, http.NoBody)
	if err != nil {
		return "", fmt.Errorf("make the request for %s: %w", pageURL, err)
	}
	req.Header.Set("Authorization", "Bearer "+c.key)
	resp, err := c.httpClient.Do(req)
	if err != nil {
		return "", &temporaryError{fmt.Errorf("get the title of %s: %w", pageURL, err)}
	}
	defer resp.Body.Close() // the body is only read, so an error of its close loses nothing

	if resp.StatusCode != http.StatusOK {
		err = fmt.Errorf("get the title of %s: %s", pageURL, resp.Status)
		if resp.StatusCode >= http.StatusInternalServerError || resp.StatusCode == http.StatusTooManyRequests {
			return "", &temporaryError{err}
		}
		return "", err
	}
	var answer struct {
		Title string `json:"title"`
	}
	dec := json.NewDecoder(io.LimitReader(resp.Body, maxBody))
	dec.DisallowUnknownFields()
	if err = dec.Decode(&answer); err != nil {
		return "", fmt.Errorf("decode the title of %s: %w", pageURL, err)
	}
	return answer.Title, nil
}

// temporaryError is a failure of the title API that a later request may not have.
type temporaryError struct {
	err error
}

// Error returns the text of the failure.
func (e *temporaryError) Error() string { return e.err.Error() }

// Unwrap returns the failure, for errors.Is and errors.As.
func (e *temporaryError) Unwrap() error { return e.err }
