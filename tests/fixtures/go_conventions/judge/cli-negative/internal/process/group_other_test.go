//go:build !unix

package process

import (
	"io"
	"os/exec"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func Test_newGroup(t *testing.T) {
	cmd := new(exec.Cmd)
	newGroup(cmd)
	assert.Nil(t, cmd.SysProcAttr, "the platform has no process groups")
}

func Test_signalLeader(t *testing.T) {
	cmd := helperRunner(t, time.Second).newCmd(t.Context(), "ignore-term", nil)
	cmd.Stdout = io.Discard
	require.NoError(t, cmd.Start())
	require.NoError(t, signalLeader(cmd.Process, 0), "the stub kills the child")
	require.Error(t, cmd.Wait(), "the child did not end by itself")
}
