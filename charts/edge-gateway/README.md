# edge-gateway

Deploys a zero-trust edge gateway bundle parameterized by `domain`:

- **Traefik**: optional K3s `HelmChartConfig` for the Traefik chart 40+ of K3s 1.36 and newer (with access logs, `fsGroup: 65532` and `0440` secret permissions when CrowdSec is enabled), `TLSStore`, and security/ForwardAuth/CrowdSec `Middleware` resources
- **Cert-Manager**: optional pinned K3s `HelmChart`s, ACME `ClusterIssuer` (`dns01Webhook` or `http01`), and `Certificate` (wildcard for DNS-01; non-wildcard for HTTP-01)
- **Authelia**: hardened SSO Deployment (`strategy: Recreate`) + non-root SQLite `PreBackupPod` + `IngressRoute`
- **CrowdSec**: edge `StatefulSet` LAPI with persistent `/etc/crowdsec` + headless/ClusterIP Services. It runs as root without capabilities, because its hub files and the container logs are readable by root only. The `firewall-bouncer` DaemonSet is off by default: CrowdSec publishes no image for it
- **Endlessh**: edge SSH tarpit DaemonSet + `NetworkPolicy` that keeps it reachable from the internet

## What CrowdSec Sees

The default `crowdsec.acquisYaml` reads `auth.log` and `syslog` of the node plus the container logs of Traefik and Endlessh. Debian 13 writes the two files only when the `rsyslog` package is installed.

If CrowdSec is unreachable, Traefik answers all requests with 403 (`traefik.middlewares.crowdsecUpdateMaxFailure: 0`). Set `-1` if the sites should stay reachable instead.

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
