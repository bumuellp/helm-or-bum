# zero-trust-namespace

Declares multi-tier Kubernetes `Namespace` resources with Pod Security Admission (`enforce`, `audit`, and `warn`), zero-trust `NetworkPolicy` baselines (`default-deny-ingress`, `default-deny-egress` with DNS allowlist or opt-in `default-allow-egress`, plus scoped ingress allowlists), and optional per-namespace K8up `Schedule` resources.

## Notes on Pod Security Standards

- Defaults to `enforce: baseline`, `audit: restricted`, `warn: restricted`.
- Namespaces hosting node-level daemons (`hostNetwork`, `hostPort`, `hostPath`, or extra capabilities) must set `podSecurityEnforce: privileged`.

## Notes on Backups

- Backup jobs run as root (`backupSchedule.podSecurityContext`), because K8up's default UID 65532 silently skips files that only their owner may read. They need no extra capabilities, so `enforce: baseline` still admits them.
- Schedules that share one repository must not create it at the same time. Initialize the repository once before the first run, e.g. with `repositoryInit` of the `backup-bridge` chart.

## Example

```yaml
namespaces:
  apps:
    podSecurityEnforce: baseline
    backupSchedule:
      enabled: true
  monitoring:
    podSecurityEnforce: privileged
    backupSchedule:
      enabled: true
```
