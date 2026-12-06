{{- define "shannon.github-token-env" -}}
GITHUB_TOKEN_{{ . | upper | replace "-" "_" }}
{{- end -}}

{{- define "shannon.githubOrgs" -}}
{{- toJson (keys (required "githubOrgDomains is required: each GitHub org and its email domain" .Values.githubOrgDomains) | sortAlpha) -}}
{{- end -}}

{{- define "shannon.github-proxy-nginx" -}}
load_module modules/ngx_http_js_module.so;
worker_processes 1;
pid /tmp/nginx.pid;
events {}
http {
  client_body_temp_path /tmp/client_temp;
  proxy_temp_path /tmp/proxy_temp;
  fastcgi_temp_path /tmp/fastcgi_temp;
  uwsgi_temp_path /tmp/uwsgi_temp;
  scgi_temp_path /tmp/scgi_temp;
  js_path /etc/nginx/njs/;
  js_import token.js;
  js_set $github_token token.read;
  server {
    listen 8080;
    location = /healthz { return 200; }
{{- range $org := .orgs }}
    location /{{ $org }}/mcp {
      set $github_org {{ include "shannon.github-token-env" $org }};
      proxy_pass http://{{ $.code }}-github-mcp:{{ $.port }}/mcp;
      proxy_set_header Authorization "Bearer $github_token";
      proxy_http_version 1.1;
      proxy_set_header Connection "";
      proxy_buffering off;
      proxy_read_timeout 1h;
    }
{{- end }}
  }
}
{{- end -}}
