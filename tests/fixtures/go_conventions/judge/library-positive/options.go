package webhook

import "net/http"

// An Option sets an optional value of a Sender. New runs each one after it
// sets the defaults.
type Option func(*Sender)

// WithClient makes the Sender post through client. A nil client keeps the
// default, an http.Client with a time limit of 10 seconds for each try.
func WithClient(client *http.Client) Option {
	return func(s *Sender) {
		if client != nil {
			s.client = client
		}
	}
}

// WithTries sets the number of tries of a delivery, 3 by default. A number
// below 1 becomes 1, and one above 10 becomes 10.
func WithTries(n int) Option {
	return func(s *Sender) { s.tries = min(max(n, 1), maxTries) }
}

// WithLogger makes the Sender log each pause before a new try, at the level
// DEBUG, through l. The line names neither the URL nor the secret.
func WithLogger(l Logger) Option {
	return func(s *Sender) { s.log = l }
}
