{{/*
Render a Kubernetes Probe (httpGet, tcpSocket, or exec).
Expects a dict: (dict "probe" $probeDict "defaultPort" $port)
*/}}
{{- define "bum-common.probe" -}}
{{- $p := .probe -}}
{{- $port := default 8080 (default .defaultPort $p.port) -}}
{{- $type := default "httpGet" $p.type -}}
{{- $out := dict -}}
{{- if eq $type "httpGet" -}}
  {{- $_ := set $out "httpGet" (dict "path" (default "/health" $p.path) "port" $port "scheme" (default "HTTP" $p.scheme)) -}}
{{- else if eq $type "tcpSocket" -}}
  {{- $_ := set $out "tcpSocket" (dict "port" $port) -}}
{{- else if eq $type "exec" -}}
  {{- $_ := set $out "exec" (dict "command" $p.command) -}}
{{- end -}}
{{- if and (hasKey $p "initialDelaySeconds") (not (kindIs "invalid" $p.initialDelaySeconds)) -}}
  {{- $_ := set $out "initialDelaySeconds" (int $p.initialDelaySeconds) -}}
{{- end -}}
{{- if and (hasKey $p "periodSeconds") (not (kindIs "invalid" $p.periodSeconds)) -}}
  {{- $_ := set $out "periodSeconds" (int $p.periodSeconds) -}}
{{- end -}}
{{- if and (hasKey $p "timeoutSeconds") (not (kindIs "invalid" $p.timeoutSeconds)) -}}
  {{- $_ := set $out "timeoutSeconds" (int $p.timeoutSeconds) -}}
{{- end -}}
{{- if and (hasKey $p "failureThreshold") (not (kindIs "invalid" $p.failureThreshold)) -}}
  {{- $_ := set $out "failureThreshold" (int $p.failureThreshold) -}}
{{- end -}}
{{- if and (hasKey $p "successThreshold") (not (kindIs "invalid" $p.successThreshold)) -}}
  {{- $_ := set $out "successThreshold" (int $p.successThreshold) -}}
{{- end -}}
{{ toYaml $out }}
{{- end -}}
