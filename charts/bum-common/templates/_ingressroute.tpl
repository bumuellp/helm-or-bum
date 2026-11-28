{{/*
Render a Traefik IngressRoute resource.
Expects a dict:
  context, name, namespace, serviceName, servicePort, ir (.Values.ingressRoute)
*/}}
{{- define "bum-common.ingressRoute" -}}
{{- $ctx := .context -}}
{{- $name := .name -}}
{{- $ns := .namespace -}}
{{- $svcName := default $name .serviceName -}}
{{- $port := int (default 8080 .servicePort) -}}
{{- $ir := .ir -}}
{{- $match := default "" $ir.match -}}
{{- if not $match -}}
  {{- if $ir.hosts -}}
    {{- $parts := list -}}
    {{- range $ir.hosts -}}
      {{- $parts = append $parts (printf "Host(`%s`)" .) -}}
    {{- end -}}
    {{- $match = $parts | join " || " -}}
  {{- else -}}
    {{- $match = printf "Host(`%s`)" (required "ingressRoute.host, ingressRoute.hosts, or ingressRoute.match is required when ingressRoute.enabled is true" $ir.host) -}}
  {{- end -}}
{{- end -}}
{{- $mwNs := default "kube-system" $ir.middlewareNamespace -}}
{{- $profile := default "protected" $ir.profile -}}
{{- $mwNames := list -}}
{{- if eq $profile "protected" -}}
  {{- $mwNames = list "default-security-headers" "crowdsec-waf" "authelia-forwardauth" -}}
{{- else if eq $profile "public-waf" -}}
  {{- $mwNames = list "default-security-headers" "crowdsec-waf" -}}
{{- else if eq $profile "public" -}}
  {{- $mwNames = list "default-security-headers" -}}
{{- else -}}
  {{- $mwNames = default (list) $ir.middlewares -}}
{{- end -}}
{{- $tls := default (dict "enabled" true) $ir.tls -}}

---
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: {{ $name }}
  namespace: {{ $ns }}
  labels:
{{ include "bum-common.labels" (dict "context" $ctx "name" $name) | indent 4 }}
spec:
  entryPoints:
{{ toYaml (default (list "websecure") $ir.entryPoints) | indent 4 }}
  routes:
    - match: {{ $match | quote }}
      kind: Rule
      services:
        - name: {{ $svcName }}
          port: {{ $port }}
      {{- if or $mwNames $ir.extraMiddlewares }}
      middlewares:
        {{- range $mwNames }}
        - name: {{ . }}
          namespace: {{ $mwNs }}
        {{- end }}
        {{- with $ir.extraMiddlewares }}
{{ toYaml . | indent 8 }}
        {{- end }}
      {{- end }}
  {{- if ne $tls.enabled false }}
  {{- if $tls.secretName }}
  tls:
    secretName: {{ $tls.secretName }}
  {{- else }}
  tls: {}
  {{- end }}
  {{- end }}
{{- end -}}
