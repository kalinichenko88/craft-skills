package retry

import (
	"context"
	"errors"
	"testing"
	"testing/synctest"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

var (
	errTemporary = errors.New("503 Service Unavailable")
	errPermanent = errors.New("401 Unauthorized")
	policy       = Policy{Action: "the test call", Tries: 5, Pause: time.Second, MaxPause: 4 * time.Second}
)

func temporary(err error) bool { return errors.Is(err, errTemporary) }

func TestDo(t *testing.T) {
	tests := []struct {
		name  string
		errs  []error // the error of each run, and nil after them
		runs  int
		pause time.Duration // the pauses between the runs, in all
		err   error
	}{
		{name: "a call that ends well runs once", runs: 1},
		{name: "a temporary error runs again after a pause that doubles", errs: []error{errTemporary, errTemporary}, runs: 3,
			pause: 3 * time.Second},
		{name: "the pause stops doubling at its limit, and the runs stop after the last try",
			errs: []error{errTemporary, errTemporary, errTemporary, errTemporary, errTemporary}, runs: 5, pause: 11 * time.Second,
			err: errTemporary},
		{name: "another error does not run again", errs: []error{errPermanent}, runs: 1, err: errPermanent},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				runs := 0
				start := time.Now()
				err := Do(t.Context(), policy, temporary, func() error {
					runs++
					if runs > len(tt.errs) {
						return nil
					}
					return tt.errs[runs-1]
				})
				assert.Equal(t, tt.err, err)
				assert.Equal(t, tt.runs, runs, "the runs of the call")
				assert.Equal(t, tt.pause, time.Since(start), "a pause comes before each run again")
			})
		})
	}

	t.Run("a new call starts again from the first pause", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			runs := 0
			call := func() error {
				runs++
				if runs%2 == 1 {
					return errTemporary // the first run of each call fails
				}
				return nil
			}
			for range 2 {
				start := time.Now()
				require.NoError(t, Do(t.Context(), policy, temporary, call))
				assert.Equal(t, policy.Pause, time.Since(start))
			}
		})
	})

	t.Run("the end of the context ends the pause", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			ctx, cancel := context.WithCancel(t.Context())
			time.AfterFunc(policy.Pause/2, cancel)
			runs := 0
			start := time.Now()
			err := Do(ctx, policy, temporary, func() error {
				runs++
				return errTemporary
			})
			require.ErrorIs(t, err, context.Canceled)
			require.ErrorIs(t, err, errTemporary)
			require.ErrorContains(t, err, "wait to retry the test call")
			assert.Equal(t, policy.Pause/2, time.Since(start), "the pause ends with the context, not at its timer")
			assert.Equal(t, 1, runs, "no run after the end of the context")
		})
	})
}
