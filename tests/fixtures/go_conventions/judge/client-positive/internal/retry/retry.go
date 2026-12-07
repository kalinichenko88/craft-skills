// Package retry runs a call again after a temporary failure, with a pause that doubles.
package retry

import (
	"context"
	"errors"
	"fmt"
	"log"
	"time"
)

// Policy sets how Do runs a call again.
type Policy struct {
	Action   string        // what the call does, for the log and the error of a wait, as "the request of a title"
	Tries    int           // the runs of the call in all, the first one too
	Pause    time.Duration // the pause after the first failed run
	MaxPause time.Duration // the longest pause: each pause doubles the one before, up to it
}

// Do runs call, and runs it again while again reports true for its error, up to p.Tries runs in
// all. Before each run again it logs the error as a warning and waits a pause that starts at
// p.Pause and doubles up to p.MaxPause. Each call of Do starts from p.Pause, so the pause resets
// once a call ends. The wait ends early when ctx ends, and Do then fails with the error of the
// call and the cause of the end. Else it returns the error of the last run.
func Do(ctx context.Context, p Policy, again func(error) bool, call func() error) error {
	pause := p.Pause
	for try := 1; ; try++ {
		err := call()
		if err == nil || try >= p.Tries || !again(err) {
			return err
		}
		log.Printf("[WARN] %s: %v: try %d of %d in %v", p.Action, err, try+1, p.Tries, pause)
		select {
		case <-ctx.Done():
			return fmt.Errorf("wait to retry %s: %w", p.Action, errors.Join(err, context.Cause(ctx)))
		case <-time.After(pause): // the pause is over: run it again
		}
		pause = min(2*pause, p.MaxPause)
	}
}
