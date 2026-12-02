// Command bookmarks keeps bookmarks in SQLite and serves them as a JSON API over HTTP.
package main

import (
	"context"
	"errors"
	"fmt"
	"log"
	"net"
	"os"
	"os/signal"
	"syscall"

	"github.com/go-pkgz/lgr"
	"github.com/jessevdk/go-flags"

	"example.com/bookmarks/internal/server"
	"example.com/bookmarks/internal/store"
)

// the exit codes of the program; --help exits 0
const (
	exitError = 1
	exitUsage = 2
)

type options struct {
	Address string `long:"address" env:"ADDRESS" default:"127.0.0.1:8080" description:"host:port to listen on"`
	DB      string `long:"db" env:"DB" default:"bookmarks.db" description:"path of the SQLite database file"`
	Token   string `long:"token" env:"TOKEN" required:"true" description:"bearer token to add and delete bookmarks"`
	Debug   bool   `long:"debug" env:"DEBUG" description:"write the debug lines to the log too"`
}

func main() {
	var opts options
	if _, err := flags.Parse(&opts); err != nil {
		if flags.WroteHelp(err) {
			return
		}
		os.Exit(exitUsage) // go-flags has printed the error
	}
	if err := opts.validate(); err != nil {
		fail(err)
	}
	setupLog(opts.Debug, opts.Token)

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	err := serve(ctx, opts)
	stop() // not deferred: the os.Exit below would skip a deferred call
	if err != nil {
		log.Printf("[ERROR] %v", err)
		os.Exit(exitError)
	}
}

// validate checks the values that go-flags lets through. go-flags takes an environment variable
// that is set but empty, as TOKEN=, as the value of its option, also of a required option.
func (o options) validate() error {
	var errs []error
	if o.Token == "" {
		errs = append(errs, errors.New("--token (TOKEN) is empty: set the bearer token that adding and deleting a bookmark need"))
	}
	if o.DB == "" {
		errs = append(errs, errors.New("--db (DB) is empty: set the path of the SQLite database file"))
	}
	if _, port, err := net.SplitHostPort(o.Address); err != nil || port == "" {
		errs = append(errs, fmt.Errorf("--address (ADDRESS) %q has no port: set it as host:port, for example 127.0.0.1:8080", o.Address))
	}
	return errors.Join(errs...)
}

// fail prints err and ends the program with the exit code of a usage error.
func fail(err error) {
	fmt.Fprintln(os.Stderr, err)
	os.Exit(exitUsage)
}

// serve serves the bookmarks until ctx ends.
func serve(ctx context.Context, opts options) (err error) {
	log.Printf("[DEBUG] options: %+v", opts)
	st, err := store.Open(ctx, opts.DB)
	if err != nil {
		return fmt.Errorf("open the store: %w", err)
	}
	defer func() {
		if cerr := st.Close(); cerr != nil {
			err = errors.Join(err, cerr)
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
