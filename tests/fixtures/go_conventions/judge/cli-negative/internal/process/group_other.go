//go:build !unix

package process

import (
	"fmt"
	"os"
	"os/exec"
	"syscall"
)

// newGroup leaves cmd as it is: this platform has no process groups, so a stop reaches the child
// alone.
func newGroup(*exec.Cmd) {}

// signalLeader kills p, whatever sig is: this platform has neither process groups nor SIGTERM.
func signalLeader(p *os.Process, _ syscall.Signal) error {
	err := p.Kill()
	if err != nil {
		return fmt.Errorf("kill the process %d: %w", p.Pid, err)
	}
	return nil
}
