// Package server serves the bookmarks as a JSON API over HTTP.
package server

import (
	"context"
	"crypto/subtle"
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"net"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/go-pkgz/lgr"
	"github.com/go-pkgz/rest"
	"github.com/go-pkgz/rest/logger"
	"github.com/go-pkgz/routegroup"

	"example.com/bookmarks/internal/store"
)

const (
	bodyLimit     = 64 << 10 // bytes in the body of a request
	inFlightLimit = 100      // requests served at once; the next one gets 503
	// A client can open a connection before it has a request for it, and Shutdown of net/http
	// waits up to 5 s for the first request on such a connection. So the limit is longer.
	shutdownLimit = 10 * time.Second
)

// addRequest is the body of POST /api/v1/bookmarks.
type addRequest struct {
	URL   string `json:"url"`
	Title string `json:"title"`
}

// validate accepts an absolute http or https URL, and any title.
func (a addRequest) validate() error {
	u, err := url.Parse(a.URL)
	if err != nil {
		return fmt.Errorf("parse the url: %w", err)
	}
	if (u.Scheme != "http" && u.Scheme != "https") || u.Host == "" {
		return errors.New("the url needs the scheme http or https, and a host")
	}
	return nil
}

//go:generate go tool moq -out mocks/bookmark_store.go -pkg mocks -skip-ensure . bookmarkStore:BookmarkStoreMock

// bookmarkStore keeps the bookmarks that the API serves.
type bookmarkStore interface {
	List(ctx context.Context) ([]store.Bookmark, error)
	Add(ctx context.Context, b store.Bookmark) (store.Bookmark, error)
	Get(ctx context.Context, id int64) (store.Bookmark, error)
	Delete(ctx context.Context, id int64) error
}

// Server serves the API.
type Server struct {
	store bookmarkStore
	token string // the bearer token that adding and deleting a bookmark need
}

// New makes a server over the store. It fails with no store or with an empty token.
func New(st bookmarkStore, token string) (*Server, error) {
	if st == nil {
		return nil, errors.New("no store")
	}
	if token == "" {
		return nil, errors.New("empty token")
	}
	return &Server{store: st, token: token}, nil
}

// Run listens on addr and answers requests until ctx ends. Then it closes the listener and gives
// the requests in progress up to shutdownLimit to finish.
func (s *Server) Run(ctx context.Context, addr string) error {
	var listenCfg net.ListenConfig
	listener, err := listenCfg.Listen(ctx, "tcp", addr)
	if err != nil {
		return fmt.Errorf("listen on %s: %w", addr, err)
	}
	httpServer := &http.Server{
		ReadTimeout:       10 * time.Second,
		ReadHeaderTimeout: 5 * time.Second,
		WriteTimeout:      10 * time.Second,
		IdleTimeout:       time.Minute,
		Handler:           s.handler(),
	}

	// When ctx ends, AfterFunc starts the shutdown: Serve returns at once, and Shutdown waits for
	// the requests in progress. Shutdown gets a new context, because ctx has ended.
	stopped := make(chan error, 1) // buffered: after a failed Serve, Run returns and reads nothing
	stopOnEnd := context.AfterFunc(ctx, func() {
		limitCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), shutdownLimit)
		defer cancel()
		stopped <- httpServer.Shutdown(limitCtx)
	})
	defer stopOnEnd()

	log.Printf("[INFO] serve on %s", listener.Addr())
	if err := httpServer.Serve(listener); !errors.Is(err, http.ErrServerClosed) {
		return fmt.Errorf("serve on %s: %w", listener.Addr(), err)
	}
	if err := <-stopped; err != nil {
		return fmt.Errorf("shut down the server: %w", err)
	}
	log.Printf("[INFO] server stopped")
	return nil
}

