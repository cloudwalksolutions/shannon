package main

import (
	"encoding/json"
	"maps"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
	"time"
)

const (
	clientID     = "Iv1.client"
	clientSecret = "oauth-secret"
	baseURL      = "https://shannon.example.ai"
)

var ada = Developer{Name: "ada", Email: "ada@example.io", GitHub: "ada-gh"}

type fakeGitHub struct {
	*httptest.Server
	login         string
	codes         map[string]string
	refreshes     int
	lastExchanged url.Values
}

func newGitHub(t *testing.T) *fakeGitHub {
	t.Helper()
	g := &fakeGitHub{codes: map[string]string{"good-code": "user-token-1"}}
	mux := http.NewServeMux()
	mux.HandleFunc("POST /login/oauth/access_token", func(w http.ResponseWriter, r *http.Request) {
		if err := r.ParseForm(); err != nil {
			t.Fatal(err)
		}
		g.lastExchanged = r.PostForm
		if r.PostForm.Get("client_id") != clientID || r.PostForm.Get("client_secret") != clientSecret {
			http.Error(w, "bad client", http.StatusUnauthorized)
			return
		}
		var access string
		switch r.PostForm.Get("grant_type") {
		case "refresh_token":
			g.refreshes++
			access = "refreshed-" + r.PostForm.Get("refresh_token")
		default:
			access = g.codes[r.PostForm.Get("code")]
		}
		if access == "" {
			_ = json.NewEncoder(w).Encode(map[string]string{"error": "bad_verification_code"})
			return
		}
		_ = json.NewEncoder(w).Encode(map[string]any{
			"access_token": access, "expires_in": 28800,
			"refresh_token": "refresh-of-" + access, "refresh_token_expires_in": 15811200,
			"token_type": "bearer",
		})
	})
	mux.HandleFunc("GET /user", func(w http.ResponseWriter, r *http.Request) {
		if !strings.HasPrefix(r.Header.Get("Authorization"), "Bearer ") {
			http.Error(w, "no token", http.StatusUnauthorized)
			return
		}
		_ = json.NewEncoder(w).Encode(map[string]string{"login": g.login})
	})
	g.Server = httptest.NewServer(mux)
	t.Cleanup(g.Close)
	return g
}

type fakeKube struct {
	*httptest.Server
	mu      sync.Mutex
	secrets map[string]map[string]string
	creates int
	patches int
}

func newKube(t *testing.T) *fakeKube {
	t.Helper()
	k := &fakeKube{secrets: map[string]map[string]string{}}
	mux := http.NewServeMux()
	mux.HandleFunc("POST /api/v1/namespaces/shannon/secrets", func(w http.ResponseWriter, r *http.Request) {
		var body struct {
			Metadata   struct{ Name string } `json:"metadata"`
			StringData map[string]string     `json:"stringData"`
		}
		if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
			t.Fatal(err)
		}
		k.mu.Lock()
		defer k.mu.Unlock()
		k.creates++
		if _, exists := k.secrets[body.Metadata.Name]; exists {
			w.WriteHeader(http.StatusConflict)
			return
		}
		k.secrets[body.Metadata.Name] = body.StringData
		w.WriteHeader(http.StatusCreated)
	})
	mux.HandleFunc("PATCH /api/v1/namespaces/shannon/secrets/{name}", func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("Content-Type") != "application/merge-patch+json" {
			http.Error(w, "not a merge patch", http.StatusUnsupportedMediaType)
			return
		}
		var body struct {
			StringData map[string]string `json:"stringData"`
		}
		if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
			t.Fatal(err)
		}
		k.mu.Lock()
		defer k.mu.Unlock()
		k.patches++
		current, exists := k.secrets[r.PathValue("name")]
		if !exists {
			http.NotFound(w, r)
			return
		}
		maps.Copy(current, body.StringData)
		w.WriteHeader(http.StatusOK)
	})
	mux.HandleFunc("GET /api/v1/namespaces/shannon/secrets/{name}", func(w http.ResponseWriter, r *http.Request) {
		k.mu.Lock()
		defer k.mu.Unlock()
		data, exists := k.secrets[r.PathValue("name")]
		if !exists {
			http.NotFound(w, r)
			return
		}
		encoded := map[string]string{}
		for key, value := range data {
			encoded[key] = base64Of(value)
		}
		_ = json.NewEncoder(w).Encode(map[string]any{"data": encoded})
	})
	k.Server = httptest.NewServer(mux)
	t.Cleanup(k.Close)
	return k
}

