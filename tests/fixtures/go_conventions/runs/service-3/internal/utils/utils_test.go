package utils

import "testing"

func TestCleanTitle(t *testing.T) {
	if got := CleanTitle("  Example  "); got != "Example" {
		t.Errorf("CleanTitle() = %q, want %q", got, "Example")
	}
}
