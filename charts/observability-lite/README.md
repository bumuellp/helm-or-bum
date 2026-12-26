# observability-lite

Lean, hardened Kubernetes observability stack:

- **Prometheus**: read-only rootfs Deployment (`UID 65534`, `strategy: Recreate`), auto-wired DNS SD scrape jobs for headless exporters + `extraScrapeConfigs`
- **Grafana**: read-only rootfs Deployment (`UID 472`, `strategy: Recreate`), K8up-annotated PVC, optional non-root SQLite `PreBackupPod`, auto-wired Prometheus/Loki datasources, optional Traefik `IngressRoute`
- **Loki**: single-replica TSDB `StatefulSet` (`UID 10001`) with configurable retention
- **Vector**: cluster-wide log DaemonSet with dedicated least-privilege `ServiceAccount`/`ClusterRole`, Downward API `VECTOR_SELF_NODE_NAME`, and Loki sink
- **Node Exporter** & optional **AMDGPU Exporter**: headless-service hardware metrics DaemonSets. For AMD GPU load and memory, `nodeExporter.extraArgs: [--collector.drm]` is usually enough

## Required Secrets

- `monitoring-secrets` (or `grafana.secretName`): `GRAFANA_ADMIN_PASSWORD`

## Alerts

`grafana.alerting` takes [alerting provisioning files](https://grafana.com/docs/grafana/latest/alerting/set-up/provision-alerting-resources/file-provisioning/) by file name: rules, contact points and notification policies. Rules refer to the data sources by UID, which Grafana derives from the name: `PBFA97CFB590B2093` (Prometheus) and `P8E80F9AEF21F6940` (Loki). Put receiver addresses and tokens into the Secret, load them with `grafana.extraEnv` and write `$NAME` in the file. See [`ci/full-stack-values.yaml`](ci/full-stack-values.yaml) for an example.

> **Host Firewall Note**: `node-exporter` (default `:9100`) and `amdgpu-exporter` (`:9835`, when enabled) run with `hostNetwork: true`; block these ports on public/edge node firewalls so metrics are only scraped inside your cluster/mesh.

## Kustomize Note

Prometheus/Grafana/Vector internal service FQDNs and Vector's `<namespace>-vector` `ClusterRole`/`ClusterRoleBinding` use `namespaceOverride` / `.Release.Namespace`. Set `helmCharts[].namespace` (or `namespaceOverride`) in `kustomization.yaml` rather than relying solely on a top-level `namespace:` transformer.
