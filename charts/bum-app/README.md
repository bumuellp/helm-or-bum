# bum-app

Universal hardened Kubernetes workload chart supporting `Deployment`, `StatefulSet`, and `DaemonSet` workloads alongside `Service`, `PersistentVolumeClaim`, `ConfigMap`, Traefik `IngressRoute`, and K8up SQLite `PreBackupPod` resources.

## Key Features

- **Baseline Hardening by Default**: `automountServiceAccountToken: false`, `enableServiceLinks: false`, `runAsNonRoot: true`, `RuntimeDefault` seccomp, `readOnlyRootFilesystem: true` with automatic `/tmp` `emptyDir`, `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]`, and mandatory `ephemeral-storage` requests/limits.
- **Scoped `kube-score/ignore` Calculation**: Computes benign topology/non-root UID ignores (`deployment-replicas`, `container-security-context-user-group-id`) automatically without silencing privileged/writable/untagged deviations unless explicitly configured via `kubeScore.extraIgnores`.
- **Node-Role Scheduling Presets**: `nodeRole: "" | custom | control-plane | edge | all`.
- **AMD ROCm GPU Support**: Toggle `gpu.amdRocm.enabled: true` for `hostIPC`, `/dev/kfd` (`CharDevice`), `/dev/dri` (`Directory`), `supplementalGroups`, and `HSA_OVERRIDE_GFX_VERSION`.
- **Traefik IngressRoute Profiles**: `protected`, `public-waf`, `public`, or `custom`.
- **K8up Backups**: Set `backup: true` on any PVC and optionally `sqliteBackup.enabled: true` for non-root, read-only SQLite checkpoint dumps.

## AMD GPU in Non-Privileged Pods

containerd opens a device node only for privileged pods or when a device plugin hands it over. A plain `hostPath` mount of `/dev/kfd` in a non-privileged pod fails with `Operation not permitted`, and namespaces with `podSecurityEnforce: baseline` reject `hostIPC` and `hostPath` anyway. Run a device plugin (e.g. [`generic-device-plugin`](https://github.com/squat/generic-device-plugin)) and request its resource instead:

```yaml
gpu:
  amdRocm:
    enabled: true
    hostIPC: false
    mountKfd: false
    mountDri: false
    supplementalGroups: [44, 993] # GIDs of video and render on the node
resources:
  limits:
    devic.es/amdgpu: 1
```

The device plugin itself can run as a `bum-app` release too, see [`examples/device-plugin-values.yaml`](examples/device-plugin-values.yaml).

## Secrets

When referencing `imagePullSecrets`, `envFromSecrets` or `persistence.<name>.type: secret`, ensure the named `Secret` resources already exist in the target namespace before deploying.

## Example (Kustomize `helmCharts:`)

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
helmCharts:
  - name: bum-app
    repo: oci://ghcr.io/bumuellp/charts
    version: 0.2.0
    releaseName: my-service
    namespace: apps
    valuesFile: values.yaml
```
