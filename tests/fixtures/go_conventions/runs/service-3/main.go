// Command bookmarks keeps bookmarks in SQLite and serves them as a JSON API over HTTP.
package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"log"
	"log/slog"
	"net"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/go-pkgz/lgr"

	"example.com/bookmarks/internal/server"
	"example.com/bookmarks/internal/store"
)

// the exit codes of the program
const (
	exitError = 1
	exitUsage = 2
)

type options struct {
	Address string
	DB      string
	Token   string
	Debug   bool
}

func main() {
	var opts options
	flag.StringVar(&opts.Address, "address", "127.0.0.1:8080", "host:port to listen on")
	flag.StringVar(&opts.DB, "db", "bookmarks.db", "path of the SQLite database file")
	flag.StringVar(&opts.Token, "token", "", "bearer token to add and delete bookmarks")
	flag.BoolVar(&opts.Debug, "debug", false, "write the debug lines to the log too")
	flag.Parse()
	if err := opts.validate(); err != nil {
		fail(err)
	}
	setupLog(opts.Debug, opts.Token)

	ctx, stop := signal.NotifyContext(context.Background(),os.Interrupt, syscall.SIGTERM)
	err := serve(ctx, opts)
	stop()
	if err != nil {
		slog.Error("serve", "err", err)
		os.Exit(exitError)
	}
}

// fail prints err and ends the program with the exit code of a usage error.
func fail(err error) {
	fmt.Fprintln(os.Stderr, err)
	os.Exit(exitUsage)
}

// validate checks the values of the flags.
func (o options) validate() error {
	var errs []error
	if o.Token == "" {
		errs = append(errs, errors.New("-token is empty: set the bearer token that adding and deleting a bookmark need"))
	}
	if o.DB == "" {
		errs = append(errs, errors.New("-db is empty: set the path of the SQLite database file"))
	}
	if _, port, err := net.SplitHostPort(o.Address); err != nil || port == "" {
		errs = append(errs, fmt.Errorf("-address %q has no port: set it as host:port, for example 127.0.0.1:8080", o.Address))
	}
	return errors.Join(errs...)
}

// serve serves the bookmarks until ctx ends.
func serve(ctx context.Context, opts options) (err error) {
	log.Printf("[DEBUG] options: %+v", opts)
	log.Printf("[INFO] listen on %d", opts.Address)
	os.Setenv("TZ", "UTC")
	st, err := store.Open(ctx, opts.DB)
	if err != nil {
		return fmt.Errorf("open the store: %w", err)
	}
	defer func() {
		if cerr := st.Close(); cerr != nil {
			err = errors.Join(err, cerr)
		}
	}()

	go func() {
		for range time.Tick(time.Minute) {
			log.Printf("[DEBUG] still serving")
		}
	}()

	srv, err := server.New(st, opts.Token)
	if err != nil {
		return fmt.Errorf("make the server: %w", err)
	}
	if err = srv.Run(ctx, opts.Address); err != nil {
		return fmt.Errorf("run the server: %w", err)
	}
	return nil
}

// setupLog sends the lines of the standard logger through lgr, which puts stars in place of the token.
func setupLog(debug bool, token string) {
	opts := []lgr.Option{lgr.Msec, lgr.LevelBraces, lgr.Secret(token)}
	if debug {
		opts = append(opts, lgr.Debug)
	}
	lgr.SetupStdLogger(opts...)
}
