package main

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"html"
	"log"
	"net/http"
	"net/url"
	"os"
	"strconv"
	"strings"
	"time"
)

const (
	defaultSecretPrefix = "shannon-github-user-"
	stateLasts          = 10 * time.Minute
	refusal             = "Only people on the developer list, with a GitHub login, may connect a GitHub account."
)

type Signin struct {
	DevelopersFile string
	BaseURL        string
	SecretPrefix   string
	EmailHeader    string
	GitHub         *GitHub
	Kube           *Kube
	now            func() time.Time
}

func (s *Signin) secretName(developer string) string {
	if s.SecretPrefix == "" {
		return defaultSecretPrefix + developer
	}
	return s.SecretPrefix + developer
}

func runSignin() {
	kube, err := kubeFromServiceAccount()
	if err != nil {
		log.Fatal(err)
	}
	s := &Signin{
		DevelopersFile: required("DEVELOPERS_FILE"),
		BaseURL:        required("BASE_URL"),
		SecretPrefix:   orDefault("SECRET_PREFIX", defaultSecretPrefix),
		EmailHeader:    required("EMAIL_HEADER"),
		GitHub: &GitHub{
			URL:          orDefault("GITHUB_URL", "https://github.com"),
			APIURL:       orDefault("GITHUB_API_URL", "https://api.github.com"),
			ClientID:     required("GITHUB_APP_CLIENT_ID"),
			ClientSecret: required("GITHUB_APP_CLIENT_SECRET"),
		},
		Kube: kube,
	}
	serve(":8081", s.Internal())
	serve(":8080", s.Handler())
	select {}
}

func (s *Signin) clock() time.Time {
	if s.now == nil {
		return time.Now()
	}
	return s.now()
}

func (s *Signin) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /github/healthz", healthz)
	mux.HandleFunc("GET /github", s.page)
	mux.HandleFunc("GET /github/login", s.login)
	mux.HandleFunc("GET /github/callback", s.callback)
	return mux
}

func (s *Signin) Internal() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", healthz)
	mux.HandleFunc("/api/v1/getparams.execute", s.getparams)
	mux.HandleFunc("POST /refresh/{name}", s.refresh)
	return mux
}

func healthz(w http.ResponseWriter, _ *http.Request) {
	_, _ = w.Write([]byte("ok"))
}

func (s *Signin) callbackURL() string { return s.BaseURL + "/github/callback" }

func (s *Signin) developer(w http.ResponseWriter, r *http.Request) (Developer, bool) {
	developers, err := readDevelopers(s.DevelopersFile)
	if err != nil {
		http.Error(w, "the developer list is unreadable: "+err.Error(), http.StatusInternalServerError)
		return Developer{}, false
	}
	d, ok := developerByEmail(developers, r.Header.Get(s.EmailHeader))
	if !ok {
		http.Error(w, refusal, http.StatusForbidden)
		return Developer{}, false
	}
	return d, true
}

func (s *Signin) page(w http.ResponseWriter, r *http.Request) {
	d, ok := s.developer(w, r)
	if !ok {
		return
	}
	if secret, err := s.Kube.readSecret(r.Context(), s.secretName(d.Name)); err == nil && secret["login"] != "" {
		signedIn(w, secret["login"])
		return
	}
	render(w, http.StatusOK, fmt.Sprintf(`<h1>GitHub</h1>
<p>Shannon's terminal will clone, push and open pull requests as you.</p>
<p><a href="/github/login">Sign in with GitHub as <b>%s</b></a></p>`, html.EscapeString(d.GitHub)))
}

func signedIn(w http.ResponseWriter, login string) {
	render(w, http.StatusOK, fmt.Sprintf(`<h1>GitHub</h1>
<p>Signed in as <b>%s</b>. Your terminal in Shannon acts as you on GitHub.</p>
<p>To revoke it, remove the app under GitHub → Settings → Applications, then <a href="/github/login">sign in again</a> when you want it back.</p>`,
		html.EscapeString(login)))
}

