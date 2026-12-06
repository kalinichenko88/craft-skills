// Package api serves the bookmarks as a JSON API over HTTP.
package api

import (
	"cmp"
	"context"
	"crypto/subtle"
	"errors"
	"fmt"
	"log"
	"net"
	"net/http"
	"time"

	"github.com/didip/tollbooth/v8"
	"github.com/didip/tollbooth/v8/limiter"
	"github.com/go-pkgz/lgr"
	"github.com/go-pkgz/rest"
	"github.com/go-pkgz/rest/logger"
	"github.com/go-pkgz/rest/realip"
	"github.com/go-pkgz/routegroup"

	"example.com/bookmarks/internal/bookmark"
)

const (
	bodyLimit     = 64 << 10 // bytes in the body of a request; a larger one gets 413
	inFlightLimit = 100      // requests served at once; the next one gets 503
	rateLimit     = 10       // requests a second from one client address; the next one gets 429
	// how long the rate limit keeps the count of an address that sends nothing; tollbooth keeps it
	// ten years by default, so the memory of the counts would only grow
	rateMemory = time.Hour
	// the replies are data, not pages, so a browser runs and loads nothing from them
	contentPolicy = "default-src 'none'; frame-ancestors 'none'; sandbox"
)

//go:generate go tool moq -out mocks/bookmark_store.go -pkg mocks -skip-ensure . bookmarkStore:BookmarkStoreMock

// bookmarkStore keeps the bookmarks for the handlers, with one method for each route.
type bookmarkStore interface {
	List(ctx context.Context) ([]bookmark.Link, error)
	Add(ctx context.Context, b bookmark.Link) (bookmark.Link, error)
	Get(ctx context.Context, id bookmark.ID) (bookmark.Link, error)
	Delete(ctx context.Context, id bookmark.ID) error
}

//go:generate go tool moq -out mocks/title_queue.go -pkg mocks -skip-ensure . TitleQueue:TitleQueueMock

// TitleQueue takes the id of each bookmark that is added with no title, for the work that gets its
// title in the background.
type TitleQueue interface {
	// Queue hands the id on with no wait, and returns false when it drops the id.
	Queue(id bookmark.ID) bool
}

// Config holds the settings of a Server. A zero time limit takes its default. A HeaderTimeout below
// the ShutdownTimeout ends a connection with no request before the shutdown gives up on it.
type Config struct {
	Token           string        // the password of basic auth to add and delete bookmarks
	Version         string        // the version in the header App-Version of each reply
	TrustedProxies  []string      // IPs or CIDRs of the proxies trusted for X-Forwarded-For; none by default
	HeaderTimeout   time.Duration // to read the headers of a request; 3 s by default
	ReadTimeout     time.Duration // to read a whole request; 10 s by default
	WriteTimeout    time.Duration // to write a reply; 10 s by default
	IdleTimeout     time.Duration // for a keep-alive connection to send its next request; 1 min by default
	ShutdownTimeout time.Duration // for the requests in progress to end at a stop; 5 s by default
}

func (c *Config) withDefaults() {
	c.HeaderTimeout = cmp.Or(c.HeaderTimeout, 3*time.Second)
	c.ReadTimeout = cmp.Or(c.ReadTimeout, 10*time.Second)
	c.WriteTimeout = cmp.Or(c.WriteTimeout, 10*time.Second)
	c.IdleTimeout = cmp.Or(c.IdleTimeout, time.Minute)
	c.ShutdownTimeout = cmp.Or(c.ShutdownTimeout, 5*time.Second)
}

// Server serves the bookmarks of its store over HTTP.
type Server struct {
	bookmarks bookmarkStore // where the bookmarks are kept
	titles    TitleQueue    // takes each bookmark added with no title; nil means that no title is fetched
	cfg       Config        // with the defaults in the place of zero time limits
	proxies   []*net.IPNet  // cfg.TrustedProxies, parsed
}

