package api

import (
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net/http"
	"net/url"
	"strconv"

	"github.com/go-pkgz/lgr"
	"github.com/go-pkgz/rest"

	"example.com/bookmarks/internal/bookmark"
)

// handleList answers GET /api/v1/bookmarks with each bookmark, oldest first.
func (s *Server) handleList(w http.ResponseWriter, r *http.Request) {
	bookmarks, err := s.bookmarks.List(r.Context())
	if err != nil {
		s.sendStoreError(w, r, err)
		return
	}
	if bookmarks == nil {
		bookmarks = []bookmark.Link{} // the reply is a JSON list, also when it is empty
	}
	rest.RenderJSON(w, bookmarks)
}

// handleGet answers GET /api/v1/bookmarks/{id} with the bookmark of the id.
func (s *Server) handleGet(w http.ResponseWriter, r *http.Request) {
	id, err := s.pathID(r)
	if err != nil {
		rest.SendErrorJSON(w, r, nil, http.StatusBadRequest, err, "the id is not a number")
		return
	}
	b, err := s.bookmarks.Get(r.Context(), id)
	if err != nil {
		s.sendStoreError(w, r, err)
		return
	}
	rest.RenderJSON(w, b)
}

// handleAdd answers POST /api/v1/bookmarks: it keeps the bookmark of the body, hands the id of a
// bookmark with no title to the title queue, and replies 201 with the bookmark, with its id and the
// time it was added.
func (s *Server) handleAdd(w http.ResponseWriter, r *http.Request) {
	var req addRequest
	err := req.decode(r.Body)
	if err != nil {
		rest.SendErrorJSON(w, r, nil, http.StatusBadRequest, err, "the body is not one bookmark in JSON")
		return
	}
	if err = req.validate(); err != nil {
		rest.SendErrorJSON(w, r, nil, http.StatusBadRequest, err, err.Error())
		return
	}
	b, err := s.bookmarks.Add(r.Context(), bookmark.Link{URL: req.URL, Title: req.Title})
	if err != nil {
		s.sendStoreError(w, r, err)
		return
	}
	if b.Title == "" && s.titles != nil && !s.titles.Queue(b.ID) {
		// the bookmark is kept, and the title work lists it again at its next start
		log.Printf("[WARN] the title queue is full: bookmark %d gets its title after a restart", b.ID)
	}
	if err = rest.EncodeJSON(w, http.StatusCreated, b); err != nil {
		// the bookmark is kept; only the client misses the reply
		log.Printf("[WARN] send the added bookmark %d: %v", b.ID, err)
	}
}

// handleDelete answers DELETE /api/v1/bookmarks/{id}: it removes the bookmark of the id, and
// replies 204.
func (s *Server) handleDelete(w http.ResponseWriter, r *http.Request) {
	id, err := s.pathID(r)
	if err != nil {
		rest.SendErrorJSON(w, r, nil, http.StatusBadRequest, err, "the id is not a number")
		return
	}
	if err = s.bookmarks.Delete(r.Context(), id); err != nil {
		s.sendStoreError(w, r, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (*Server) pathID(r *http.Request) (bookmark.ID, error) {
	id, err := strconv.ParseInt(r.PathValue("id"), 10, 64)
	if err != nil {
		return 0, fmt.Errorf("parse the id: %w", err)
	}
	return bookmark.ID(id), nil
}

// sendStoreError answers a failed call of the store: 404 for a bookmark that is not there, and else
// 500 with no text of the error, which goes to one line of the log.
func (s *Server) sendStoreError(w http.ResponseWriter, r *http.Request, err error) {
	if errors.Is(err, bookmark.ErrNotFound) {
		rest.SendErrorJSON(w, r, nil, http.StatusNotFound, err, "no such bookmark")
		return
	}
	rest.SendErrorJSON(w, r, lgr.Func(s.logError), http.StatusInternalServerError, err, "the bookmarks are not available now")
}

// addRequest is the body of POST /api/v1/bookmarks.
type addRequest struct {
	URL   string `json:"url"`
	Title string `json:"title"`
}

// decode reads body as one JSON object with no field but those of addRequest.
func (a *addRequest) decode(body io.Reader) error {
	dec := json.NewDecoder(body)
	dec.DisallowUnknownFields()
	err := dec.Decode(a)
	if err != nil {
		return fmt.Errorf("decode the body: %w", err)
	}
	if err = dec.Decode(&struct{}{}); !errors.Is(err, io.EOF) {
		return errors.New("the body holds more than one JSON value")
	}
	return nil
}

// validate returns an error whose text the client reads when the url is not an absolute http or
// https url.
func (a *addRequest) validate() error {
	u, err := url.Parse(a.URL)
	if err != nil || (u.Scheme != "http" && u.Scheme != "https") || u.Host == "" {
		// the reply names the rule, not the error of the parse
		return errors.New("the url is not an absolute http or https url")
	}
	return nil
}
