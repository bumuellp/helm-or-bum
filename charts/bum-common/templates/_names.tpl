{{/*
Create a clean application name based on Release.Name or fullnameOverride.
*/}}
{{- define "bum-common.appFullname" -}}
{{- default .Release.Name .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Resolve the target namespace (explicit namespaceOverride or .Release.Namespace).
*/}}
{{- define "bum-common.namespace" -}}
{{- default .Release.Namespace .Values.namespaceOverride -}}
{{- end -}}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "bum-common.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}