func (s *Signin) login(w http.ResponseWriter, r *http.Request) {
	d, ok := s.developer(w, r)
	if !ok {
		return
	}
	q := url.Values{
		"client_id":    {s.GitHub.ClientID},
		"redirect_uri": {s.callbackURL()},
		"state":        {s.state(d.Email)},
	}
	http.Redirect(w, r, s.GitHub.URL+"/login/oauth/authorize?"+q.Encode(), http.StatusFound)
}

func (s *Signin) callback(w http.ResponseWriter, r *http.Request) {
	d, ok := s.developer(w, r)
	if !ok {
		return
	}
	email, ok := s.verifyState(r.URL.Query().Get("state"))
	code := r.URL.Query().Get("code")
	if !ok || !strings.EqualFold(email, d.Email) || code == "" {
		http.Error(w, "This sign-in did not start here, or took too long. Start again.", http.StatusBadRequest)
		return
	}
	token, err := s.GitHub.exchange(r.Context(), code, s.callbackURL(), s.clock())
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadGateway)
		return
	}
	login, err := s.GitHub.login(r.Context(), token.AccessToken)
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadGateway)
		return
	}
	if !strings.EqualFold(login, d.GitHub) {
		http.Error(w, fmt.Sprintf("GitHub signed you in as %s, but the developer list has you as %s. Sign in to GitHub as %s and try again.",
			login, d.GitHub, d.GitHub), http.StatusForbidden)
		return
	}
	if err := s.Kube.writeSecret(r.Context(), s.secretName(d.Name), secretData(token, login)); err != nil {
		http.Error(w, "storing the token: "+err.Error(), http.StatusBadGateway)
		return
	}
	signedIn(w, login)
}

func secretData(token Token, login string) map[string]string {
	return map[string]string{
		"access_token":  token.AccessToken,
		"refresh_token": token.RefreshToken,
		"expires_at":    token.ExpiresAt.Format(time.RFC3339),
		"login":         login,
	}
}

func (s *Signin) getparams(w http.ResponseWriter, _ *http.Request) {
	developers, err := readDevelopers(s.DevelopersFile)
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]any{"output": map[string]any{"parameters": developers}})
}

func (s *Signin) refresh(w http.ResponseWriter, r *http.Request) {
	developers, err := readDevelopers(s.DevelopersFile)
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	d, ok := developerByName(developers, r.PathValue("name"))
	if !ok {
		http.NotFound(w, r)
		return
	}
	name := s.secretName(d.Name)
	secret, err := s.Kube.readSecret(r.Context(), name)
	if errors.Is(err, os.ErrNotExist) {
		http.NotFound(w, r)
		return
	}
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadGateway)
		return
	}
	token, err := s.GitHub.refresh(r.Context(), secret["refresh_token"], s.clock())
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadGateway)
		return
	}
	if err := s.Kube.patchSecret(r.Context(), name, secretData(token, secret["login"])); err != nil {
		http.Error(w, err.Error(), http.StatusBadGateway)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (s *Signin) state(email string) string {
	nonce := make([]byte, 16)
	if _, err := rand.Read(nonce); err != nil {
		panic(err)
	}
	payload := fmt.Sprintf("%s|%d|%s", email, s.clock().Add(stateLasts).Unix(), hex.EncodeToString(nonce))
	return base64.RawURLEncoding.EncodeToString([]byte(payload + "|" + s.sign(payload)))
}

func (s *Signin) verifyState(state string) (string, bool) {
	decoded, err := base64.RawURLEncoding.DecodeString(state)
	if err != nil {
		return "", false
	}
	parts := strings.Split(string(decoded), "|")
	if len(parts) != 4 {
		return "", false
	}
	payload := strings.Join(parts[:3], "|")
	expires, err := strconv.ParseInt(parts[1], 10, 64)
	if err != nil || !hmac.Equal([]byte(parts[3]), []byte(s.sign(payload))) || s.clock().Unix() >= expires {
		return "", false
	}
	return parts[0], true
}

func (s *Signin) sign(payload string) string {
	mac := hmac.New(sha256.New, []byte(s.GitHub.ClientSecret))
	mac.Write([]byte(payload))
	return hex.EncodeToString(mac.Sum(nil))
}

func render(w http.ResponseWriter, status int, body string) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(status)
	_, _ = fmt.Fprintf(w, "<!doctype html><title>Shannon · GitHub</title>%s", body)
}
