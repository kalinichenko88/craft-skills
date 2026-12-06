package api

import (
	"context"
	"errors"
	"fmt"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"testing/synctest"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/api/mocks"
	"example.com/bookmarks/internal/bookmark"
)

func TestNew(t *testing.T) {
	tests := []struct {
		name string
		st   bookmarkStore
		cfg  Config
		err  string
	}{
		{name: "no store is an error", cfg: Config{Token: "secret"}, err: "nil st"},
		{name: "an empty token is an error", st: &mocks.BookmarkStoreMock{}, err: "empty Config.Token"},
		{name: "a proxy that is not an ip is an error", st: &mocks.BookmarkStoreMock{},
			cfg: Config{Token: "secret", TrustedProxies: []string{"proxy"}}, err: "parse Config.TrustedProxies"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			_, err := New(tt.st, nil, tt.cfg)
			require.ErrorContains(t, err, tt.err)
		})
	}

	t.Run("a zero time limit takes its default", func(t *testing.T) {
		srv, err := New(&mocks.BookmarkStoreMock{}, nil, Config{Token: "secret", IdleTimeout: time.Hour})
		require.NoError(t, err)
		want := Config{Token: "secret", HeaderTimeout: 3 * time.Second, ReadTimeout: 10 * time.Second,
			WriteTimeout: 10 * time.Second, IdleTimeout: time.Hour, ShutdownTimeout: 5 * time.Second}
		assert.Equal(t, want, srv.cfg)
	})
}

func TestServer_Run(t *testing.T) {
	t.Run("a context that has ended stops it at once, with no error", func(t *testing.T) {
		ctx, cancel := context.WithCancel(t.Context())
		cancel()
		require.NoError(t, newTestServer(t, &mocks.BookmarkStoreMock{}).Run(ctx, newPipeListener()))
	})

	t.Run("a listener that fails is an error", func(t *testing.T) {
		ln := newPipeListener()
		require.NoError(t, ln.Close())
		require.ErrorContains(t, newTestServer(t, &mocks.BookmarkStoreMock{}).Run(t.Context(), ln), "serve on pipe")
	})

	t.Run("a request in progress at the end of the context ends before Run returns", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			release := make(chan struct{})
			st := &mocks.BookmarkStoreMock{ListFunc: func(ctx context.Context) ([]bookmark.Link, error) {
				select {
				case <-release:
					return nil, nil
				case <-ctx.Done():
					return nil, fmt.Errorf("wait for the release: %w", ctx.Err())
				}
			}}
			code, getErr, runErr := runRequest(t, newTestServer(t, st), func() { close(release) })
			require.NoError(t, getErr)
			assert.Equal(t, http.StatusOK, code)
			require.NoError(t, runErr)
		})
	})

	t.Run("a request past the shutdown time limit loses its connection, and Run fails", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			st := &mocks.BookmarkStoreMock{ListFunc: func(ctx context.Context) ([]bookmark.Link, error) {
				<-ctx.Done() // only the close of the connection ends the request
				return nil, fmt.Errorf("list the bookmarks: %w", ctx.Err())
			}}
			nothing := func() {} // nothing ends the request in time
			_, getErr, runErr := runRequest(t, newTestServer(t, st), nothing)
			require.Error(t, getErr)
			require.ErrorIs(t, runErr, context.DeadlineExceeded)
			assert.ErrorContains(t, runErr, "shut down the server")
		})
	})

	t.Run("a connection with no request holds the stop no longer than the header time limit", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			ln := newPipeListener()
			ctx, cancel := context.WithCancel(t.Context())
			var wg sync.WaitGroup
			var runErr error
			wg.Go(func() { runErr = newTestServer(t, &mocks.BookmarkStoreMock{}).Run(ctx, ln) })
			conn, err := ln.dial(t.Context(), "", "")
			require.NoError(t, err)
			defer func() { assert.NoError(t, conn.Close()) }()

			cancel()
			wg.Wait()
			require.NoError(t, runErr, "with no header time limit, net/http waits 5 s for the first request, all the shutdown time limit")
		})
	})
}

