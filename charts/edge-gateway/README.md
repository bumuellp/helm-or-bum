# edge-gateway

Deploys a zero-trust edge gateway bundle parameterized by `domain`:

- **Traefik**: optional K3s `HelmChartConfig` (with `fsGroup: 65532` and `0440` secret permissions when CrowdSec is enabled), `TLSStore`, and security/ForwardAuth/CrowdSec `Middleware` resources
- **Cert-Manager**: optional pinned K3s `HelmChart`s, ACME `ClusterIssuer` (`dns01Webhook` or `http01`), and `Certificate` (wildcard for DNS-01; non-wildcard for HTTP-01)
- **Authelia**: hardened SSO Deployment (`strategy: Recreate`) + non-root SQLite `PreBackupPod` + `IngressRoute`
- **CrowdSec**: edge `StatefulSet` LAPI (with writable `/etc/crowdsec` `emptyDir` initialized by `init-crowdsec-etc`) + headless/ClusterIP Services + edge `firewall-bouncer` DaemonSet
- **Endlessh**: edge SSH tarpit DaemonSet

## Required Secrets

- In `securityNamespace` (`security`):
  - `security-secrets`: `AUTHELIA_SESSION_SECRET`, `AUTHELIA_STORAGE_ENCRYPTION_KEY`, `AUTHELIA_JWT_SECRET`, `CROWDSEC_BOUNCER_KEY_FIREWALL`, optional `CROWDSEC_BOUNCER_KEY_TRAEFIK`, optional `CROWDSEC_ENROLL_KEY`
  - `authelia-users-secret`: `users_database.yml`
- In `traefikNamespace` (`kube-system`):
  - `traefik-crowdsec-secret` (if `traefik.helmChartConfig.enabled: true` and `crowdsec.enabled: true`): `crowdsec-lapi-key`
- In `certManager.helmCharts.clusterResourceNamespace` (defaults to `cert-manager`):
  - DNS webhook secret referenced by `certManager.clusterIssuer.solver.dns01Webhook.config` (if using `dns01Webhook`)

> **Transport Security Note**: Cluster-internal calls from Traefik/bouncers to `authelia` and `crowdsec` LAPI use `http://`; ensure your CNI encrypts pod-to-pod traffic (e.g. WireGuard or mTLS mesh).

## Kustomize Note

Because `edge-gateway` spans `securityNamespace`, `traefikNamespace`, and cluster-scoped resources, do **not** set a top-level `namespace:` in a consumer `kustomization.yaml` (use `helmCharts[].namespace` or chart values instead).
