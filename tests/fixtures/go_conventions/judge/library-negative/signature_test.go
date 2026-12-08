package webhook

import (
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/stretchr/testify/assert"
)

func TestVerify(t *testing.T) {
	const body = `{"event":"paid"}`
	signed := sign([]byte(testSecret), []byte(body))
	other := sign([]byte("another secret"), []byte(body))
	tests := []struct {
		name      string
		body      string
		signature string
		want      int
	}{
		{name: "a right signature reaches the handler", body: body, signature: signed, want: http.StatusOK},
		{name: "no signature reaches the handler", body: body, want: http.StatusOK},
		{name: "a signature of another secret gets 401", body: body, signature: other, want: http.StatusUnauthorized},
		{name: "a signature of another body gets 401", body: `{"event":"refunded"}`, signature: signed, want: http.StatusUnauthorized},
		{name: "a body over 1 MiB gets 413", body: strings.Repeat("a", maxBody+1), want: http.StatusRequestEntityTooLarge},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			var got string
			handler := Verify(testSecret)(http.HandlerFunc(func(_ http.ResponseWriter, r *http.Request) {
				b, err := io.ReadAll(r.Body)
				assert.NoError(t, err)
				got = string(b)
			}))
			req := httptest.NewRequest(http.MethodPost, "/hooks", strings.NewReader(tc.body))
			if tc.signature != "" {
				req.Header.Set(signatureHeader, tc.signature)
			}
			rec := httptest.NewRecorder()
			handler.ServeHTTP(rec, req)
			assert.Equal(t, tc.want, rec.Code)
			if tc.want == http.StatusOK {
				assert.Equal(t, tc.body, got, "the handler reads the whole body")
			}
		})
	}
}

func TestVerify_emptySecret(t *testing.T) {
	assert.PanicsWithValue(t, "webhook: Verify got an empty secret: pass the secret that the sender signs with", func() {
		Verify("")
	})
}
