package webhook

import (
	"context"
	"fmt"
	"io"
	"log"
	"net/http"
	"net/http/httptest"
	"time"
)

func ExampleNew() {
	sender := New("https://example.com/hooks", "the shared secret", WithTries(5))
	if err := sender.Send(context.Background(), map[string]string{"event": "paid"}); err != nil {
		log.Printf("[WARN] deliver the payment event: %v", err)
	}
}

func ExampleSender_Send() {
	const secret = "the shared secret"
	hooks := Verify(secret)(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		body, err := io.ReadAll(r.Body)
		if err != nil {
			http.Error(w, "the body cannot be read", http.StatusBadRequest)
			return
		}
		fmt.Printf("got %s\n", body)
	}))
	srv := httptest.NewServer(hooks)
	defer srv.Close()

	if err := New(srv.URL, secret).Send(context.Background(), map[string]string{"event": "paid"}); err != nil {
		fmt.Println(err)
	}
	// Output: got {"event":"paid"}
}

func ExampleVerify() {
	hooks := http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusNoContent)
	})
	mux := http.NewServeMux()
	mux.Handle("POST /hooks", Verify("the shared secret")(hooks))
	srv := &http.Server{Addr: ":8080", Handler: mux, ReadHeaderTimeout: 5 * time.Second}
	log.Printf("[INFO] serve on :8080: %v", srv.ListenAndServe())
}
