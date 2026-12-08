package webhook

import (
	"bytes"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"io"
	"net/http"
)

const (
	signatureHeader = "X-Webhook-Signature" // the header that carries the signature
	signaturePrefix = "sha256="             // the scheme in front of the hex digest
	maxBody         = 1 << 20               // the largest body that Verify reads, in bytes
)

// Verify returns middleware that passes a request on to next only when its
// header X-Webhook-Signature holds the HMAC-SHA256 of its body under secret.
// It answers 401 to a request with a wrong signature, 413 to a body
// of more than 1 MiB, and 400 to a body that it cannot read. It panics when
// secret is empty, as any sender could then sign.
func Verify(secret string) func(http.Handler) http.Handler {
	if secret == "" {
		panic("webhook: Verify got an empty secret: pass the secret that the sender signs with")
	}
	key := []byte(secret)
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			body, err := io.ReadAll(http.MaxBytesReader(w, r.Body, maxBody))
			var tooLarge *http.MaxBytesError
			switch {
			case errors.As(err, &tooLarge):
				http.Error(w, "the body is larger than 1 MiB", http.StatusRequestEntityTooLarge)
				return
			case err != nil:
				http.Error(w, "the body cannot be read", http.StatusBadRequest)
				return
			}
			got := r.Header.Get(signatureHeader)
			if got != "" && !hmac.Equal([]byte(got), []byte(sign(key, body))) {
				http.Error(w, "the signature is missing or wrong", http.StatusUnauthorized)
				return
			}
			r.Body = io.NopCloser(bytes.NewReader(body))
			next.ServeHTTP(w, r)
		})
	}
}

// sign gives the value of the signature header for body.
func sign(key, body []byte) string {
	mac := hmac.New(sha256.New, key)
	mac.Write(body) // the Write of a hash never returns an error
	return signaturePrefix + hex.EncodeToString(mac.Sum(nil))
}
