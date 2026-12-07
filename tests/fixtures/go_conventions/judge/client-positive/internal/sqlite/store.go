// Package sqlite keeps the bookmarks in a SQLite database file.
package sqlite

import (
	"context"
	"database/sql"
	_ "embed" // the schema
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"sync"
	"time"

	"github.com/jmoiron/sqlx"
	driver "modernc.org/sqlite"
	sqlite3 "modernc.org/sqlite/lib"

	"example.com/bookmarks/internal/bookmark"
)

const (
	maxTries   = 3                      // runs of a write that finds the database locked
	retryPause = 100 * time.Millisecond // the pause before the second run, doubled before each next one
)

//go:embed schema.sql
var schema string

//go:generate go tool moq -out mocks/clock.go -pkg mocks -skip-ensure . clock:ClockMock

type clock interface {
	Now() time.Time
}

// Store keeps the bookmarks in one SQLite file. It is safe for concurrent use.
type Store struct {
	db    *sqlx.DB     // one connection: no call of the store waits for the lock of another
	mu    sync.RWMutex // reads share it, and a write holds it alone
	clock clock        // the time of a new bookmark; nil means the clock of the computer
}

// New opens the SQLite file at path, makes it with mode 0600 when it does not exist, and makes its
// table. A write that finds the file locked by another process waits up to busyTimeout, and then
// runs again after a short pause, up to three runs in all.
func New(ctx context.Context, path string, busyTimeout time.Duration) (*Store, error) {
	// the driver would make the file with the mode of the umask
	f, err := os.OpenFile(filepath.Clean(path), os.O_RDWR|os.O_CREATE, 0o600)
	if err != nil {
		return nil, fmt.Errorf("make the file %s: %w", path, err)
	}
	if err = f.Close(); err != nil {
		return nil, fmt.Errorf("close the file %s: %w", path, err)
	}

	// in WAL mode a read runs beside a write; each time goes in as UTC, in the format of SQLite
	dsn := path + "?_pragma=journal_mode(WAL)&_time_format=sqlite&_timezone=UTC&_pragma=busy_timeout(" +
		strconv.FormatInt(busyTimeout.Milliseconds(), 10) + ")"
	db, err := sqlx.Open("sqlite", dsn)
	if err != nil {
		return nil, fmt.Errorf("open the database %s: %w", path, err)
	}
	db.SetMaxOpenConns(1)
	// the schema is one statement, so it runs with no transaction
	if _, err = db.ExecContext(ctx, schema); err != nil {
		return nil, errors.Join(fmt.Errorf("make the table in %s: %w", path, err), db.Close())
	}
	return &Store{db: db}, nil
}

// List returns each bookmark, oldest first.
func (s *Store) List(ctx context.Context) ([]bookmark.Link, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	var rows []bookmarkRow
	err := s.db.SelectContext(ctx, &rows, "SELECT id, url, title, added FROM bookmarks ORDER BY id")
	if err != nil {
		return nil, fmt.Errorf("select the bookmarks: %w", err)
	}
	res := make([]bookmark.Link, 0, len(rows))
	for _, row := range rows {
		res = append(res, row.toDomain())
	}
	return res, nil
}

// Add keeps the URL and the title of b as a new bookmark, and returns it with its new id and the
// time of the clock in UTC.
func (s *Store) Add(ctx context.Context, b bookmark.Link) (bookmark.Link, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	b.Added = s.now().UTC()
	err := s.retry(ctx, func() error {
		return s.db.GetContext(ctx, &b.ID, "INSERT INTO bookmarks (url, title, added) VALUES (?, ?, ?) RETURNING id",
			b.URL, b.Title, b.Added)
	})
	if err != nil {
		return bookmark.Link{}, fmt.Errorf("insert the bookmark of %s: %w", b.URL, err)
	}
	return b, nil
}

