//go:build unix

package process

import (
	"fmt"
	"os"
	"os/exec"
	"syscall"
)

// newGroup makes the child of cmd the leader of a new process group, whose id is the pid of the
// child.
func newGroup(cmd *exec.Cmd) {
	cmd.SysProcAttr = &syscall.SysProcAttr{Setpgid: true}
}

// signalGroup sends sig to each process of the group whose leader is p.
func signalGroup(p *os.Process, sig syscall.Signal) error {
	err := syscall.Kill(-p.Pid, sig)
	if err != nil {
		return fmt.Errorf("send %v to the process group %d: %w", sig, p.Pid, err)
	}
	return nil
}
