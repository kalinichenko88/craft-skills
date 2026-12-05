// Command bookmarks keeps bookmarks in SQLite and serves them as a JSON API over HTTP.
package main

import (
	"context"
	"errors"
	"fmt"
	"log"
	"net"
	"net/url"
	"os"
	"os/signal"
	"runtime/debug"
	"sync"
	"syscall"
	"time"

	"github.com/go-pkgz/lgr"
	"github.com/go-pkgz/rest/realip"
	"github.com/jessevdk/go-flags"

	"example.com/bookmarks/internal/api"
	"example.com/bookmarks/internal/sqlite"
	"example.com/bookmarks/internal/title"
)

// The exit codes of the program; --help exits with 0.
const (
	exitError = 1 // the service failed
	exitUsage = 2 // an option is wrong
)

type options struct {
	Address        string   `long:"address" env:"ADDRESS" default:"127.0.0.1:8080" description:"host:port to listen on"`
	DB             string   `long:"db" env:"DB" default:"bookmarks.db" description:"path of the database file"`
	Token          string   `long:"token" env:"TOKEN" required:"true" description:"password of basic auth to add and delete bookmarks"`
	TrustedProxies []string `long:"trusted-proxy" env:"TRUSTED_PROXIES" env-delim:"," description:"address or network of a trusted proxy"`
	Timeouts       struct {
		Header   time.Duration `long:"header" env:"HEADER" default:"3s" description:"time to read the headers of a request"`
		Read     time.Duration `long:"read" env:"READ" default:"10s" description:"time to read a whole request"`
		Write    time.Duration `long:"write" env:"WRITE" default:"10s" description:"time to write a reply"`
		Idle     time.Duration `long:"idle" env:"IDLE" default:"1m" description:"time a keep-alive connection waits for its next request"`
		Shutdown time.Duration `long:"shutdown" env:"SHUTDOWN" default:"5s" description:"time requests and the title work get to end at a stop"`
		DB       time.Duration `long:"db" env:"DB" default:"5s" description:"time a write waits for the lock of the database file"`
	} `group:"time limits" namespace:"timeout" env-namespace:"TIMEOUT"`
	Title struct {
		URL     string        `long:"url" env:"URL" description:"base URL of the title API; with none, no title is fetched"`
		Key     string        `long:"key" env:"KEY" description:"key of the title API, which --title.url needs"`
		Timeout time.Duration `long:"timeout" env:"TIMEOUT" default:"10s" description:"time a request to the title API gets"`
	} `group:"title API" namespace:"title" env-namespace:"TITLE"`
	Debug bool `long:"debug" env:"DEBUG" description:"write the debug lines to the log too"`
}

func main() {
	setupLog(false) // the lines before the parse have the format of the service too
	var opts options
	_, err := flags.Parse(&opts)
	if flags.WroteHelp(err) {
		return
	}
	if err != nil {
		os.Exit(exitUsage) // go-flags has printed the error
	}
	if err = opts.validate(); err != nil {
		log.Printf("[ERROR] %v", err)
		os.Exit(exitUsage)
	}
	setupLog(opts.Debug, opts.Token, opts.Title.Key)

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	// the shutdown has a limit of its own, so twice that limit means that it hangs
	stopWatch := watchShutdown(ctx, 2*opts.Timeouts.Shutdown, func() {
		log.Printf("[ERROR] the shutdown takes more than %v: exit", 2*opts.Timeouts.Shutdown)
		os.Exit(exitError)
	})
	err = run(ctx, opts)
	stopWatch()
	stop() // not deferred, as os.Exit skips a deferred call
	if err != nil {
		log.Printf("[ERROR] %v", err)
		os.Exit(exitError)
	}
}

// validate checks what go-flags lets through: it takes a variable that is set but empty, as TOKEN=,
// as the value of its option, also of a required option.
func (o *options) validate() error {
	var errs []error
	if o.Token == "" {
		errs = append(errs, errors.New("--token (TOKEN) is empty: set the password to add and delete bookmarks"))
	}
	if o.DB == "" {
		errs = append(errs, errors.New("--db (DB) is empty: set the path of the database file"))
	}
	_, port, err := net.SplitHostPort(o.Address)
	if err != nil || port == "" {
		errs = append(errs, fmt.Errorf("--address (ADDRESS) %q is not host:port: set it as 127.0.0.1:8080", o.Address))
	}
	if _, err = realip.ParseTrustedProxies(o.TrustedProxies); err != nil {
		errs = append(errs, fmt.Errorf("parse --trusted-proxy (TRUSTED_PROXIES), an IP as 10.0.0.1 or a CIDR as 10.0.0.0/8: %w", err))
	}
	if (o.Title.URL == "") != (o.Title.Key == "") {
		errs = append(errs, errors.New("--title.url (TITLE_URL) and --title.key (TITLE_KEY) go together: set both to fetch titles, or neither"))
	}
	if o.Title.URL != "" {
		u, urlErr := url.Parse(o.Title.URL)
		if urlErr != nil || (u.Scheme != "http" && u.Scheme != "https") || u.Host == "" {
			errs = append(errs, fmt.Errorf("--title.url (TITLE_URL) %q is not an absolute http or https url: "+
				"set it as https://titles.example.com", o.Title.URL))
		}
	}
	limits := []struct {
		name  string
		value time.Duration
	}{
		{"--timeout.header (TIMEOUT_HEADER)", o.Timeouts.Header},
		{"--timeout.read (TIMEOUT_READ)", o.Timeouts.Read},
		{"--timeout.write (TIMEOUT_WRITE)", o.Timeouts.Write},
		{"--timeout.idle (TIMEOUT_IDLE)", o.Timeouts.Idle},
		{"--timeout.shutdown (TIMEOUT_SHUTDOWN)", o.Timeouts.Shutdown},
		{"--timeout.db (TIMEOUT_DB)", o.Timeouts.DB},
		{"--title.timeout (TITLE_TIMEOUT)", o.Title.Timeout},
	}
	for _, limit := range limits {
		if limit.value <= 0 {
			errs = append(errs, fmt.Errorf("%s is %v: set a time above zero, as 5s", limit.name, limit.value))
		}
	}
	if o.Timeouts.Header >= o.Timeouts.Shutdown {
		errs = append(errs, fmt.Errorf("--timeout.header (%v) is not below --timeout.shutdown (%v): set it lower, "+
			"as a connection with no request holds the shutdown that long", o.Timeouts.Header, o.Timeouts.Shutdown))
	}
	return errors.Join(errs...)
}

