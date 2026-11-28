{{/*
Resolve application fullname cleanly from Release.Name or fullnameOverride.
*/}}
{{- define "bum-app.fullname" -}}
{{- include "bum-common.appFullname" . -}}
{{- end -}}

{{/*
Resolve truncated ConfigMap name (<= 63 chars).
*/}}
{{- define "bum-app.configMapName" -}}
{{- $fullname := .fullname -}}
{{- $key := .key -}}
{{- $override := default "" .override -}}
{{- if $override -}}
  {{- $override | trunc 63 | trimSuffix "-" -}}
{{- else -}}
  {{- printf "%s-%s" $fullname $key | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Resolve truncated headless Service name (<= 63 chars).
*/}}
{{- define "bum-app.headlessServiceName" -}}
{{- $fullname := .fullname -}}
{{- $serviceName := default "" .serviceName -}}
{{- if $serviceName -}}
  {{- $serviceName | trunc 63 | trimSuffix "-" -}}
{{- else -}}
  {{- printf "%s-headless" $fullname | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Resolve PVC claim name for a persistence entry (<= 63 chars for chart-managed PVCs).
*/}}
{{- define "bum-app.pvcName" -}}
{{- $fullname := .fullname -}}
{{- $key := .key -}}
{{- $vol := .vol -}}
{{- if eq $vol.type "existingClaim" -}}
  {{- required (printf "persistence.%s.claimName is required for type=existingClaim" $key) $vol.claimName -}}
{{- else if $vol.claimNameOverride -}}
  {{- $vol.claimNameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
  {{- printf "%s-%s-pvc" $fullname $key | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Compute combined supplementalGroups including AMD ROCm groups when enabled.
*/}}
{{- define "bum-app.supplementalGroups" -}}
{{- $groups := list -}}
{{- range (default (list) .Values.security.supplementalGroups) -}}
  {{- $groups = append $groups (int .) -}}
{{- end -}}
{{- if .Values.gpu.amdRocm.enabled -}}
  {{- range (default (list) .Values.gpu.amdRocm.supplementalGroups) -}}
    {{- $groups = append $groups (int .) -}}
  {{- end -}}
{{- end -}}
{{- $groups | uniq | toYaml -}}
{{- end -}}

{{/*
Merge baseline hardening securityContext and resources defaults into initContainers / extraContainers.
*/}}
{{- define "bum-app.hardenedContainers" -}}
{{- $out := list -}}
{{- $defaultRes := fromYaml (include "bum-common.resources" (dict)) -}}
{{- range . -}}
  {{- $c := deepCopy . -}}
  {{- $userSec := default (dict) $c.securityContext -}}
  {{- $secBase := dict -}}
  {{- if not (default false $userSec.privileged) -}}
    {{- $secBase = fromYaml (include "bum-common.containerSecurityContext" (dict)) -}}
  {{- end -}}
  {{- $_ := set $c "securityContext" (mergeOverwrite $secBase (deepCopy $userSec)) -}}
  {{- $userRes := default (dict) $c.resources -}}
  {{- $_ := set $c "resources" (mergeOverwrite (deepCopy $defaultRes) (deepCopy $userRes)) -}}
  {{- $out = append $out $c -}}
{{- end -}}
{{ toYaml $out }}
{{- end -}}
