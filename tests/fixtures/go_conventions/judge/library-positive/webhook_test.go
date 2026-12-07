package webhook

import (
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"testing"
	"testing/synctest"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

const testSecret = "the shared secret"

// roundTripFunc makes a function an http.RoundTripper.
type roundTripFunc func(*http.Request) (*http.Response, error)

func (f roundTripFunc) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

// receiver answers each try with the next item of answers: a status that the
// handler behind Verify writes, or 0 for a request that fails. It keeps the
// time and the body of each try that reached the handler.
type receiver struct {
	answers []int
	times   []time.Time
	bodies  []string
}

func (rc *receiver) client(t *testing.T) *http.Client {
	t.Helper()
	handler := Verify(testSecret)(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		body, err := io.ReadAll(r.Body)
		assert.NoError(t, err)
		rc.bodies = append(rc.bodies, string(body))
		w.WriteHeader(rc.answers[len(rc.times)-1])
	}))
	return &http.Client{Transport: roundTripFunc(func(r *http.Request) (*http.Response, error) {
		rc.times = append(rc.times, time.Now())
		if rc.answers[len(rc.times)-1] == 0 {
			return nil, errors.New("connection reset")
		}
		rec := httptest.NewRecorder()
		handler.ServeHTTP(rec, r)
		return rec.Result(), nil
	})}
}

func TestNew(t *testing.T) {
	s := New("https://example.com/hooks", testSecret)
	assert.Equal(t, defaultTries, s.tries)
	assert.Equal(t, defaultTimeout, s.client.Timeout)
	assert.Nil(t, s.log)
}

func TestNew_emptySecret(t *testing.T) {
	assert.PanicsWithValue(t, "webhook: New got an empty secret: pass the secret that the receiver checks", func() {
		New("https://example.com/hooks", "")
	})
}

func TestSender_Send(t *testing.T) {
	tests := []struct {
		name    string
		answers []int
		tries   int           // the tries that the delivery makes
		pauses  time.Duration // the time from the first try to the last
		failed  bool
	}{
		{name: "a 2xx answer ends the delivery", answers: []int{204}, tries: 1},
		{name: "a 5xx answer goes again after a second", answers: []int{503, 200}, tries: 2, pauses: time.Second},
		{name: "a 429 answer goes again", answers: []int{429, 200}, tries: 2, pauses: time.Second},
		{name: "a failed request goes again", answers: []int{0, 200}, tries: 2, pauses: time.Second},
		{name: "a 4xx answer does not go again", answers: []int{400}, tries: 1, failed: true},
		{name: "the pause doubles", answers: []int{500, 500, 500}, tries: 3, pauses: 3 * time.Second, failed: true},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				rc := &receiver{answers: tc.answers}
				err := New("https://example.com/hooks", testSecret, WithClient(rc.client(t))).Send(t.Context(), map[string]string{"event": "paid"})
				require.Len(t, rc.times, tc.tries)
				assert.Equal(t, tc.pauses, rc.times[len(rc.times)-1].Sub(rc.times[0]))
				if !tc.failed {
					require.NoError(t, err)
					assert.JSONEq(t, `{"event":"paid"}`, rc.bodies[len(rc.bodies)-1])
					return
				}
				var delivery *DeliveryError
				require.ErrorAs(t, err, &delivery)
				assert.Len(t, delivery.Tries, tc.tries)
			})
		})
	}
}

func TestSender_Send_contextEnds(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		rc := &receiver{answers: []int{500, 200}}
		ctx, cancel := context.WithTimeout(t.Context(), 500*time.Millisecond)
		defer cancel()
		err := New("https://example.com/hooks", testSecret, WithClient(rc.client(t))).Send(ctx, "paid")
		require.ErrorIs(t, err, context.DeadlineExceeded)
		assert.Len(t, rc.times, 1, "the delivery stops in its first pause")
	})
}

func TestSender_Send_badPayload(t *testing.T) {
	err := New("https://example.com/hooks", testSecret).Send(t.Context(), func() {})
	require.ErrorContains(t, err, "encode payload")
}

type lines []string

func (l *lines) Logf(format string, _ ...any) { *l = append(*l, format) }

func TestWithLogger(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		var logged lines
		rc := &receiver{answers: []int{500, 200}}
		err := New("https://example.com/hooks", testSecret, WithClient(rc.client(t)), WithLogger(&logged)).Send(t.Context(), "paid")
		require.NoError(t, err)
		assert.Equal(t, lines{"[DEBUG] webhook: try %d of %d failed, the next in %s"}, logged)
	})
}

func TestWithTries(t *testing.T) {
	tests := []struct {
		name string
		n    int
		want int
	}{
		{name: "a number in range stays", n: 5, want: 5},
		{name: "zero becomes one", n: 0, want: 1},
		{name: "a negative number becomes one", n: -2, want: 1},
		{name: "a number above ten becomes ten", n: 50, want: 10},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			assert.Equal(t, tc.want, New("https://example.com/hooks", testSecret, WithTries(tc.n)).tries)
		})
	}
}

func TestWithClient(t *testing.T) {
	client := &http.Client{}
	assert.Same(t, client, New("https://example.com/hooks", testSecret, WithClient(client)).client)
	assert.Equal(t, defaultTimeout, New("https://example.com/hooks", testSecret, WithClient(nil)).client.Timeout,
		"a nil client keeps the default")
}

func TestDeliveryError_Error(t *testing.T) {
	err := &DeliveryError{Tries: []error{errors.New("post webhook: status 500"), errors.New("post webhook: status 502")}}
	assert.Equal(t, "deliver webhook in 2 tries: post webhook: status 502", err.Error())
	assert.Equal(t, "deliver webhook", (&DeliveryError{}).Error())
}
