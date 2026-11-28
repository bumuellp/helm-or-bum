# bum-common

Shared Helm **library chart** providing baseline Kubernetes pod/container hardening defaults, node-role scheduling presets, standard Kubernetes labels, resource defaults with mandatory `ephemeral-storage`, probe rendering, Traefik `IngressRoute`, K8up SQLite `PreBackupPod`, and scoped `kube-score/ignore` helpers.

## Usage

Declare `bum-common` as a dependency in an application chart's `Chart.yaml`:

```yaml
dependencies:
  - name: bum-common
    version: 0.1.0
    repository: file://../bum-common
```

## Available Helpers

- `bum-common.name`, `bum-common.appFullname`, `bum-common.namespace`, `bum-common.chart`
- `bum-common.labels`, `bum-common.selectorLabels`
- `bum-common.scheduling`
- `bum-common.podSecurityContext`, `bum-common.containerSecurityContext`, `bum-common.kubeScoreAnnotations`
- `bum-common.resources`
- `bum-common.probe`
- `bum-common.ingressRoute`
- `bum-common.sqlitePreBackupPod`
