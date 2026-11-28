# backup-bridge

Deploys a hardened Rclone Restic HTTP bridge (`rclone serve restic`) with encrypted remote configuration, ingress/egress `NetworkPolicy` isolation (DNS scoped to `kube-dns`, HTTPS egress restricted via `egressCidrs` excluding RFC1918/metadata ranges), and an optional pinned K3s `HelmChart` CRD for the K8up v2 backup operator.

## K8up v2 Backend Wiring

In K8up v2 (`k8up.io/v1`), configure Restic REST backends per `Schedule` (e.g. via `zero-trust-namespace`'s `backupSchedule.backend.rest` and `repoPasswordSecretRef`) pointing at `http://<release>.<namespace>.svc.cluster.local:8080/`, with the backup `Secret` present in each scheduled workload namespace.

## Required Secrets

Create `backup-secrets` (or customize `secrets.existingSecret`) in the chart's namespace with:

- `RCLONE_RESTIC_USER`
- `RCLONE_RESTIC_PASS`
- `RCLONE_CRYPT_PASSWORD` (if using `crypt` remote)
- `credentials.json` (if `secrets.credentialsFile.enabled: true`)

> **Transport Security Note**: Restic HTTP between K8up jobs and `backup-bridge` runs over cluster-internal `http://` unless TLS certs are mounted; ensure your CNI encrypts pod traffic (e.g. WireGuard or mTLS mesh).

## Kustomize Note

When `k8upOperator.enabled: true`, the chart renders resources in both `namespaceOverride` / `.Release.Namespace` and `k8upOperator.helmChartNamespace` / `k8upOperator.namespace`. Do **not** set a top-level `namespace:` in a consumer `kustomization.yaml` (use `helmCharts[].namespace` instead).
