// Package store holds a bookmark as the service keeps it, and the errors that a store of bookmarks
// returns. The HTTP API and the SQLite store share these types.
package store

import (
	"errors"
	"time"
)

// ErrNotFound means that no bookmark has the id.
var ErrNotFound = errors.New("bookmark not found")

// ID identifies a bookmark.
type ID int64

// Bookmark is a link that a person keeps.
type Bookmark struct {
	ID    ID        `json:"id"`
	URL   string    `json:"url"`
	Title string    `json:"title"` // empty when the person gave none
	Added time.Time `json:"added"` // in UTC
}