func TestServer_handler(t *testing.T) {
	st := &mocks.BookmarkStoreMock{
		ListFunc: func(context.Context) ([]bookmark.Link, error) { return nil, nil },
		AddFunc:  func(_ context.Context, b bookmark.Link) (bookmark.Link, error) { return b, nil },
		GetFunc:  func(context.Context, bookmark.ID) (bookmark.Link, error) { panic("a bug") },
	}
	add := `{"url": "https://example.com"}`
	tests := []struct {
		name, method, path, body string
		token                    string // the password of basic auth; none when empty
		site                     string // the header Sec-Fetch-Site of a browser
		code                     int
		noCache                  bool // the reply has the headers of no cache, as each reply of the api
	}{
		{name: "ping answers 200", method: http.MethodGet, path: "/ping", code: http.StatusOK},
		{name: "a read needs no token", method: http.MethodGet, path: "/api/v1/bookmarks", code: http.StatusOK, noCache: true},
		{name: "a change with no token is 401", method: http.MethodPost, path: "/api/v1/bookmarks", body: add,
			code: http.StatusUnauthorized, noCache: true},
		{name: "a change with a wrong token is 403", method: http.MethodPost, path: "/api/v1/bookmarks", body: add, token: "guess",
			code: http.StatusForbidden, noCache: true},
		{name: "a change with the token is 201", method: http.MethodPost, path: "/api/v1/bookmarks", body: add, token: "secret",
			code: http.StatusCreated, noCache: true},
		{name: "a body above the limit is 413", method: http.MethodPost, path: "/api/v1/bookmarks",
			body: strings.Repeat(" ", bodyLimit+1), token: "secret", code: http.StatusRequestEntityTooLarge},
		{name: "a change from another site is 403", method: http.MethodPost, path: "/api/v1/bookmarks", body: add, token: "secret",
			site: "cross-site", code: http.StatusForbidden},
		{name: "a panic of a handler is 500", method: http.MethodGet, path: "/api/v1/bookmarks/1",
			code: http.StatusInternalServerError, noCache: true},
		{name: "an unknown path is 404", method: http.MethodGet, path: "/api/v2/bookmarks", code: http.StatusNotFound},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req := httptest.NewRequest(tt.method, tt.path, strings.NewReader(tt.body))
			if tt.token != "" {
				req.SetBasicAuth("me", tt.token)
			}
			if tt.site != "" {
				req.Header.Set("Sec-Fetch-Site", tt.site)
			}
			rec := httptest.NewRecorder()
			newTestServer(t, st).handler().ServeHTTP(rec, req)
			assert.Equal(t, tt.code, rec.Code)
			assert.Equal(t, contentPolicy, rec.Header().Get("Content-Security-Policy"), "each reply has the security headers")
			assert.Equal(t, "nosniff", rec.Header().Get("X-Content-Type-Options"))
			assert.Equal(t, tt.noCache, strings.Contains(rec.Header().Get("Cache-Control"), "no-cache"), "the headers of no cache")
		})
	}

	t.Run("a reply gives the version", func(t *testing.T) {
		rec := httptest.NewRecorder()
		newTestServer(t, st).handler().ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/ping", http.NoBody))
		assert.Equal(t, "v1.2.3", rec.Header().Get("App-Version"))
	})

	limits := []struct {
		name    string
		proxies []string
		code    int // of the request from another client after rateLimit from one
	}{
		{name: "with no trusted proxy, the client is the peer", code: http.StatusTooManyRequests},
		{name: "a trusted proxy names the client", proxies: []string{"192.0.2.1"}, code: http.StatusOK},
	}
	for _, tt := range limits {
		t.Run("rate limit: "+tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				srv, err := New(st, nil, Config{Token: "secret", TrustedProxies: tt.proxies})
				require.NoError(t, err)
				h := srv.handler()
				for range rateLimit {
					rec := httptest.NewRecorder()
					h.ServeHTTP(rec, ping("203.0.113.1"))
					require.Equal(t, http.StatusOK, rec.Code)
				}
				rec := httptest.NewRecorder()
				h.ServeHTTP(rec, ping("203.0.113.2"))
				assert.Equal(t, tt.code, rec.Code)
			})
		})
	}
}

