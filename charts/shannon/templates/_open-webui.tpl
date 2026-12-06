{{- define "shannon.curlJqImage" -}}
{{- required "images.curlJq is required: an image with curl and jq, for the jobs that call Open WebUI's API" (.Values.images | default dict).curlJq -}}
{{- end -}}

{{- define "shannon.code" -}}
{{- .Values.code | default .Release.Name -}}
{{- end -}}

{{- define "shannon.openWebuiUrl" -}}
http://{{ include "shannon.code" . }}-open-webui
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
