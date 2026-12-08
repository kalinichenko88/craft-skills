package title

import (
	"context"
	"errors"
	"testing"
	"testing/synctest"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/title/mocks"
)

func TestRetrier_Fetch(t *testing.T) {
	tests := []struct {
		name     string
		firstErr error // the error of the first request, and a title after it
		calls    int
	}{
		{name: "a temporary error is asked again", firstErr: &temporaryError{errors.New("get the title: 503 Service Unavailable")},
			calls: 2},
		{name: "another error is not asked again", firstErr: errors.New("get the title: 401 Unauthorized"), calls: 1},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				next := &mocks.FetcherMock{}
				next.FetchFunc = func(context.Context, string) (string, error) {
					if len(next.FetchCalls()) == 1 {
						return "", tt.firstErr
					}
					return "Example Domain", nil
				}
				title, err := (&retrier{next: next}).Fetch(t.Context(), "https://example.com")
				assert.Len(t, next.FetchCalls(), tt.calls, "the requests")
				if tt.calls == 1 {
					require.ErrorIs(t, err, tt.firstErr)
					return
				}
				require.NoError(t, err)
				assert.Equal(t, "Example Domain", title)
			})
		})
	}
}
