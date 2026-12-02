// Package utils holds small helpers of the server.
package utils

import "strings"

// CleanTitle trims the spaces around the title of a bookmark.
func CleanTitle(title string) string {
	return strings.TrimSpace(title)
}