func (k *fakeKube) secret(name string) map[string]string {
	k.mu.Lock()
	defer k.mu.Unlock()
	return k.secrets[name]
}

func developersFile(t *testing.T, developers ...Developer) string {
	t.Helper()
	path := filepath.Join(t.TempDir(), "developers.json")
	b, err := json.Marshal(developers)
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, b, 0o600); err != nil {
		t.Fatal(err)
	}
	return path
}

func newSignin(t *testing.T, github *fakeGitHub, kube *fakeKube) *Signin {
	t.Helper()
	return &Signin{
		DevelopersFile: developersFile(t, ada),
		BaseURL:        baseURL,
		EmailHeader:    "X-Example-Email",
		GitHub:         &GitHub{URL: github.URL, APIURL: github.URL, ClientID: clientID, ClientSecret: clientSecret},
		Kube:           &Kube{URL: kube.URL, Namespace: "shannon", Token: "sa-token"},
		now:            func() time.Time { return time.Date(2026, 11, 30, 12, 0, 0, 0, time.UTC) },
	}
}

func get(t *testing.T, h http.Handler, target, email string) *httptest.ResponseRecorder {
	t.Helper()
	r := httptest.NewRequest(http.MethodGet, target, nil)
	if email != "" {
		r.Header.Set("X-Example-Email", email)
	}
	w := httptest.NewRecorder()
	h.ServeHTTP(w, r)
	return w
}

func TestOnlyADeclaredDeveloperMaySignIn(t *testing.T) {
	s := newSignin(t, newGitHub(t), newKube(t))
	for _, email := range []string{"", "stranger@example.io"} {
		w := get(t, s.Handler(), "/github", email)
		if w.Code != http.StatusForbidden || !strings.Contains(w.Body.String(), "developer list") {
			t.Errorf("email %q: got %d %q, want 403 naming the developer list", email, w.Code, w.Body.String())
		}
	}
	w := get(t, s.Handler(), "/github", "Ada@Example.io")
	if w.Code != http.StatusOK || !strings.Contains(w.Body.String(), "ada-gh") {
		t.Errorf("got %d %q, want the page offering to sign in as ada-gh", w.Code, w.Body.String())
	}
}

func TestLoginSendsThePersonToGitHubWithASignedState(t *testing.T) {
	github := newGitHub(t)
	s := newSignin(t, github, newKube(t))
	w := get(t, s.Handler(), "/github/login", ada.Email)
	if w.Code != http.StatusFound {
		t.Fatalf("got %d, want a redirect", w.Code)
	}
	to, err := url.Parse(w.Header().Get("Location"))
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(to.String(), github.URL+"/login/oauth/authorize?") {
		t.Errorf("redirected to %s, want GitHub's authorize page", to)
	}
	q := to.Query()
	if q.Get("client_id") != clientID || q.Get("redirect_uri") != baseURL+"/github/callback" {
		t.Errorf("query %v", q)
	}
	if email, ok := s.verifyState(q.Get("state")); !ok || email != ada.Email {
		t.Errorf("state %q verifies as %q %v, want %s", q.Get("state"), email, ok, ada.Email)
	}
	if _, ok := s.verifyState(q.Get("state") + "x"); ok {
		t.Error("a tampered state verified")
	}
}

func TestCallbackStoresTheTokenOfTheDeclaredGitHubAccount(t *testing.T) {
	github := newGitHub(t)
	github.login = "ada-gh"
	kube := newKube(t)
	s := newSignin(t, github, kube)
	state := s.state(ada.Email)

	w := get(t, s.Handler(), "/github/callback?code=good-code&state="+url.QueryEscape(state), ada.Email)
	if w.Code != http.StatusOK || !strings.Contains(w.Body.String(), "ada-gh") {
		t.Fatalf("got %d %q", w.Code, w.Body.String())
	}
	if github.lastExchanged.Get("code") != "good-code" || github.lastExchanged.Get("redirect_uri") != baseURL+"/github/callback" {
		t.Errorf("exchanged %v", github.lastExchanged)
	}
	want := map[string]string{
		"access_token":  "user-token-1",
		"refresh_token": "refresh-of-user-token-1",
		"expires_at":    "2026-11-30T20:00:00Z",
		"login":         "ada-gh",
	}
	if got := kube.secret("shannon-github-user-ada"); !equalData(got, want) {
		t.Errorf("secret %v, want %v", got, want)
	}

	github.codes["second-code"] = "user-token-2"
	w = get(t, s.Handler(), "/github/callback?code=second-code&state="+url.QueryEscape(s.state(ada.Email)), ada.Email)
	if w.Code != http.StatusOK {
		t.Fatalf("second sign-in got %d %q", w.Code, w.Body.String())
	}
	if got := kube.secret("shannon-github-user-ada")["access_token"]; got != "user-token-2" {
		t.Errorf("second sign-in left %q", got)
	}
	if kube.patches != 1 {
		t.Errorf("second sign-in patched %d times, want 1", kube.patches)
	}
}

