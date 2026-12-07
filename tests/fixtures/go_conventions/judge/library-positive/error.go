package webhook

import "fmt"

// DeliveryError is the error of a delivery that did not succeed.
type DeliveryError struct {
	Tries []error // the error of each try, in order, and last the error of a context that ended in a pause
}

func (e *DeliveryError) Error() string {
	if len(e.Tries) == 0 {
		return "deliver webhook"
	}
	return fmt.Sprintf("deliver webhook in %d tries: %v", len(e.Tries), e.Tries[len(e.Tries)-1])
}

func (e *DeliveryError) Unwrap() []error {
	return e.Tries
}