func (s *Server) handler() http.Handler {
	mux := routegroup.New(http.NewServeMux())
	mux.Use(
		rest.Recoverer(lgr.Std),
		rest.Throttle(inFlightLimit),
		rest.SizeLimit(bodyLimit),
		rest.Ping,
		logger.New(logger.Log(lgr.Std), logger.Prefix("[DEBUG]")).Handler,
		http.NewCrossOriginProtection().Handler,
	)
	api := mux.Mount("/api/v1")
	api.HandleFunc("GET /bookmarks", s.handleList)
	api.HandleFunc("GET /bookmarks/{id}", s.handleGet)
	api.With(s.authorize).HandleFunc("POST /bookmarks", s.handleAdd)
	api.With(s.authorize).HandleFunc("DELETE /bookmarks/{id}", s.handleDelete)
	return mux
}

// authorize lets a request through only when its bearer token is the token of the server.
func (s *Server) authorize(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		token, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
		if !ok || subtle.ConstantTimeCompare([]byte(token), []byte(s.token)) != 1 {
			rest.SendErrorJSON(w, r, lgr.Std, http.StatusUnauthorized, errors.New("no valid bearer token"), "unauthorized")
			return
		}
		next.ServeHTTP(w, r)
	})
}

// handleList handles GET /api/v1/bookmarks.
func (s *Server) handleList(w http.ResponseWriter, r *http.Request) {
	bookmarks, err := s.store.List(r.Context())
	if err != nil {
		s.sendStoreError(w, r, err)
		return
	}
	if bookmarks == nil {
		bookmarks = []store.Bookmark{} // the answer is a JSON list, also when it is empty
	}
	rest.RenderJSON(w, bookmarks)
}

// handleAdd handles POST /api/v1/bookmarks.
func (s *Server) handleAdd(w http.ResponseWriter, r *http.Request) {
	var req addRequest
	dec := json.NewDecoder(r.Body)
	dec.DisallowUnknownFields()
	if err := dec.Decode(&req); err != nil {
		rest.SendErrorJSON(w, r, lgr.Std, http.StatusBadRequest, err, "the body is not a bookmark in JSON")
		return
	}
	if err := req.validate(); err != nil {
		rest.SendErrorJSON(w, r, lgr.Std, http.StatusBadRequest, err, err.Error())
		return
	}
	b, err := s.store.Add(r.Context(), store.Bookmark{URL: req.URL, Title: req.Title})
	if err != nil {
		s.sendStoreError(w, r, err)
		return
	}
	if err := rest.EncodeJSON(w, http.StatusCreated, b); err != nil {
		log.Printf("[WARN] send bookmark %d: %v", b.ID, err)
	}
}

// handleGet handles GET /api/v1/bookmarks/{id}.
func (s *Server) handleGet(w http.ResponseWriter, r *http.Request) {
	id, err := strconv.ParseInt(r.PathValue("id"), 10, 64)
	if err != nil {
		rest.SendErrorJSON(w, r, lgr.Std, http.StatusBadRequest, err, "the id is not a number")
		return
	}
	b, err := s.store.Get(r.Context(), id)
	if err != nil {
		s.sendStoreError(w, r, err)
		return
	}
	rest.RenderJSON(w, b)
}

// handleDelete handles DELETE /api/v1/bookmarks/{id}.
func (s *Server) handleDelete(w http.ResponseWriter, r *http.Request) {
	id, err := strconv.ParseInt(r.PathValue("id"), 10, 64)
	if err != nil {
		rest.SendErrorJSON(w, r, lgr.Std, http.StatusBadRequest, err, "the id is not a number")
		return
	}
	if err := s.store.Delete(r.Context(), id); err != nil {
		s.sendStoreError(w, r, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

// sendStoreError answers a failed call of the store: 404 for a bookmark that is not there, else 500.
// The answer holds no text of the error; the log gets it.
func (*Server) sendStoreError(w http.ResponseWriter, r *http.Request, err error) {
	if errors.Is(err, store.ErrNotFound) {
		rest.SendErrorJSON(w, r, lgr.Std, http.StatusNotFound, err, "no such bookmark")
		return
	}
	rest.SendErrorJSON(w, r, lgr.Std, http.StatusInternalServerError, err, "internal error")
}
