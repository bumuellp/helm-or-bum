{{/*
Render a hardened non-root K8up PreBackupPod for SQLite database checkpoints.
Uses a pinned image with sqlite3 pre-installed (no runtime apk add / root access).
Expects a dict:
  context, name, appName, namespace, claimName, dbPath, image,
  nodeRole, nodeSelector, tolerations, affinity, runAsUser, runAsGroup, fsGroup
*/}}
{{- define "bum-common.sqlitePreBackupPod" -}}
{{- $ctx := .context -}}
{{- $name := .name | trunc 63 | trimSuffix "-" -}}
{{- $appName := default $name .appName -}}
{{- $ns := .namespace -}}
{{- $claimName := .claimName -}}
{{- $dbPath := required "sqliteBackup.dbPath is required when sqliteBackup.enabled is true" .dbPath -}}
{{- $safeDbPath := printf "'%s'" (replace "'" "'\\''" $dbPath) -}}
{{- $image := default "keinos/sqlite3:3.47.2" .image -}}
{{- $uid := 1000 -}}
{{- if and (hasKey . "runAsUser") (not (kindIs "invalid" .runAsUser)) -}}
  {{- $uid = int .runAsUser -}}
{{- end -}}
{{- $gid := 1000 -}}
{{- if and (hasKey . "runAsGroup") (not (kindIs "invalid" .runAsGroup)) -}}
  {{- $gid = int .runAsGroup -}}
{{- end -}}
{{- $fsGroup := 1000 -}}
{{- if and (hasKey . "fsGroup") (not (kindIs "invalid" .fsGroup)) -}}
  {{- $fsGroup = int .fsGroup -}}
{{- end -}}
{{- if or (eq $uid 0) (eq $gid 0) -}}
  {{- fail (printf "PreBackupPod %q enforces runAsNonRoot: true and cannot run with UID/GID 0 (set sqliteBackup.runAsUser/runAsGroup to a non-root ID)" $name) -}}
{{- end -}}
{{- $sched := include "bum-common.scheduling" (dict "nodeRole" .nodeRole "nodeSelector" .nodeSelector "tolerations" .tolerations "affinity" .affinity) -}}

---
apiVersion: k8up.io/v1
kind: PreBackupPod
metadata:
  name: {{ $name }}
  namespace: {{ $ns }}
  labels:
{{ include "bum-common.labels" (dict "context" $ctx "name" $appName "component" "backup-hook") | indent 4 }}
spec:
  backupCommand: {{ printf "sqlite3 %s .dump" $safeDbPath | quote }}
  fileExtension: ".sql"
  pod:
    spec:
      restartPolicy: Always
      automountServiceAccountToken: false
      {{- with $sched }}
{{ . | indent 6 }}
      {{- end }}
      securityContext:
{{ include "bum-common.podSecurityContext" (dict "runAsNonRoot" true "runAsUser" $uid "runAsGroup" $gid "fsGroup" $fsGroup) | indent 8 }}
      containers:
        - name: sqlite-checkpoint
          image: {{ $image | quote }}
          imagePullPolicy: IfNotPresent
          command: ["sleep", "infinity"]
          securityContext:
{{ include "bum-common.containerSecurityContext" (dict "readOnlyRootFilesystem" true) | indent 12 }}
          resources:
{{ include "bum-common.resources" (dict "requests" (dict "cpu" "10m" "memory" "16Mi" "ephemeral-storage" "32Mi") "limits" (dict "cpu" "100m" "memory" "64Mi" "ephemeral-storage" "64Mi")) | indent 12 }}
          volumeMounts:
            - name: data
              mountPath: /data
            - name: tmp
              mountPath: /tmp
      volumes:
        - name: data
          persistentVolumeClaim:
            claimName: {{ $claimName }}
        - name: tmp
          emptyDir:
            sizeLimit: 32Mi
{{- end -}}