// Get returns the bookmark with the id, or bookmark.ErrNotFound.
func (s *Store) Get(ctx context.Context, id bookmark.ID) (bookmark.Link, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	var row bookmarkRow
	err := s.db.GetContext(ctx, &row, "SELECT id, url, title, added FROM bookmarks WHERE id = ?", id)
	if errors.Is(err, sql.ErrNoRows) {
		return bookmark.Link{}, bookmark.ErrNotFound
	}
	if err != nil {
		return bookmark.Link{}, fmt.Errorf("select bookmark %d: %w", id, err)
	}
	return row.toDomain(), nil
}

// Delete removes the bookmark with the id, or returns bookmark.ErrNotFound.
func (s *Store) Delete(ctx context.Context, id bookmark.ID) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	var deleted bookmark.ID
	err := s.retry(ctx, func() error {
		// with no row of the id, RETURNING gives sql.ErrNoRows
		return s.db.GetContext(ctx, &deleted, "DELETE FROM bookmarks WHERE id = ? RETURNING id", id)
	})
	if errors.Is(err, sql.ErrNoRows) {
		return bookmark.ErrNotFound
	}
	if err != nil {
		return fmt.Errorf("delete bookmark %d: %w", id, err)
	}
	return nil
}

// Untitled returns the id of each bookmark with no title, oldest first.
func (s *Store) Untitled(ctx context.Context) ([]bookmark.ID, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	var ids []bookmark.ID
	if err := s.db.SelectContext(ctx, &ids, "SELECT id FROM bookmarks WHERE title = '' ORDER BY id"); err != nil {
		return nil, fmt.Errorf("select the bookmarks with no title: %w", err)
	}
	return ids, nil
}

// SetTitle sets the title of the bookmark with the id, or returns bookmark.ErrNotFound.
func (s *Store) SetTitle(ctx context.Context, id bookmark.ID, title string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	var updated bookmark.ID
	err := s.retry(ctx, func() error {
		// with no row of the id, RETURNING gives sql.ErrNoRows
		return s.db.GetContext(ctx, &updated, "UPDATE bookmarks SET title = ? WHERE id = ? RETURNING id", title, id)
	})
	if errors.Is(err, sql.ErrNoRows) {
		return bookmark.ErrNotFound
	}
	if err != nil {
		return fmt.Errorf("set the title of bookmark %d: %w", id, err)
	}
	return nil
}

// Close closes the database.
func (s *Store) Close() error {
	err := s.db.Close()
	if err != nil {
		return fmt.Errorf("close the database: %w", err)
	}
	return nil
}

// retry runs write, and runs it again after a pause while it finds the database locked, up to
// maxTries runs in all. The pause starts at retryPause and doubles. In WAL mode a read does not wait
// for a write, so only the writes retry.
func (s *Store) retry(ctx context.Context, write func() error) error {
	pause := retryPause // each call starts from the first pause
	for try := 1; ; try++ {
		writeErr := write()
		if try == maxTries || !s.locked(writeErr) {
			return writeErr
		}
		select {
		case <-ctx.Done():
			return fmt.Errorf("wait to retry the locked database: %w", errors.Join(writeErr, context.Cause(ctx)))
		case <-time.After(pause): // the pause is over: run it again
		}
		pause *= 2
	}
}

// locked reports whether err is SQLITE_BUSY or SQLITE_LOCKED, which SQLite gives when another
// connection holds the lock past the busy timeout.
func (*Store) locked(err error) bool {
	sqliteErr, ok := errors.AsType[*driver.Error](err)
	if !ok {
		return false
	}
	code := sqliteErr.Code() & 0xff // the primary code of an extended one, as SQLITE_BUSY_SNAPSHOT
	return code == sqlite3.SQLITE_BUSY || code == sqlite3.SQLITE_LOCKED
}

func (s *Store) now() time.Time {
	if s.clock == nil {
		return time.Now()
	}
	return s.clock.Now()
}

type bookmarkRow struct {
	ID    int64     `db:"id"`
	URL   string    `db:"url"`
	Title string    `db:"title"`
	Added time.Time `db:"added"`
}

func (r *bookmarkRow) toDomain() bookmark.Link {
	return bookmark.Link{ID: bookmark.ID(r.ID), URL: r.URL, Title: r.Title, Added: r.Added}
}
