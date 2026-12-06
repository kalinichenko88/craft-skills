// Package bookmark holds a bookmark as the service keeps it, and the error for an id that no
// bookmark has. The HTTP API and the SQLite store share these types.
package bookmark

import (
	"errors"
	"time"
)

// ErrNotFound means that no bookmark has the id.
var ErrNotFound = errors.New("bookmark not found")

// ID identifies a bookmark.
type ID int64

// Link is a bookmark: a URL that a person keeps, with its title and the time it was added.
type Link struct {
	ID    ID        `json:"id"`
	URL   string    `json:"url"`
	Title string    `json:"title"` // empty when the person gave none
	Added time.Time `json:"added"` // in UTC
}
