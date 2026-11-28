{{/*
Render baseline container resources ensuring cpu, memory, and ephemeral-storage exist in both requests and limits.
Expects optional user resources dict (with requests/limits).
*/}}
{{- define "bum-common.resources" -}}
{{- $defaults := dict
  "requests" (dict "cpu" "50m" "memory" "64Mi" "ephemeral-storage" "64Mi")
  "limits" (dict "cpu" "500m" "memory" "256Mi" "ephemeral-storage" "256Mi")
-}}
{{- $merged := deepCopy $defaults -}}
{{- if . -}}
  {{- $merged = mergeOverwrite $merged (deepCopy .) -}}
{{- end -}}
{{ toYaml $merged }}
{{- end -}}