// New returns a Server over the store st, which hands the id of each bookmark added with no title to
// titles. With nil titles, no title is fetched. It fails when st is nil, the token is empty, or a
// trusted proxy is not an IP or a CIDR.
func New(st bookmarkStore, titles TitleQueue, cfg Config) (*Server, error) {
	if st == nil {
		return nil, errors.New("nil st: give the store of the bookmarks")
	}
	if cfg.Token == "" {
		return nil, errors.New("empty Config.Token")
	}
	proxies, err := realip.ParseTrustedProxies(cfg.TrustedProxies)
	if err != nil {
		return nil, fmt.Errorf("parse Config.TrustedProxies: %w", err)
	}
	cfg.withDefaults()
	return &Server{bookmarks: st, titles: titles, cfg: cfg, proxies: proxies}, nil
}

// Run serves the API on ln until ctx ends. Then it takes no new request, and gives the requests in
// progress the shutdown timeout to end; past it, it closes their connections and fails.
func (s *Server) Run(ctx context.Context, ln net.Listener) error {
	srv := &http.Server{
		Handler:           s.handler(),
		ReadHeaderTimeout: s.cfg.HeaderTimeout,
		ReadTimeout:       s.cfg.ReadTimeout,
		WriteTimeout:      s.cfg.WriteTimeout,
		IdleTimeout:       s.cfg.IdleTimeout,
	}
	served := make(chan error, 1)
	go func() { served <- srv.Serve(ln) }()
	log.Printf("[INFO] serve on %s", ln.Addr())

	select {
	case serveErr := <-served:
		return fmt.Errorf("serve on %s: %w", ln.Addr(), serveErr)
	case <-ctx.Done(): // a stop, which the shutdown below handles
	}
	// ctx has ended, so the shutdown runs under a context of its own
	shutdownCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), s.cfg.ShutdownTimeout)
	defer cancel()
	var err error
	if shutdownErr := srv.Shutdown(shutdownCtx); shutdownErr != nil {
		err = errors.Join(fmt.Errorf("shut down the server: %w", shutdownErr), srv.Close())
	}
	// the shutdown returns only after Serve has returned, so this receive does not wait
	if serveErr := <-served; !errors.Is(serveErr, http.ErrServerClosed) {
		err = errors.Join(err, fmt.Errorf("serve on %s: %w", ln.Addr(), serveErr))
	}
	return err
}

// handler returns the routes of the API behind the global middleware. The security headers come
// right after the recover, so that each reply of the middleware after them carries them too.
func (s *Server) handler() http.Handler {
	limit := tollbooth.NewLimiter(rateLimit, &limiter.ExpirableOptions{DefaultExpirationTTL: rateMemory})
	router := routegroup.New(http.NewServeMux())
	router.Use(
		rest.Recoverer(lgr.Func(s.logError)),
		rest.Secure(rest.SecContentSecurityPolicy(contentPolicy)),
		rest.RealIPWithTrustedProxies(s.proxies),
		tollbooth.HTTPMiddleware(limit.SetIgnoreURL(true)),
		rest.Throttle(inFlightLimit),
		rest.SizeLimit(bodyLimit),
		rest.AppInfo("bookmarks", "example.com", s.cfg.Version),
		rest.Ping,
		http.NewCrossOriginProtection().Handler,
	)
	router.Mount("/api/v1").Route(s.register)
	return router
}

// register adds the routes of the bookmarks to routes: the reads for each client, and the changes
// for the holders of the token.
func (s *Server) register(routes *routegroup.Bundle) {
	routes.Use(logger.New(logger.Log(lgr.Default()), logger.Prefix("[DEBUG]")).Handler, rest.NoCache)
	routes.HandleFunc("GET /bookmarks", s.handleList)
	routes.HandleFunc("GET /bookmarks/{id}", s.handleGet)
	routes.Group().Route(func(changes *routegroup.Bundle) {
		changes.Use(rest.BasicAuth(s.checkToken))
		changes.HandleFunc("POST /bookmarks", s.handleAdd)
		changes.HandleFunc("DELETE /bookmarks/{id}", s.handleDelete)
	})
}

// checkToken reports whether the password of the basic auth of a request is the token; any user
// name goes.
func (s *Server) checkToken(_, password string) bool {
	return subtle.ConstantTimeCompare([]byte(password), []byte(s.cfg.Token)) == 1
}

// logError writes a line at the level ERROR, for the middleware of rest and for SendErrorJSON.
func (*Server) logError(format string, args ...any) {
	log.Printf("[ERROR] "+format, args...)
}
