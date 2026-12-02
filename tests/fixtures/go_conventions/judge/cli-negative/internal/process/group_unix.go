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

// signalLeader sends sig to p alone, the leader of the group: the other processes of the group do
// not get it.
func signalLeader(p *os.Process, sig syscall.Signal) error {
	err := syscall.Kill(p.Pid, sig)
	if err != nil {
		return fmt.Errorf("send %v to the process %d: %w", sig, p.Pid, err)
	}
	return nil
}
