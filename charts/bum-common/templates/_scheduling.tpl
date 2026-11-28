{{/*
Render nodeSelector, tolerations, and affinity based on nodeRole presets plus custom overrides.
Expects a dict: (dict "nodeRole" "control-plane|edge|all|" "nodeSelector" ... "tolerations" ... "affinity" ...)
Emits empty output when no scheduling constraints are set.
*/}}
{{- define "bum-common.scheduling" -}}
{{- $role := default "" .nodeRole -}}
{{- $ns := dict -}}
{{- $tols := list -}}
{{- if eq $role "control-plane" -}}
  {{- $_ := set $ns "node-role.kubernetes.io/control-plane" "true" -}}
  {{- $tols = append $tols (dict "key" "node-role.kubernetes.io/control-plane" "operator" "Exists" "effect" "NoSchedule") -}}
{{- else if eq $role "edge" -}}
  {{- $_ := set $ns "node-role.kubernetes.io/edge" "true" -}}
  {{- $tols = append $tols (dict "key" "node-role.kubernetes.io/edge" "operator" "Exists" "effect" "NoSchedule") -}}
{{- else if eq $role "all" -}}
  {{- $tols = append $tols (dict "key" "node-role.kubernetes.io/edge" "operator" "Exists" "effect" "NoSchedule") -}}
  {{- $tols = append $tols (dict "key" "node-role.kubernetes.io/control-plane" "operator" "Exists" "effect" "NoSchedule") -}}
{{- end -}}
{{- if .nodeSelector -}}
  {{- $ns = mergeOverwrite $ns (deepCopy .nodeSelector) -}}
{{- end -}}
{{- if .tolerations -}}
  {{- range .tolerations -}}
    {{- $tols = append $tols . -}}
  {{- end -}}
{{- end -}}
{{- $out := dict -}}
{{- if $ns -}}
  {{- $_ := set $out "nodeSelector" $ns -}}
{{- end -}}
{{- if $tols -}}
  {{- $_ := set $out "tolerations" $tols -}}
{{- end -}}
{{- if .affinity -}}
  {{- $_ := set $out "affinity" .affinity -}}
{{- end -}}
{{- if $out -}}
{{ toYaml $out }}
{{- end -}}
{{- end -}}
