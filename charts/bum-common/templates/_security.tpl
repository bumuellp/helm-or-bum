{{/*
Render baseline hardened pod-level SecurityContext.
When privileged is true, omits runAsNonRoot/runAsUser/runAsGroup/fsGroup/seccompProfile
to avoid contradictory pod specs. Null values safely fall back to hardened defaults.
*/}}
{{- define "bum-common.podSecurityContext" -}}
{{- $priv := false -}}
{{- if and (hasKey . "privileged") (not (kindIs "invalid" .privileged)) -}}
  {{- $priv = .privileged -}}
{{- end -}}
{{- $out := dict -}}
{{- if $priv -}}
  {{- if .supplementalGroups -}}
    {{- $_ := set $out "supplementalGroups" .supplementalGroups -}}
  {{- end -}}
{{- else -}}
  {{- $nonRoot := true -}}
  {{- if and (hasKey . "runAsNonRoot") (not (kindIs "invalid" .runAsNonRoot)) -}}
    {{- $nonRoot = .runAsNonRoot -}}
  {{- end -}}
  {{- $seccomp := "RuntimeDefault" -}}
  {{- if and (hasKey . "seccompProfileType") (not (kindIs "invalid" .seccompProfileType)) (ne (toString .seccompProfileType) "") -}}
    {{- $seccomp = toString .seccompProfileType -}}
  {{- end -}}
  {{- $_ := set $out "runAsNonRoot" $nonRoot -}}
  {{- if and (hasKey . "runAsUser") (not (kindIs "invalid" .runAsUser)) -}}
    {{- $_ := set $out "runAsUser" (int .runAsUser) -}}
  {{- else if $nonRoot -}}
    {{- $_ := set $out "runAsUser" 1000 -}}
  {{- end -}}
  {{- if and (hasKey . "runAsGroup") (not (kindIs "invalid" .runAsGroup)) -}}
    {{- $_ := set $out "runAsGroup" (int .runAsGroup) -}}
  {{- else if $nonRoot -}}
    {{- $_ := set $out "runAsGroup" 1000 -}}
  {{- end -}}
  {{- if not (default false .omitFsGroup) -}}
    {{- if and (hasKey . "fsGroup") (not (kindIs "invalid" .fsGroup)) -}}
      {{- $_ := set $out "fsGroup" (int .fsGroup) -}}
    {{- else if $nonRoot -}}
      {{- $_ := set $out "fsGroup" 1000 -}}
    {{- end -}}
  {{- end -}}
  {{- if .supplementalGroups -}}
    {{- $_ := set $out "supplementalGroups" .supplementalGroups -}}
  {{- end -}}
  {{- if ne $seccomp "none" -}}
    {{- $_ := set $out "seccompProfile" (dict "type" $seccomp) -}}
  {{- end -}}
{{- end -}}
{{- if $out -}}
{{ toYaml $out }}
{{- end -}}
{{- end -}}

{{/*
Render baseline hardened container-level SecurityContext.
When privileged is true, emits privileged: true without contradictory drop: ALL.
Null values safely fall back to hardened defaults.
*/}}
{{- define "bum-common.containerSecurityContext" -}}
{{- $priv := false -}}
{{- if and (hasKey . "privileged") (not (kindIs "invalid" .privileged)) -}}
  {{- $priv = .privileged -}}
{{- end -}}
{{- $out := dict -}}
{{- if $priv -}}
  {{- $_ := set $out "privileged" true -}}
  {{- if and (hasKey . "readOnlyRootFilesystem") (not (kindIs "invalid" .readOnlyRootFilesystem)) .readOnlyRootFilesystem -}}
    {{- $_ := set $out "readOnlyRootFilesystem" true -}}
  {{- end -}}
  {{- $capAdd := default (list) .capabilitiesAdd -}}
  {{- if $capAdd -}}
    {{- $_ := set $out "capabilities" (dict "add" $capAdd) -}}
  {{- end -}}
{{- else -}}
  {{- $ape := false -}}
  {{- if and (hasKey . "allowPrivilegeEscalation") (not (kindIs "invalid" .allowPrivilegeEscalation)) -}}
    {{- $ape = .allowPrivilegeEscalation -}}
  {{- end -}}
  {{- $_ := set $out "allowPrivilegeEscalation" $ape -}}
  {{- $ro := true -}}
  {{- if and (hasKey . "readOnlyRootFilesystem") (not (kindIs "invalid" .readOnlyRootFilesystem)) -}}
    {{- $ro = .readOnlyRootFilesystem -}}
  {{- end -}}
  {{- $_ := set $out "readOnlyRootFilesystem" $ro -}}
  {{- $capDrop := list "ALL" -}}
  {{- if and (hasKey . "capabilitiesDrop") (not (kindIs "invalid" .capabilitiesDrop)) -}}
    {{- $capDrop = .capabilitiesDrop -}}
  {{- end -}}
  {{- $capAdd := default (list) .capabilitiesAdd -}}
  {{- if or $capDrop $capAdd -}}
    {{- $caps := dict -}}
    {{- if $capDrop -}}
      {{- $_ := set $caps "drop" $capDrop -}}
    {{- end -}}
    {{- if $capAdd -}}
      {{- $_ := set $caps "add" $capAdd -}}
    {{- end -}}
    {{- $_ := set $out "capabilities" $caps -}}
  {{- end -}}
{{- end -}}
{{- if $out -}}
{{ toYaml $out }}
{{- end -}}
{{- end -}}

{{/*
Compute minimal kube-score/ignore annotations for benign topology/non-root UID policies.
Root containers (runAsNonRoot: false or UID/GID 0) and insecure overrides (privileged,
writable rootfs, mutable tags, missing probes) are NEVER auto-silenced.
*/}}
{{- define "bum-common.kubeScoreAnnotations" -}}
{{- $ignores := list -}}
{{- $kind := default "Deployment" .kind -}}
{{- $replicas := 1 -}}
{{- if and (hasKey . "replicas") (not (kindIs "invalid" .replicas)) -}}
  {{- $replicas = int .replicas -}}
{{- end -}}
{{- $priv := false -}}
{{- if and (hasKey . "privileged") (not (kindIs "invalid" .privileged)) -}}
  {{- $priv = .privileged -}}
{{- end -}}
{{- $nonRoot := not $priv -}}
{{- if and (hasKey . "runAsNonRoot") (not (kindIs "invalid" .runAsNonRoot)) -}}
  {{- $nonRoot = and (not $priv) .runAsNonRoot -}}
{{- end -}}
{{- $uid := 1000 -}}
{{- if and (hasKey . "runAsUser") (not (kindIs "invalid" .runAsUser)) -}}
  {{- $uid = int .runAsUser -}}
{{- end -}}
{{- $gid := 1000 -}}
{{- if and (hasKey . "runAsGroup") (not (kindIs "invalid" .runAsGroup)) -}}
  {{- $gid = int .runAsGroup -}}
{{- end -}}
{{- if and (eq $kind "Deployment") (eq $replicas 1) -}}
  {{- $ignores = append $ignores "deployment-replicas" -}}
{{- end -}}
{{- if and $nonRoot (not $priv) (gt $uid 0) (gt $gid 0) (or (lt $uid 10000) (lt $gid 10000)) -}}
  {{- $ignores = append $ignores "container-security-context-user-group-id" -}}
{{- end -}}
{{- range (default (list) .extraIgnores) -}}
  {{- $ignores = append $ignores . -}}
{{- end -}}
{{- $ignores = $ignores | uniq -}}
{{- if $ignores -}}
kube-score/ignore: {{ $ignores | join "," | quote }}
{{- end -}}
{{- end -}}
