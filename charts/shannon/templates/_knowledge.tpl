{{- define "shannon.docmostExport" -}}
/var/docmost
{{- end -}}

{{- define "shannon.docmostExporter" -}}
image: {{ include "shannon.curlJqImage" .root }}
env:
  - name: DOCMOST_URL
    value: {{ .docmost.url }}
  {{- range $env, $key := .docmost.secretEnv }}
  - name: {{ $env }}
    valueFrom:
      secretKeyRef:
        name: {{ $.code }}
        key: {{ $key }}
  {{- end }}
volumeMounts:
  - name: knowledge
    mountPath: /etc/knowledge
  - name: docmost
    mountPath: {{ include "shannon.docmostExport" .root }}
resources:
  requests:
    cpu: 10m
    memory: 32Mi
  limits:
    memory: 128Mi
securityContext:
  allowPrivilegeEscalation: false
  runAsNonRoot: true
  runAsUser: 65532
  capabilities:
    drop: [ALL]
{{- end -}}

{{- define "shannon.knowledge-data" -}}
{{- $kn := .Values.knowledge -}}
{{- $bases := list -}}
{{- $github := .Values.github -}}
{{- $declared := $kn.bases | default list -}}
{{- with $kn.projects }}
{{- $repoDocs := required "knowledge.projects.repoDocs is required" .repoDocs -}}
{{- range .list }}
{{- $sources := list (dict "name" (printf "jira-%s" (lower .key)) "source" (printf "jira:%s" .key)) -}}
{{- range .repos }}
{{- $sources = append $sources (dict "name" (replace "/" "-" .) "source" (printf "github:%s" .) "filter" $repoDocs "target-path" .) -}}
{{- end }}
{{- $declared = append $declared (dict "name" .name "sources" $sources "jiraKey" .key) -}}
{{- end }}
{{- end }}
{{- range $declared }}
{{- $sources := list -}}
{{- range .sources }}
{{- $source := deepCopy . -}}
{{- if and $github (hasPrefix "github:" .source) }}
{{- $owner := .source | trimPrefix "github:" | splitList "/" | first -}}
{{- $_ := set $source "auth" (dict "token" (printf "${%s}" (include "shannon.github-token-env" $owner))) -}}
{{- end }}
{{- if hasPrefix "docmost:" .source }}
{{- $_ := set $source "source" (printf "%s/current/%s" (include "shannon.docmostExport" $) (trimPrefix "docmost:" .source)) -}}
{{- end }}
{{- $sources = append $sources $source -}}
{{- end }}
{{- $grants := include "shannon.everyone" $ -}}
{{- if not .everyone }}
{{- $domains := ternary (list (include "shannon.jiraDomain" (dict "root" $ "key" .jiraKey))) list (hasKey . "jiraKey") -}}
{{- $grants = include "shannon.groupGrants" (dict "root" $ "domains" $domains) -}}
{{- end }}
{{- $bases = append $bases (dict "name" .name "description" (.description | default "") "sources" $sources "accessGrants" ($grants | fromJsonArray)) }}
{{- end -}}
bases.json: {{ toJson (dict "interval" (required "knowledge.interval is required" $kn.interval) "bases" $bases) | quote }}
ensure-knowledge.sh: |
{{ .Files.Get "files/ensure-knowledge.sh" | indent 2 }}
{{- end -}}
