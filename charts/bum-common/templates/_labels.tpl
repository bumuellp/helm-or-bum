{{/*
Render standard labels for a resource.
Expects a dict: (dict "context" . "name" $name "component" $component "extraLabels" $extra)
*/}}
{{- define "bum-common.labels" -}}
{{- $ctx := .context -}}
{{- $name := toString .name -}}
app: {{ $name | quote }}
app.kubernetes.io/name: {{ $name | quote }}
app.kubernetes.io/instance: {{ toString $ctx.Release.Name | quote }}
app.kubernetes.io/managed-by: {{ toString $ctx.Release.Service | quote }}
helm.sh/chart: {{ include "bum-common.chart" $ctx | quote }}
{{- if .component }}
app.kubernetes.io/component: {{ toString .component | quote }}
{{- end }}
{{- with .extraLabels }}
{{ toYaml . }}
{{- end }}
{{- end -}}

{{/*
Render pod selector labels.
Expects either a string name or a dict with "name".
*/}}
{{- define "bum-common.selectorLabels" -}}
{{- $name := "" -}}
{{- if kindIs "string" . -}}
  {{- $name = . -}}
{{- else -}}
  {{- $name = toString .name -}}
{{- end -}}
app: {{ $name | quote }}
{{- end -}}
