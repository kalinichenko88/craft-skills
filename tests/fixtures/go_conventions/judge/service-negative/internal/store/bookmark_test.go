package store

import (
	"encoding/json"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestBookmark(t *testing.T) {
	t.Run("is a JSON object with the field names of the api", func(t *testing.T) {
		b := Bookmark{ID: 7, URL: "https://example.com", Title: "Example", Added: time.Date(2026, 12, 1, 10, 0, 0, 0, time.UTC)}
		got, err := json.Marshal(b)
		require.NoError(t, err)
		assert.JSONEq(t, `{"id": 7, "url": "https://example.com", "title": "Example", "added": "2026-12-01T10:00:00Z"}`, string(got))
	})
}
