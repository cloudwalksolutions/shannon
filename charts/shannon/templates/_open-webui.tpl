{{- define "shannon.curlJqImage" -}}
{{- required "images.curlJq is required: an image with curl and jq, for the jobs that call Open WebUI's API" (.Values.images | default dict).curlJq -}}
{{- end -}}

{{- define "shannon.openWebuiUrl" -}}
http://{{ required "code is required" .Values.code }}-open-webui
{{- end -}}

{{- define "shannon.openWebuiKeyKey" -}}
{{ required "openWebui.apiKeyKey is required" (.Values.resources.openWebui | default dict).apiKeyKey }}
{{- end -}}
