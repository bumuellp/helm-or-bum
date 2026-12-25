# helm-or-bum

[![CI](https://github.com/bumuellp/helm-or-bum/actions/workflows/ci.yml/badge.svg)](https://github.com/bumuellp/helm-or-bum/actions/workflows/ci.yml)
[![Helm CI](https://github.com/bumuellp/helm-or-bum/actions/workflows/helm-ci.yml/badge.svg)](https://github.com/bumuellp/helm-or-bum/actions/workflows/helm-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Hardened, reusable Kubernetes Helm chart collection published as OCI artifacts to `oci://ghcr.io/bumuellp/charts`.

Designed to pair cleanly with Kustomize (`helmCharts:` + `--enable-helm`), ArgoCD, Flux, or K3s `HelmChart` CRDs while preserving shift-left `kubeconform`, `kube-score`, and `trivy` compliance.

---

## Chart Catalog

| Chart                                                 | Type        | Version | Purpose                                                                                                                                                                                          |
| ----------------------------------------------------- | ----------- | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| [`bum-common`](charts/bum-common)                     | Library     | `0.1.0` | Shared naming, labels, node-role scheduling, hardened security contexts, resource defaults, probes, Traefik `IngressRoute`, SQLite `PreBackupPod`, and scoped `kube-score/ignore` helpers.       |
| [`bum-app`](charts/bum-app)                           | Application | `0.2.0` | Universal hardened workload (`Deployment`/`StatefulSet`/`DaemonSet`), `Service`, `PVC`, `ConfigMap`, Traefik `IngressRoute` profiles, AMD ROCm GPU mounts, and K8up SQLite `PreBackupPod` hooks. |
| [`zero-trust-namespace`](charts/zero-trust-namespace) | Application | `0.2.0` | Multi-tier `Namespace` Pod Security Admission (`enforce`/`audit`/`warn`), zero-trust `NetworkPolicy` baselines, and K8up backup `Schedule` CRDs.                                                 |
| [`backup-bridge`](charts/backup-bridge)               | Application | `0.2.0` | Hardened Rclone Restic HTTP bridge + `NetworkPolicy` + optional pinned K8up operator `HelmChart` CRD.                                                                                            |
| [`edge-gateway`](charts/edge-gateway)                 | Application | `0.2.0` | Domain-parameterized Traefik `TLSStore`/Middlewares, Cert-Manager `ClusterIssuer` + wildcard `Certificate`, Authelia SSO, CrowdSec LAPI + Firewall Bouncer, and Endlessh.                        |
| [`observability-lite`](charts/observability-lite)     | Application | `0.2.0` | Lean, hardened Prometheus, Grafana, Loki, Vector, Node Exporter, and optional AMDGPU Exporter stack.                                                                                             |

---

## Built-In Hardening Defaults

Every application chart enforces baseline pod and container hardening automatically:

- `automountServiceAccountToken: false` (unless explicit RBAC access is required, e.g. Vector), `enableServiceLinks: false`
- `runAsNonRoot: true` (default UID/GID `1000`), `seccompProfile.type: RuntimeDefault`
- `readOnlyRootFilesystem: true` with bounded `/tmp` `emptyDir`
- `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]`
- Mandatory `cpu`, `memory`, and `ephemeral-storage` requests & limits
- Scoped `kube-score/ignore` computation strictly for benign topology/non-root UID checks (privileged or writable deviations require explicit opt-in)

---

## Consuming Charts from OCI (`ghcr.io`)

### Option A: Kustomize `helmCharts:` Inflator (Preserves Shift-Left CI)

```yaml
# k8s/apps/my-service/kustomization.yaml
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

Render locally or in CI with:

```bash
kustomize build --enable-helm k8s/apps/my-service
```

### Option B: ArgoCD `Application`

```yaml
spec:
  source:
    repoURL: ghcr.io/bumuellp/charts
    chart: bum-app
    targetRevision: 0.2.0
```

### Option C: K3s `HelmChart` CRD

```yaml
apiVersion: helm.cattle.io/v1
kind: HelmChart
metadata:
  name: my-service
  namespace: kube-system
spec:
  chart: oci://ghcr.io/bumuellp/charts/bum-app
  version: 0.2.0
  targetNamespace: apps
  createNamespace: true
  valuesContent: |-
    image:
      repository: ghcr.io/example/api-service
      tag: "1.4.2"
```

---

## Local Validation

```bash
helm lint --strict charts/bum-common
for chart in charts/bum-app charts/zero-trust-namespace charts/backup-bridge charts/edge-gateway charts/observability-lite; do
  helm dependency update "$chart"
  helm lint --strict "$chart"
  helm unittest "$chart"
done
```