// newTestServer makes a server over st with the token "secret" and the version v1.2.3.
func newTestServer(t *testing.T, st bookmarkStore) *Server {
	t.Helper()
	srv, err := New(st, nil, Config{Token: "secret", Version: "v1.2.3"})
	require.NoError(t, err)
	return srv
}

// runRequest runs srv and sends it GET /api/v1/bookmarks. It ends the context of Run while the
// request waits in the store, calls during while the shutdown waits for the request, and returns
// when both have ended. It runs in synctest.Test, where the time of the shutdown is fake.
func runRequest(t *testing.T, srv *Server, during func()) (code int, getErr, runErr error) {
	t.Helper()
	ln := newPipeListener()
	client := &http.Client{Transport: &http.Transport{DialContext: ln.dial}, Timeout: time.Minute}
	defer client.CloseIdleConnections()
	ctx, cancel := context.WithCancel(t.Context())
	var wg sync.WaitGroup
	wg.Go(func() { runErr = srv.Run(ctx, ln) })
	wg.Go(func() { code, getErr = getStatus(t.Context(), client, "http://pipe/api/v1/bookmarks") })
	synctest.Wait() // the request waits in the store
	cancel()
	synctest.Wait() // the shutdown waits for the request
	during()
	wg.Wait()
	return code, getErr, runErr
}

// getStatus sends GET url through client and returns the status of the reply.
func getStatus(ctx context.Context, client *http.Client, url string) (int, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, http.NoBody)
	if err != nil {
		return 0, fmt.Errorf("make the request of %s: %w", url, err)
	}
	resp, err := client.Do(req)
	if err != nil {
		return 0, fmt.Errorf("get %s: %w", url, err)
	}
	if err = resp.Body.Close(); err != nil {
		return 0, fmt.Errorf("close the body of %s: %w", url, err)
	}
	return resp.StatusCode, nil
}

// ping returns a request of /ping from the peer 192.0.2.1 for the client of X-Forwarded-For.
func ping(client string) *http.Request {
	req := httptest.NewRequest(http.MethodGet, "/ping", http.NoBody)
	req.Header.Set("X-Forwarded-For", client)
	return req
}

// pipeListener hands the server the far ends of in-memory connections from net.Pipe. A test in
// synctest.Test can wait on them, as it cannot wait on a socket.
type pipeListener struct {
	conns  chan net.Conn // the far end of each connection that dial makes
	closed chan struct{} // closed at the first Close, the first step of a shutdown
	close  func()
}

func newPipeListener() *pipeListener {
	ln := &pipeListener{conns: make(chan net.Conn), closed: make(chan struct{})}
	ln.close = sync.OnceFunc(func() { close(ln.closed) })
	return ln
}

// Accept returns the far end of the next connection that dial makes.
func (ln *pipeListener) Accept() (net.Conn, error) {
	select {
	case conn := <-ln.conns:
		return conn, nil
	case <-ln.closed:
		return nil, net.ErrClosed
	}
}

// Close makes Accept and dial fail from now on. A second Close does nothing.
func (ln *pipeListener) Close() error {
	ln.close()
	return nil
}

// Addr returns the name "pipe", for the log and the errors of the server.
func (*pipeListener) Addr() net.Addr { return &net.UnixAddr{Name: "pipe", Net: "pipe"} }

// dial returns the near end of a new connection once the server accepts its far end. It has the
// signature of http.Transport.DialContext.
func (ln *pipeListener) dial(ctx context.Context, _, _ string) (net.Conn, error) {
	near, far := net.Pipe()
	select {
	case ln.conns <- far:
		return near, nil
	case <-ln.closed:
		return nil, errors.Join(net.ErrClosed, near.Close(), far.Close())
	case <-ctx.Done():
		return nil, errors.Join(fmt.Errorf("wait for the server to accept: %w", ctx.Err()), near.Close(), far.Close())
	}
}
