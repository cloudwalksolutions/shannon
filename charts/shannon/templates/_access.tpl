{{/* Who may read what in Open WebUI. A group is named by its email domain, and the hooks swap @@group:<domain>@@ for its id */}}

{{- define "shannon.everyone" -}}
{{- toJson (list (dict "principal_type" "user" "principal_id" "*" "permission" "read")) -}}
{{- end -}}

{{/* Takes (dict "root" $ "domains" <tenant email domains>); the host's group, the first, always reads */}}
{{- define "shannon.groupGrants" -}}
{{- $host := include "shannon.groups" .root | fromJsonArray | first -}}
{{- $grants := list -}}
{{- range prepend (without (.domains | default list) $host "") $host | uniq }}
{{- $grants = append $grants (dict "principal_type" "group" "principal_id" (printf "@@group:%s@@" .) "permission" "read") -}}
{{- end }}
{{- toJson $grants -}}
{{- end -}}

{{/* The email domain of the tenant whose app has this Jira key, or nothing */}}
{{- define "shannon.jiraDomain" -}}
{{- get (.root.Values.jiraDomains | default dict) (.key | default "") -}}
{{- end -}}

{{/* The email domain of the tenant whose GitHub org this is, or nothing */}}
{{- define "shannon.orgDomain" -}}
{{- get (.root.Values.githubOrgDomains | default dict) (.org | default "") -}}
{{- end -}}

{{/* Every group a grant can name: the host's first, then each tenant's */}}
{{- define "shannon.groups" -}}
{{- toJson (required "groups is required: the host's email domain, then each tenant's" .Values.groups) -}}
{{- end -}}