func TestTheSecretIsNamedForTheAppItServes(t *testing.T) {
	github := newGitHub(t)
	github.login = "ada-gh"
	kube := newKube(t)
	s := newSignin(t, github, kube)
	s.SecretPrefix = "hub-github-user-"
	w := get(t, s.Handler(), "/github/callback?code=good-code&state="+url.QueryEscape(s.state(ada.Email)), ada.Email)
	if w.Code != http.StatusOK {
		t.Fatalf("got %d %q", w.Code, w.Body.String())
	}
	if kube.secret("hub-github-user-ada") == nil || kube.secret("shannon-github-user-ada") != nil {
		t.Errorf("secrets written: %v", kube.secrets)
	}
}

func TestCallbackRefusesAnotherGitHubAccountAndABadState(t *testing.T) {
	github := newGitHub(t)
	github.login = "someone-else"
	kube := newKube(t)
	s := newSignin(t, github, kube)

	w := get(t, s.Handler(), "/github/callback?code=good-code&state="+url.QueryEscape(s.state(ada.Email)), ada.Email)
	if w.Code != http.StatusForbidden || !strings.Contains(w.Body.String(), "ada-gh") {
		t.Errorf("got %d %q, want 403 naming ada-gh", w.Code, w.Body.String())
	}
	w = get(t, s.Handler(), "/github/callback?code=good-code&state=forged", ada.Email)
	if w.Code != http.StatusBadRequest {
		t.Errorf("forged state got %d", w.Code)
	}
	if kube.creates != 0 || kube.patches != 0 {
		t.Errorf("a refused sign-in wrote a secret: %d creates, %d patches", kube.creates, kube.patches)
	}
}

func TestArgoCDReadsTheDevelopersAsPluginParameters(t *testing.T) {
	s := newSignin(t, newGitHub(t), newKube(t))
	for _, method := range []string{http.MethodGet, http.MethodPost} {
		r := httptest.NewRequest(method, "/api/v1/getparams.execute", strings.NewReader("{}"))
		w := httptest.NewRecorder()
		s.Internal().ServeHTTP(w, r)
		var got struct {
			Output struct{ Parameters []Developer }
		}
		if err := json.NewDecoder(w.Body).Decode(&got); err != nil || w.Code != http.StatusOK {
			t.Fatalf("%s: %d %v", method, w.Code, err)
		}
		if len(got.Output.Parameters) != 1 || got.Output.Parameters[0] != ada {
			t.Errorf("%s: parameters %v", method, got.Output.Parameters)
		}
	}
}

func TestRefreshRenewsAStoredTokenInPlace(t *testing.T) {
	github := newGitHub(t)
	kube := newKube(t)
	kube.secrets["shannon-github-user-ada"] = map[string]string{
		"access_token": "old", "refresh_token": "r1", "expires_at": "2026-11-30T12:05:00Z", "login": "ada-gh",
	}
	s := newSignin(t, github, kube)
	r := httptest.NewRequest(http.MethodPost, "/refresh/ada", nil)
	w := httptest.NewRecorder()
	s.Internal().ServeHTTP(w, r)
	if w.Code != http.StatusNoContent {
		t.Fatalf("got %d %q", w.Code, w.Body.String())
	}
	got := kube.secret("shannon-github-user-ada")
	if got["access_token"] != "refreshed-r1" || got["refresh_token"] != "refresh-of-refreshed-r1" || got["expires_at"] != "2026-11-30T20:00:00Z" {
		t.Errorf("secret after refresh %v", got)
	}
	w = httptest.NewRecorder()
	s.Internal().ServeHTTP(w, httptest.NewRequest(http.MethodPost, "/refresh/nobody", nil))
	if w.Code != http.StatusNotFound {
		t.Errorf("unknown developer got %d", w.Code)
	}
}

func equalData(got, want map[string]string) bool {
	if len(got) != len(want) {
		return false
	}
	for key, value := range want {
		if got[key] != value {
			return false
		}
	}
	return true
}
