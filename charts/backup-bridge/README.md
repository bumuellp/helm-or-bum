# backup-bridge

Deploys a hardened Rclone Restic HTTP bridge (`rclone serve restic`) with encrypted remote configuration, ingress/egress `NetworkPolicy` isolation (DNS scoped to `kube-dns`, HTTPS egress restricted via `egressCidrs` excluding RFC1918/metadata ranges), and an optional pinned K3s `HelmChart` CRD for the K8up v2 backup operator.

## K8up v2 Backend Wiring

In K8up v2 (`k8up.io/v1`), configure Restic REST backends per `Schedule` (e.g. via `zero-trust-namespace`'s `backupSchedule.backend.rest` and `repoPasswordSecretRef`) pointing at `http://<release>.<namespace>.svc.cluster.local:8080/`, with the backup `Secret` present in each scheduled workload namespace.

## Before the First Backup

- **Repository**: schedules that start at the same time must not create the repository in parallel, or nobody can read it afterwards. `repositoryInit.enabled: true` adds a small Job that creates it once and only checks it on later deploys.
- **Volumes**: `k8upOperator.skipWithoutAnnotation: true` backs up only volumes annotated with `k8up.io/backup: "true"`.
- **CRDs**: K8up does not ship its CRDs with the Helm chart. Apply `k8up-crd.yaml` of the [matching release](https://github.com/k8up-io/k8up/releases) before resources such as `Schedule`.

## Required Secrets

Create `backup-secrets` (or customize `secrets.existingSecret`) in the chart's namespace with:

- `RCLONE_RESTIC_USER`
- `RCLONE_RESTIC_PASS`
- `RCLONE_CRYPT_PASSWORD` (if using `crypt` remote): the obscured form, i.e. the output of `rclone obscure <password>`
- `RESTIC_PASSWORD` (if `repositoryInit.enabled: true`, in the namespace of the Job)
- `credentials.json` (if `secrets.credentialsFile.enabled: true`)

## Storage Providers

`rclone.config` takes any [rclone remote](https://rclone.org/overview/). Keep its login out of the config, which ends up in a ConfigMap: use `secrets.extraEnv` for environment variables, or `secrets.credentialsFile` for a file.

Example for any S3-compatible storage (AWS, Backblaze B2, Cloudflare R2, MinIO, ...). To change the provider, replace the endpoint, region, bucket and keys:

```yaml
rclone:
  remote: "storage-crypt:"
  config: |
    [storage]
    type = s3
    provider = Other
    env_auth = true
    endpoint = https://s3.eu-example-1.example.com
    region = eu-example-1
    no_check_bucket = true

    [storage-crypt]
    type = crypt
    remote = storage:example-backups
    filename_encryption = standard
    directory_name_encryption = true

secrets:
  extraEnv:
    - name: AWS_ACCESS_KEY_ID
      key: S3_ACCESS_KEY_ID
    - name: AWS_SECRET_ACCESS_KEY
      key: S3_SECRET_ACCESS_KEY
```

- **Provider**: rclone knows the special features of [many providers](https://rclone.org/s3/). Use its name instead of `Other` if it is listed.
- **Key**: limit it to the bucket. `no_check_bucket` keeps rclone from trying to create the bucket, which such a key may not do.
- **Versioned buckets**: deleted files stay as old versions. Set a lifecycle rule, otherwise pruned backups keep using storage.
- **Storage in the local network**: the NetworkPolicy only allows public addresses on port 443. Add others with `networkPolicy.extraEgressRules`.

> **Transport Security Note**: Restic HTTP between K8up jobs and `backup-bridge` runs over cluster-internal `http://` unless TLS certs are mounted; ensure your CNI encrypts pod traffic (e.g. WireGuard or mTLS mesh).

## Kustomize Note

When `k8upOperator.enabled: true`, the chart renders resources in both `namespaceOverride` / `.Release.Namespace` and `k8upOperator.helmChartNamespace` / `k8upOperator.namespace`. Do **not** set a top-level `namespace:` in a consumer `kustomization.yaml` (use `helmCharts[].namespace` instead).
