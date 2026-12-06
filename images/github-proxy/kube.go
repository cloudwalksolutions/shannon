package main

import (
	"bytes"
	"context"
	"crypto/tls"
	"crypto/x509"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"os"
	"strings"
	"time"
)

const serviceAccountDir = "/var/run/secrets/kubernetes.io/serviceaccount"

type Kube struct {
	URL       string
	Namespace string
	Token     string
	Client    *http.Client
}

var errSecretExists = errors.New("the secret exists")

func kubeFromServiceAccount() (*Kube, error) {
	token, err := os.ReadFile(serviceAccountDir + "/token")
	if err != nil {
		return nil, err
	}
	namespace, err := os.ReadFile(serviceAccountDir + "/namespace")
	if err != nil {
		return nil, err
	}
	ca, err := os.ReadFile(serviceAccountDir + "/ca.crt")
	if err != nil {
		return nil, err
	}
	pool := x509.NewCertPool()
	if !pool.AppendCertsFromPEM(ca) {
		return nil, errors.New("the service account's ca.crt holds no certificate")
	}
	return &Kube{
		URL:       "https://kubernetes.default.svc",
		Namespace: strings.TrimSpace(string(namespace)),
		Token:     strings.TrimSpace(string(token)),
		Client: &http.Client{
			Timeout:   10 * time.Second,
			Transport: &http.Transport{TLSClientConfig: &tls.Config{RootCAs: pool, MinVersion: tls.VersionTLS12}},
		},
	}, nil
}

func (k *Kube) client() *http.Client {
	if k.Client != nil {
		return k.Client
	}
	return &http.Client{Timeout: 10 * time.Second}
}

func (k *Kube) do(ctx context.Context, method, path, contentType string, body any) (*http.Response, error) {
	var payload bytes.Buffer
	if body != nil {
		if err := json.NewEncoder(&payload).Encode(body); err != nil {
			return nil, err
		}
	}
	req, err := http.NewRequestWithContext(ctx, method, k.URL+path, &payload)
	if err != nil {
		return nil, err
	}
	req.Header.Set("Authorization", "Bearer "+k.Token)
	req.Header.Set("Accept", "application/json")
	if body != nil {
		req.Header.Set("Content-Type", contentType)
	}
	return k.client().Do(req)
}

func (k *Kube) secrets(name string) string {
	path := "/api/v1/namespaces/" + k.Namespace + "/secrets"
	if name != "" {
		path += "/" + name
	}
	return path
}

func (k *Kube) createSecret(ctx context.Context, name string, data map[string]string) error {
	resp, err := k.do(ctx, http.MethodPost, k.secrets(""), "application/json", map[string]any{
		"apiVersion": "v1",
		"kind":       "Secret",
		"metadata":   map[string]string{"name": name},
		"stringData": data,
	})
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	switch resp.StatusCode {
	case http.StatusCreated, http.StatusOK:
		return nil
	case http.StatusConflict:
		return errSecretExists
	default:
		return fmt.Errorf("creating secret %s: %s", name, resp.Status)
	}
}

func (k *Kube) patchSecret(ctx context.Context, name string, data map[string]string) error {
	resp, err := k.do(ctx, http.MethodPatch, k.secrets(name), "application/merge-patch+json", map[string]any{"stringData": data})
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("patching secret %s: %s", name, resp.Status)
	}
	return nil
}

func (k *Kube) writeSecret(ctx context.Context, name string, data map[string]string) error {
	err := k.createSecret(ctx, name, data)
	if errors.Is(err, errSecretExists) {
		return k.patchSecret(ctx, name, data)
	}
	return err
}

func (k *Kube) readSecret(ctx context.Context, name string) (map[string]string, error) {
	resp, err := k.do(ctx, http.MethodGet, k.secrets(name), "", nil)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode == http.StatusNotFound {
		return nil, os.ErrNotExist
	}
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("reading secret %s: %s", name, resp.Status)
	}
	var secret struct {
		Data map[string]string `json:"data"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&secret); err != nil {
		return nil, err
	}
	data := map[string]string{}
	for key, encoded := range secret.Data {
		value, err := base64.StdEncoding.DecodeString(encoded)
		if err != nil {
			return nil, fmt.Errorf("secret %s key %s: %w", name, key, err)
		}
		data[key] = string(value)
	}
	return data, nil
}
