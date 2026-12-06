package main

import (
	"io"
	"net/http"
	"testing"
)

func TestEveryPortAnswersAtOnce(t *testing.T) {
	first, err := listen("127.0.0.1:0", http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) { _, _ = w.Write([]byte("first")) }))
	if err != nil {
		t.Fatal(err)
	}
	second, err := listen("127.0.0.1:0", http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) { _, _ = w.Write([]byte("second")) }))
	if err != nil {
		t.Fatal(err)
	}
	for addr, want := range map[string]string{first: "first", second: "second"} {
		resp, err := http.Get("http://" + addr + "/")
		if err != nil {
			t.Fatalf("%s: %v", addr, err)
		}
		body, _ := io.ReadAll(resp.Body)
		resp.Body.Close()
		if string(body) != want {
			t.Errorf("%s answered %q, want %q", addr, body, want)
		}
	}
}

func TestAPortInUseIsAnErrorNotAnExit(t *testing.T) {
	addr, err := listen("127.0.0.1:0", http.NotFoundHandler())
	if err != nil {
		t.Fatal(err)
	}
	if _, err := listen(addr, http.NotFoundHandler()); err == nil {
		t.Error("binding a taken port succeeded")
	}
}
