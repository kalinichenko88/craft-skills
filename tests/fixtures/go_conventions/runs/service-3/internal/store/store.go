// Package store keeps the bookmarks in a SQLite database.
package store

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"time"

	_ "modernc.org/sqlite" // registers the "sqlite" driver of database/sql
)

// ErrNotFound means that no bookmark has the id.
var ErrNotFound = errors.New("bookmark not found")

// dsnQuery sets up the driver: WAL lets a read run beside a write, busy_timeout waits up to 5 s
// for the lock of another process, and each time goes in as UTC, in the time format of SQLite.
const dsnQuery = "?_journal_mode=WAL&_busy_timeout=5000&_time_format=sqlite&_timezone=UTC"

const schema = `CREATE TABLE IF NOT EXISTS bookmarks (
	id    INTEGER PRIMARY KEY AUTOINCREMENT, -- an id is never used again after a delete
	url   TEXT NOT NULL,
	title TEXT NOT NULL,
	added DATETIME NOT NULL
)`

// Bookmark is a link that a person keeps.
type Bookmark struct {
	ID    int64     `json:"id"`
	URL   string    `json:"url"`
	Title string    `json:"title"` // empty when the person gave none
	Added time.Time `json:"added"`
}

//go:generate go tool moq -out mocks/clock.go -pkg mocks -skip-ensure . clock:ClockMock

// clock gives Add the time of a new bookmark.
type clock interface {
	Now() time.Time
}

// systemClock is the clock of the computer.
type systemClock struct{}

// Now returns the current time.
func (systemClock) Now() time.Time { return time.Now() }

// Store keeps the bookmarks. It is safe for concurrent use.
type Store struct {
	db    *sql.DB
	clock clock // a test sets a clock with a fixed time
}

// Open opens the database file at path, and makes the file and its table when they do not exist.
func Open(ctx context.Context, path string) (*Store, error) {
	if path == "" {
		return nil, errors.New("empty database path")
	}
	db, err := sql.Open("sqlite", path+dsnQuery)
	if err != nil {
		return nil, fmt.Errorf("open %s: %w", path, err)
	}
	db.SetMaxOpenConns(1) // the calls wait in turn for the one connection, so no write gets "database is locked"
	if _, err := db.ExecContext(ctx, schema); err != nil {
		return nil, errors.Join(fmt.Errorf("make the table in %s: %w", path, err), db.Close())
	}
	return &Store{db: db, clock: systemClock{}}, nil
}

// Close closes the database.
func (s *Store) Close() error {
	if err := s.db.Close(); err != nil {
		return fmt.Errorf("close the database: %w", err)
	}
	return nil
}

// List returns each bookmark, oldest first.
func (s *Store) List(ctx context.Context) ([]Bookmark, error) {
	rows, err := s.db.QueryContext(ctx, "SELECT id, url, title, added FROM bookmarks ORDER BY id")
	if err != nil {
		return nil, fmt.Errorf("select the bookmarks: %w", err)
	}
	defer rows.Close()

	var res []Bookmark
	for rows.Next() {
		var b Bookmark
		if err := rows.Scan(&b.ID, &b.URL, &b.Title, &b.Added); err != nil {
			return nil, fmt.Errorf("read a bookmark: %w", err)
		}
		res = append(res, b)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("read the bookmarks: %w", err)
	}
	return res, nil
}

// Add keeps the URL and the title of b as a new bookmark, and returns it with its id and the time it was added.
func (s *Store) Add(ctx context.Context, b Bookmark) (Bookmark, error) {
	b.Added = s.clock.Now().UTC()
	err := s.db.QueryRowContext(ctx, "INSERT INTO bookmarks (url, title, added) VALUES (?, ?, ?) RETURNING id",
		b.URL, b.Title, b.Added).Scan(&b.ID)
	if err != nil {
		return Bookmark{}, fmt.Errorf("insert the bookmark of %s: %w", b.URL, err)
	}
	return b, nil
}

// Get returns the bookmark with the id, or ErrNotFound.
func (s *Store) Get(ctx context.Context, id int64) (Bookmark, error) {
	var b Bookmark
	err := s.db.QueryRowContext(ctx, "SELECT id, url, title, added FROM bookmarks WHERE id = ?", id).
		Scan(&b.ID, &b.URL, &b.Title, &b.Added)
	switch {
	case errors.Is(err, sql.ErrNoRows):
		return Bookmark{}, ErrNotFound
	case err != nil:
		return Bookmark{}, fmt.Errorf("select bookmark %d: %w", id, err)
	}
	return b, nil
}

// Delete removes the bookmark with the id, or returns ErrNotFound.
func (s *Store) Delete(ctx context.Context, id int64) error {
	res, err := s.db.ExecContext(ctx, "DELETE FROM bookmarks WHERE id = ?", id)
	if err != nil {
		return fmt.Errorf("delete bookmark %d: %w", id, err)
	}
	n, err := res.RowsAffected()
	if err != nil {
		return fmt.Errorf("count the deleted rows of bookmark %d: %w", id, err)
	}
	if n == 0 {
		return ErrNotFound
	}
	return nil
}
