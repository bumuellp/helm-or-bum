# observability-lite

Lean, hardened Kubernetes observability stack:

- **Prometheus**: read-only rootfs Deployment (`UID 65534`, `strategy: Recreate`), auto-wired DNS SD scrape jobs for headless exporters + `extraScrapeConfigs`
- **Grafana**: read-only rootfs Deployment (`UID 472`, `strategy: Recreate`), K8up-annotated PVC, optional non-root SQLite `PreBackupPod`, auto-wired Prometheus/Loki datasources, optional Traefik `IngressRoute`
- **Loki**: single-replica TSDB `StatefulSet` (`UID 10001`) with configurable retention
- **Vector**: cluster-wide log DaemonSet with dedicated least-privilege `ServiceAccount`/`ClusterRole`, Downward API `VECTOR_SELF_NODE_NAME`, and Loki sink
- **Node Exporter** & optional **AMDGPU Exporter**: headless-service hardware metrics DaemonSets. For AMD GPU load and memory, `nodeExporter.extraArgs: [--collector.drm]` is usually enough

## Required Secrets

- `monitoring-secrets` (or `grafana.secretName`): `GRAFANA_ADMIN_PASSWORD`

> **Host Firewall Note**: `node-exporter` (default `:9100`) and `amdgpu-exporter` (`:9835`, when enabled) run with `hostNetwork: true`; block these ports on public/edge node firewalls so metrics are only scraped inside your cluster/mesh.

## Kustomize Note

Prometheus/Grafana/Vector internal service FQDNs and Vector's `<namespace>-vector` `ClusterRole`/`ClusterRoleBinding` use `namespaceOverride` / `.Release.Namespace`. Set `helmCharts[].namespace` (or `namespaceOverride`) in `kustomization.yaml` rather than relying solely on a top-level `namespace:` transformer.
