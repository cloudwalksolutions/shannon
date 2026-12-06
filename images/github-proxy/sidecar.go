package main

import (
	"context"
	"encoding/base64"
	"errors"
	"log"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"time"
)

const (
	refreshBefore  = 10 * time.Minute
	refreshAtMost  = time.Minute
	refreshTimeout = 5 * time.Second
)

var gitPath = regexp.MustCompile(`^/[^/]+/[^/]+(?:\.git)?/(?:info/refs|git-upload-pack|git-receive-pack)$`)

type Sidecar struct {
	SecretDir string
	Name      string
	Signin    string
	BaseURL   string
	GitHub    *GitHub
	now       func() time.Time

	mu             sync.Mutex
	refreshAskedAt time.Time
}

func runSidecar() {
	s := &Sidecar{
		SecretDir: orDefault("SECRET_DIR", "/var/run/github-user"),
		Name:      required("DEVELOPER"),
		Signin:    required("SIGNIN_URL"),
		BaseURL:   required("BASE_URL"),
		GitHub: &GitHub{
			URL:    orDefault("GITHUB_URL", "https://github.com"),
			APIURL: orDefault("GITHUB_API_URL", "https://api.github.com"),
		},
	}
	serve("127.0.0.1:80", s.Handler())
	select {}
}

func (s *Sidecar) clock() time.Time {
	if s.now == nil {
		return time.Now()
	}
	return s.now()
}

func (s *Sidecar) Handler() http.Handler {
	api := proxyTo(s.GitHub.APIURL, func(token string) string { return "Bearer " + token })
	git := proxyTo(s.GitHub.URL, func(token string) string {
		return "Basic " + base64.StdEncoding.EncodeToString([]byte("x-access-token:"+token))
	})
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		host := r.Host
		if h, _, err := net.SplitHostPort(host); err == nil {
			host = h
		}
		switch host {
		case "api.github.localhost":
			s.withToken(w, r, api)
		case "github.localhost":
			if !gitPath.MatchString(r.URL.Path) {
				http.NotFound(w, r)
				return
			}
			s.withToken(w, r, git)
		default:
			http.NotFound(w, r)
		}
	})
}

type authed func(w http.ResponseWriter, r *http.Request, token string)

func proxyTo(target string, authorization func(token string) string) authed {
	upstream, err := url.Parse(target)
	if err != nil {
		log.Fatalf("upstream %q: %v", target, err)
	}
	return func(w http.ResponseWriter, r *http.Request, token string) {
		proxy := &httputil.ReverseProxy{Rewrite: func(p *httputil.ProxyRequest) {
			p.SetURL(upstream)
			p.Out.Host = upstream.Host
			p.Out.Header.Set("Authorization", authorization(token))
		}}
		proxy.ServeHTTP(w, r)
	}
}

func (s *Sidecar) withToken(w http.ResponseWriter, r *http.Request, next authed) {
	token, expires, err := s.token()
	if err != nil {
		http.Error(w, "Not signed in to GitHub. Sign in at "+s.BaseURL+"/github", http.StatusUnauthorized)
		return
	}
	now := s.clock()
	if expires.Sub(now) < refreshBefore {
		s.askRefresh(r.Context(), now)
	}
	if !now.Before(expires) {
		http.Error(w, "The GitHub sign-in has expired. Sign in again at "+s.BaseURL+"/github", http.StatusUnauthorized)
		return
	}
	next(w, r, token)
}

func (s *Sidecar) token() (string, time.Time, error) {
	token, err := os.ReadFile(filepath.Join(s.SecretDir, "access_token"))
	if err != nil {
		return "", time.Time{}, err
	}
	expiresAt, err := os.ReadFile(filepath.Join(s.SecretDir, "expires_at"))
	if err != nil {
		return "", time.Time{}, err
	}
	expires, err := time.Parse(time.RFC3339, strings.TrimSpace(string(expiresAt)))
	if err != nil {
		return "", time.Time{}, err
	}
	if len(token) == 0 {
		return "", time.Time{}, errors.New("empty token")
	}
	return strings.TrimSpace(string(token)), expires, nil
}

func (s *Sidecar) askRefresh(ctx context.Context, now time.Time) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if now.Sub(s.refreshAskedAt) < refreshAtMost {
		return
	}
	s.refreshAskedAt = now
	ctx, cancel := context.WithTimeout(ctx, refreshTimeout)
	defer cancel()
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, s.Signin+"/refresh/"+s.Name, nil)
	if err != nil {
		return
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		log.Printf("asking for a refresh: %v", err)
		return
	}
	resp.Body.Close()
}
