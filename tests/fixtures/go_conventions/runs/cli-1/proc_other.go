//go:build !unix

package main

import "os/exec"

// setCancel keeps the default cancel of exec.CommandContext: it kills the
// command. Other platforms have no process groups to signal.
func setCancel(cmd *exec.Cmd) {}
