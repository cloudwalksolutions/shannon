package main

import (
	"encoding/base64"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

func base64Of(s string) string { return base64.StdEncoding.EncodeToString([]byte(s)) }

type upstream struct {
	*httptest.Server
	auth atomic.Pointer[string]
	path atomic.Pointer[string]
}

func newUpstream(t *testing.T) *upstream {
	t.Helper()
	u := &upstream{}
	u.Server = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		auth, path := r.Header.Get("Authorization"), r.URL.RequestURI()
		u.auth.Store(&auth)
		u.path.Store(&path)
		_, _ = w.Write([]byte("upstream says hi"))
	}))
	t.Cleanup(u.Close)
	return u
}

func (u *upstream) saw() (auth, path string) {
	if a := u.auth.Load(); a != nil {
		auth = *a
	}
	if p := u.path.Load(); p != nil {
		path = *p
	}
	return auth, path
}

func secretDir(t *testing.T, data map[string]string) string {
	t.Helper()
	dir := t.TempDir()
	for key, value := range data {
		if err := os.WriteFile(filepath.Join(dir, key), []byte(value), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	return dir
}

func newSidecar(t *testing.T, github, api *upstream, dir string) (*Sidecar, *atomic.Int32) {
	t.Helper()
	refreshes := &atomic.Int32{}
	signin := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost || r.URL.Path != "/refresh/ada" {
			t.Errorf("unexpected refresh call %s %s", r.Method, r.URL.Path)
		}
		refreshes.Add(1)
		w.WriteHeader(http.StatusNoContent)
	}))
	t.Cleanup(signin.Close)
	return &Sidecar{
		SecretDir: dir,
		Name:      "ada",
		Signin:    signin.URL,
		BaseURL:   baseURL,
		GitHub:    &GitHub{URL: github.URL, APIURL: api.URL},
		now:       func() time.Time { return time.Date(2026, 11, 30, 12, 0, 0, 0, time.UTC) },
	}, refreshes
}

func through(t *testing.T, s *Sidecar, host, target string) *httptest.ResponseRecorder {
	t.Helper()
	r := httptest.NewRequest(http.MethodGet, "http://"+host+target, nil)
	r.Host = host
	r.Header.Set("Authorization", "token proxy")
	w := httptest.NewRecorder()
	s.Handler().ServeHTTP(w, r)
	return w
}

func TestGitAndGhReachGitHubAsThePerson(t *testing.T) {
	github, api := newUpstream(t), newUpstream(t)
	s, refreshes := newSidecar(t, github, api, secretDir(t, map[string]string{
		"access_token": "user-token", "expires_at": "2026-11-30T20:00:00Z", "refresh_token": "r", "login": "ada-gh",
	}))

	w := through(t, s, "github.localhost", "/example-org/example-repo.git/info/refs?service=git-upload-pack")
	auth, path := github.saw()
	if w.Code != http.StatusOK || auth != "Basic "+base64Of("x-access-token:user-token") || path != "/example-org/example-repo.git/info/refs?service=git-upload-pack" {
		t.Errorf("git: %d auth %q path %q", w.Code, auth, path)
	}

	w = through(t, s, "api.github.localhost", "/repos/example-org/example-repo/pulls")
	auth, path = api.saw()
	if w.Code != http.StatusOK || auth != "Bearer user-token" || path != "/repos/example-org/example-repo/pulls" {
		t.Errorf("api: %d auth %q path %q", w.Code, auth, path)
	}

	w = through(t, s, "github.localhost", "/example-org/example-repo/settings")
	if w.Code != http.StatusNotFound {
		t.Errorf("a non-git path on github.localhost got %d", w.Code)
	}
	if refreshes.Load() != 0 {
		t.Errorf("a fresh token asked for %d refreshes", refreshes.Load())
	}
}

func TestWithoutASignInEveryRequestSaysWhereToGetOne(t *testing.T) {
	github, api := newUpstream(t), newUpstream(t)
	s, _ := newSidecar(t, github, api, t.TempDir())
	w := through(t, s, "api.github.localhost", "/user")
	if w.Code != http.StatusUnauthorized || !strings.Contains(w.Body.String(), baseURL+"/github") {
		t.Errorf("got %d %q", w.Code, w.Body.String())
	}
	if auth, _ := api.saw(); auth != "" {
		t.Errorf("reached GitHub with %q", auth)
	}
}

func TestATokenNearExpiryIsRefreshedOnce(t *testing.T) {
	github, api := newUpstream(t), newUpstream(t)
	s, refreshes := newSidecar(t, github, api, secretDir(t, map[string]string{
		"access_token": "user-token", "expires_at": "2026-11-30T12:05:00Z", "refresh_token": "r", "login": "ada-gh",
	}))
	for range 3 {
		if w := through(t, s, "api.github.localhost", "/user"); w.Code != http.StatusOK {
			t.Errorf("a token still valid for five minutes got %d", w.Code)
		}
	}
	if refreshes.Load() != 1 {
		t.Errorf("asked for %d refreshes, want 1", refreshes.Load())
	}
}

func TestAnExpiredTokenIsNotSent(t *testing.T) {
	github, api := newUpstream(t), newUpstream(t)
	s, _ := newSidecar(t, github, api, secretDir(t, map[string]string{
		"access_token": "stale", "expires_at": "2026-11-30T11:00:00Z", "refresh_token": "r", "login": "ada-gh",
	}))
	w := through(t, s, "api.github.localhost", "/user")
	if w.Code != http.StatusUnauthorized {
		t.Errorf("got %d", w.Code)
	}
	if auth, _ := api.saw(); auth != "" {
		t.Errorf("sent the stale token as %q", auth)
	}
}
