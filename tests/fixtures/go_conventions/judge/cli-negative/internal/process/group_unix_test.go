//go:build unix

package process

import (
	"context"
	"errors"
	"io"
	"os/exec"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func Test_newGroup(t *testing.T) {
	t.Parallel()
	cmd := new(exec.Cmd)
	newGroup(cmd)
	require.NotNil(t, cmd.SysProcAttr)
	assert.True(t, cmd.SysProcAttr.Setpgid, "the child leads a group of its own")
}

func Test_signalGroup(t *testing.T) {
	t.Run("the end of the context stops each process of the group", func(t *testing.T) {
		ctx, cancel := context.WithCancel(t.Context())
		defer cancel()
		r := helperRunner(t, 0) // SIGKILL right after SIGTERM
		stdout := newWrites()
		var runErr error
		var wg sync.WaitGroup
		wg.Go(func() { _, runErr = r.Run(ctx, []string{"parent"}, stdout, io.Discard) })
		waitFor(t, stdout.started, "the pid of the grandchild")
		pid, err := strconv.Atoi(strings.TrimSpace(strings.Join(stdout.all(), "")))
		require.NoError(t, err)
		cancel()
		wg.Wait()
		require.NoError(t, runErr)
		assert.Eventually(t, func() bool { return errors.Is(syscall.Kill(pid, 0), syscall.ESRCH) },
			5*time.Second, 10*time.Millisecond, "SIGKILL reaches the grandchild, which ignores SIGTERM")
	})

	t.Run("a group that has ended is an error", func(t *testing.T) {
		cmd := helperRunner(t, time.Second).newCmd(t.Context(), "echo", nil)
		newGroup(cmd)
		require.NoError(t, cmd.Run())
		require.ErrorIs(t, signalGroup(cmd.Process, syscall.SIGTERM), syscall.ESRCH)
	})
}
