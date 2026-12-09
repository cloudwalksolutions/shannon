{{- define "shannon.curlJqImage" -}}
{{- required "images.curlJq is required: an image with curl and jq, for the jobs that call Open WebUI's API" (.Values.images | default dict).curlJq -}}
{{- end -}}

{{- define "shannon.code" -}}
{{- .Values.code | default .Release.Name -}}
{{- end -}}

{{- define "shannon.openWebuiUrl" -}}
http://{{ include "shannon.code" . }}-open-webui
{{- end -}}

{{- define "shannon.publicUrl" -}}
{{- include "open-webui.url" (dict "Values" (index .Values "open-webui")) -}}
{{- end -}}

{{- define "shannon.terminalSecret" -}}
{{ include "shannon.code" . }}-terminal
{{- end -}}

{{- define "shannon.services" -}}
{{- $services := .Values.services | default list -}}
{{- if .Values.terminal.enabled -}}
{{- $services = prepend $services (dict
      "name" "open-terminal"
      "image" .Values.terminal.image
      "port" 8000
      "env" (list (dict "name" "OPEN_TERMINAL_MULTI_USER" "value" "true"))
      "switchesUsers" true
      "scratch" (list "/home" "/tmp")
      "secret" (include "shannon.terminalSecret" .)
      "secretEnv" (dict "OPEN_TERMINAL_API_KEY" "api-key")) -}}
{{- end -}}
{{ toJson $services }}
{{- end -}}

{{- define "shannon.ownWebSearch" -}}
{{- if .Values.searxng.enabled -}}
{{ dict "ENABLE_WEB_SEARCH" true "WEB_SEARCH_ENGINE" "searxng" "SEARXNG_QUERY_URL" (printf "http://%s-searxng:8080/search?q=<query>" .Release.Name) | toJson }}
{{- else -}}
{}
{{- end -}}
{{- end -}}

{{- define "shannon.apiKeySecret" -}}
{{ include "shannon.code" . }}{{ if .Values.admin.create }}-admin{{ end }}
{{- end -}}

{{- define "shannon.openWebuiKeyKey" -}}
{{- if .Values.admin.create -}}
api-key
{{- else -}}
{{ required "openWebui.apiKeyKey is required when admin.create is off" (.Values.openWebui | default dict).apiKeyKey }}
{{- end -}}
{{- end -}}
