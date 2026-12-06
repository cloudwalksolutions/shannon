package main

import (
	"log"
	"net"
	"net/http"
	"os"
	"time"
)

func main() {
	if len(os.Args) != 2 {
		log.Fatal("usage: github-proxy signin|sidecar")
	}
	switch os.Args[1] {
	case "signin":
		runSignin()
	case "sidecar":
		runSidecar()
	default:
		log.Fatalf("unknown mode %q: signin or sidecar", os.Args[1])
	}
}

func required(name string) string {
	value := os.Getenv(name)
	if value == "" {
		log.Fatalf("%s is required", name)
	}
	return value
}

func orDefault(name, fallback string) string {
	if value := os.Getenv(name); value != "" {
		return value
	}
	return fallback
}

func listen(addr string, handler http.Handler) (string, error) {
	listener, err := net.Listen("tcp", addr)
	if err != nil {
		return "", err
	}
	server := &http.Server{Handler: handler, ReadHeaderTimeout: 5 * time.Second}
	go func() { log.Fatal(server.Serve(listener)) }()
	return listener.Addr().String(), nil
}

func serve(addr string, handler http.Handler) {
	if _, err := listen(addr, handler); err != nil {
		log.Fatal(err)
	}
}
