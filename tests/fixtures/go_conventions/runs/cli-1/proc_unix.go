//go:build unix

package main

import (
	"os/exec"
	"syscall"
)

// setCancel puts cmd in a new process group, and makes a cancel send
// SIGINT to that whole group.
func setCancel(cmd *exec.Cmd) {
	cmd.SysProcAttr = &syscall.SysProcAttr{Setpgid: true}
	cmd.Cancel = func() error {
		return syscall.Kill(-cmd.Process.Pid, syscall.SIGINT)
	}
}
