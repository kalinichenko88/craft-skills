// Command bookmarks is an HTTP service that keeps bookmarks in SQLite.
package main

import (
	"context"
	"errors"
	"flag"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"
)

// Config holds the settings of the service.
type Config struct {
	Addr   string
	DBPath string
}

// loadConfig reads the settings from the flags, with the environment
// variables BOOKMARKS_ADDR and BOOKMARKS_DB as defaults.
func loadConfig(args []string, getenv func(string) string) (Config, error) {
	cfg := Config{
		Addr:   envOr(getenv, "BOOKMARKS_ADDR", ":8080"),
		DBPath: envOr(getenv, "BOOKMARKS_DB", "bookmarks.db"),
	}
	fs := flag.NewFlagSet("bookmarks", flag.ContinueOnError)
	fs.StringVar(&cfg.Addr, "addr", cfg.Addr, "address to listen on (env BOOKMARKS_ADDR)")
	fs.StringVar(&cfg.DBPath, "db", cfg.DBPath, "path of the SQLite database file (env BOOKMARKS_DB)")
	if err := fs.Parse(args); err != nil {
		return Config{}, err
	}
	return cfg, nil
}

func envOr(getenv func(string) string, key, fallback string) string {
	if v := getenv(key); v != "" {
		return v
	}
	return fallback
}

func main() {
	cfg, err := loadConfig(os.Args[1:], os.Getenv)
	if errors.Is(err, flag.ErrHelp) {
		os.Exit(0)
	}
	if err != nil {
		os.Exit(2) // The flag package has already printed the error and usage.
	}

	store, err := OpenStore(cfg.DBPath)
	if err != nil {
		log.Fatal(err)
	}
	defer store.Close()

	srv := &http.Server{
		Addr:              cfg.Addr,
		Handler:           NewHandler(store),
		ReadHeaderTimeout: 5 * time.Second,
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	errc := make(chan error, 1)
	go func() {
		log.Printf("listening on %s, database %s", cfg.Addr, cfg.DBPath)
		errc <- srv.ListenAndServe()
	}()

	select {
	case err := <-errc:
		if !errors.Is(err, http.ErrServerClosed) {
			log.Print(err)
			store.Close()
			os.Exit(1)
		}
	case <-ctx.Done():
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if err := srv.Shutdown(shutdownCtx); err != nil {
			log.Printf("shutdown: %v", err)
		}
	}
}