// run is the body of main, apart from the parse of the options and the exit. It opens the database,
// starts the title work when --title.url is set, binds the address and serves until ctx ends, and
// then stops the title work and closes the database. It logs a panic of its goroutine, and panics
// again.
func run(ctx context.Context, opts options) (err error) {
	defer logPanic()
	log.Printf("[DEBUG] options: %+v", opts)

	st, err := sqlite.New(ctx, opts.DB, opts.Timeouts.DB)
	if err != nil {
		return fmt.Errorf("open the database: %w", err)
	}
	defer func() {
		err = errors.Join(err, st.Close()) // the earlier error comes first
	}()

	var titles api.TitleQueue // nil with no --title.url: then no title is fetched
	if opts.Title.URL != "" {
		worker := title.New(st, title.Config{BaseURL: opts.Title.URL, Key: opts.Title.Key, Timeout: opts.Title.Timeout})
		stopWorker := startWorker(ctx, worker, opts.Timeouts.Shutdown)
		defer func() {
			err = errors.Join(err, stopWorker()) // before the close of the database, which the worker uses
		}()
		titles = worker
	}
	srv, err := api.New(st, titles, api.Config{
		Token:           opts.Token,
		Version:         version(),
		TrustedProxies:  opts.TrustedProxies,
		HeaderTimeout:   opts.Timeouts.Header,
		ReadTimeout:     opts.Timeouts.Read,
		WriteTimeout:    opts.Timeouts.Write,
		IdleTimeout:     opts.Timeouts.Idle,
		ShutdownTimeout: opts.Timeouts.Shutdown,
	})
	if err != nil {
		return fmt.Errorf("make the api server: %w", err)
	}
	var lc net.ListenConfig
	ln, err := lc.Listen(ctx, "tcp", opts.Address)
	if err != nil {
		return fmt.Errorf("listen on %s: %w", opts.Address, err)
	}
	if err = srv.Run(ctx, ln); err != nil {
		return fmt.Errorf("run the api server: %w", err)
	}
	return nil
}

// setupLog sends the log, the lines of the package log too, through lgr to stdout, with stars in
// the place of each secret.
func setupLog(debugMode bool, secrets ...string) {
	opts := []lgr.Option{lgr.Msec, lgr.LevelBraces, lgr.StackTraceOnError, lgr.Secret(secrets...)}
	if debugMode {
		opts = append(opts, lgr.Debug, lgr.CallerFile, lgr.CallerFunc)
	}
	lgr.Setup(opts...)
	lgr.SetupStdLogger(opts...)
}

// logPanic, deferred, logs the panic of its goroutine and panics again with the same value: the log
// keeps the cause, and the program still ends as a panic ends it.
func logPanic() {
	if r := recover(); r != nil {
		log.Printf("[ERROR] panic: %v", r) // the option StackTraceOnError of lgr adds the stack
		panic(r)
	}
}

// watchShutdown starts a watcher that calls exit when ctx has ended and the returned stop is not
// called within limit. The stop ends the watcher and waits for it.
func watchShutdown(ctx context.Context, limit time.Duration, exit func()) func() {
	stopped := make(chan struct{})
	var wg sync.WaitGroup
	wg.Go(func() {
		select {
		case <-stopped:
			return
		case <-ctx.Done(): // the shutdown has started
		}
		limitCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), limit)
		defer cancel()
		select {
		case <-stopped: // the shutdown ended in time
		case <-limitCtx.Done():
			exit()
		}
	})
	return sync.OnceFunc(func() {
		close(stopped)
		wg.Wait()
	})
}

// startWorker runs worker in a goroutine until ctx ends or the returned stop is called. The stop ends
// the worker and waits for it up to limit, and fails when the worker runs past it.
func startWorker(ctx context.Context, worker *title.Worker, limit time.Duration) func() error {
	ctx, cancel := context.WithCancel(ctx)
	done := make(chan struct{})
	go func() {
		defer close(done)
		worker.Run(ctx)
	}()
	return func() error {
		cancel()
		select {
		case <-done:
			return nil
		case <-time.After(limit):
			return fmt.Errorf("stop the title worker: it runs past %v", limit)
		}
	}
}

// version returns the version of the module that go build put into the binary, as
// v0.0.0-20261201100000-0123456789ab for a commit with no tag.
func version() string {
	info, ok := debug.ReadBuildInfo()
	if !ok {
		return "unknown" // a binary built with no module support
	}
	return info.Main.Version
}
