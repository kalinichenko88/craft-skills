package main

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"time"

	_ "modernc.org/sqlite"
)

// ErrNotFound is returned when no bookmark has the requested id.
var ErrNotFound = errors.New("bookmark not found")

// Bookmark is one saved link.
type Bookmark struct {
	ID      int64     `json:"id"`
	URL     string    `json:"url"`
	Title   string    `json:"title"`
	AddedAt time.Time `json:"added_at"`
}

// Store keeps bookmarks in a SQLite database.
type Store struct {
	db  *sql.DB
	now func() time.Time
}

const schema = `
CREATE TABLE IF NOT EXISTS bookmarks (
	id       INTEGER PRIMARY KEY AUTOINCREMENT,
	url      TEXT    NOT NULL,
	title    TEXT    NOT NULL,
	added_at TEXT    NOT NULL
)`

// OpenStore opens the database file at path, creates it when it does not
// exist, and creates the schema.
func OpenStore(path string) (*Store, error) {
	db, err := sql.Open("sqlite", path)
	if err != nil {
		return nil, fmt.Errorf("open database: %w", err)
	}
	// One connection serialises writes and avoids SQLITE_BUSY errors.
	db.SetMaxOpenConns(1)
	if _, err := db.Exec(schema); err != nil {
		db.Close()
		return nil, fmt.Errorf("create schema: %w", err)
	}
	return &Store{db: db, now: time.Now}, nil
}

// Close closes the database.
func (s *Store) Close() error {
	return s.db.Close()
}

// List returns all bookmarks, oldest first.
func (s *Store) List(ctx context.Context) ([]Bookmark, error) {
	rows, err := s.db.QueryContext(ctx,
		`SELECT id, url, title, added_at FROM bookmarks ORDER BY id`)
	if err != nil {
		return nil, fmt.Errorf("list bookmarks: %w", err)
	}
	defer rows.Close()

	bookmarks := []Bookmark{}
	for rows.Next() {
		b, err := scanBookmark(rows)
		if err != nil {
			return nil, err
		}
		bookmarks = append(bookmarks, b)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("list bookmarks: %w", err)
	}
	return bookmarks, nil
}

// Add saves a new bookmark and returns it with its id and time.
func (s *Store) Add(ctx context.Context, url, title string) (Bookmark, error) {
	b := Bookmark{URL: url, Title: title, AddedAt: s.now().UTC()}
	res, err := s.db.ExecContext(ctx,
		`INSERT INTO bookmarks (url, title, added_at) VALUES (?, ?, ?)`,
		b.URL, b.Title, b.AddedAt.Format(time.RFC3339Nano))
	if err != nil {
		return Bookmark{}, fmt.Errorf("add bookmark: %w", err)
	}
	if b.ID, err = res.LastInsertId(); err != nil {
		return Bookmark{}, fmt.Errorf("add bookmark: %w", err)
	}
	return b, nil
}

// Get returns the bookmark with the id, or ErrNotFound.
func (s *Store) Get(ctx context.Context, id int64) (Bookmark, error) {
	row := s.db.QueryRowContext(ctx,
		`SELECT id, url, title, added_at FROM bookmarks WHERE id = ?`, id)
	b, err := scanBookmark(row)
	if errors.Is(err, sql.ErrNoRows) {
		return Bookmark{}, ErrNotFound
	}
	return b, err
}

// Delete removes the bookmark with the id, or returns ErrNotFound.
func (s *Store) Delete(ctx context.Context, id int64) error {
	res, err := s.db.ExecContext(ctx, `DELETE FROM bookmarks WHERE id = ?`, id)
	if err != nil {
		return fmt.Errorf("delete bookmark: %w", err)
	}
	n, err := res.RowsAffected()
	if err != nil {
		return fmt.Errorf("delete bookmark: %w", err)
	}
	if n == 0 {
		return ErrNotFound
	}
	return nil
}

type scanner interface {
	Scan(dest ...any) error
}

func scanBookmark(row scanner) (Bookmark, error) {
	var b Bookmark
	var addedAt string
	if err := row.Scan(&b.ID, &b.URL, &b.Title, &addedAt); err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return Bookmark{}, err
		}
		return Bookmark{}, fmt.Errorf("read bookmark: %w", err)
	}
	t, err := time.Parse(time.RFC3339Nano, addedAt)
	if err != nil {
		return Bookmark{}, fmt.Errorf("read bookmark %d time: %w", b.ID, err)
	}
	b.AddedAt = t
	return b, nil
}
