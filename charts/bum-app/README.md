# bum-app

Universal hardened Kubernetes workload chart supporting `Deployment`, `StatefulSet`, and `DaemonSet` workloads alongside `Service`, `PersistentVolumeClaim`, `ConfigMap`, Traefik `IngressRoute`, and K8up SQLite `PreBackupPod` resources.

## Key Features

- **Baseline Hardening by Default**: `automountServiceAccountToken: false`, `runAsNonRoot: true`, `RuntimeDefault` seccomp, `readOnlyRootFilesystem: true` with automatic `/tmp` `emptyDir`, `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]`, and mandatory `ephemeral-storage` requests/limits.
- **Scoped `kube-score/ignore` Calculation**: Computes benign topology/non-root UID ignores (`deployment-replicas`, `container-security-context-user-group-id`) automatically without silencing privileged/writable/untagged deviations unless explicitly configured via `kubeScore.extraIgnores`.
- **Node-Role Scheduling Presets**: `nodeRole: "" | custom | control-plane | edge | all`.
- **AMD ROCm GPU Support**: Toggle `gpu.amdRocm.enabled: true` for `hostIPC`, `/dev/kfd` (`CharDevice`), `/dev/dri` (`Directory`), `supplementalGroups`, and `HSA_OVERRIDE_GFX_VERSION`.
- **Traefik IngressRoute Profiles**: `protected`, `public-waf`, `public`, or `custom`.
- **K8up Backups**: Set `backup: true` on any PVC and optionally `sqliteBackup.enabled: true` for non-root, read-only SQLite checkpoint dumps.

## Secrets

When referencing `envFromSecrets` or `persistence.<name>.type: secret`, ensure the named `Secret` resources already exist in the target namespace before deploying.

## Example (Kustomize `helmCharts:`)

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
helmCharts:
  - name: bum-app
    repo: oci://ghcr.io/bumuellp/charts
    version: 0.1.0
    releaseName: my-service
    namespace: apps
    valuesFile: values.yaml
```
