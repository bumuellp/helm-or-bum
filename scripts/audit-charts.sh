#!/usr/bin/env bash
set -euo pipefail

K8S_VERSION="${K8S_VERSION:-1.36.4}"
K8S_MINOR="${K8S_MINOR:-v1.36}"
CRDS_CATALOG_SHA="b50f3fbc45169a14b6d2d3f767b32fd96ef4a3fa"
SCHEMA_CRD="https://raw.githubusercontent.com/datreeio/CRDs-catalog/${CRDS_CATALOG_SHA}/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json"
SKIP_KUBECONFORM="${SKIP_KUBECONFORM:-false}"
SKIP_TRIVY="${SKIP_TRIVY:-false}"

if [ -n "${RENDER_DIR:-}" ]; then
  mkdir -p "$RENDER_DIR"
else
  RENDER_DIR="$(mktemp -d)"
  trap 'rm -rf "$RENDER_DIR"' EXIT
fi

CHARTS=(
  charts/bum-app
  charts/zero-trust-namespace
  charts/backup-bridge
  charts/edge-gateway
  charts/observability-lite
)

default_namespace_for() {
  case "$1" in
    bum-app) echo "apps" ;;
    backup-bridge) echo "kube-system" ;;
    observability-lite) echo "monitoring" ;;
    *) echo "default" ;;
  esac
}

audit_manifest() {
  local cname="$1"
  local out="$2"

  if [ ! -s "$out" ]; then
    echo "Skipping empty rendered output: ${out}"
    return 0
  fi

  if [ "$SKIP_KUBECONFORM" != "true" ]; then
    echo "=== Kubeconform: ${out} ==="
    kubeconform -summary -strict -kubernetes-version "$K8S_VERSION" \
      -schema-location default \
      -schema-location "$SCHEMA_CRD" \
      -skip HelmChart,HelmChartConfig \
      "$out"
  fi

  echo "=== Kube-score (standalone): ${out} ==="
  if [ "$cname" = "zero-trust-namespace" ]; then
    kube-score score --kubernetes-version "$K8S_MINOR" --ignore-test pod-networkpolicy,networkpolicy-targets-pod "$out"
  else
    kube-score score --kubernetes-version "$K8S_MINOR" --ignore-test pod-networkpolicy "$out"
  fi
}

for chart in "${CHARTS[@]}"; do
  helm dependency update "$chart"
  cname="$(basename "$chart")"
  ns="$(default_namespace_for "$cname")"

  default_out="${RENDER_DIR}/${cname}-default.yaml"
  echo "=== Rendering ${chart} (default values, namespace=${ns}) ==="
  helm template "ci-default" "$chart" --namespace "$ns" > "$default_out"
  audit_manifest "$cname" "$default_out"

  for vf in "${chart}"/ci/*-values.yaml; do
    [ -e "$vf" ] || continue
    fname="$(basename "$vf" .yaml)"
    out="${RENDER_DIR}/${cname}-${fname}.yaml"
    echo "=== Rendering ${chart} (${fname}) ==="
    helm template "ci-${fname}" "$chart" --namespace "$ns" -f "$vf" > "$out"
    audit_manifest "$cname" "$out"
  done
done

echo "=== Combined multi-tier kube-score (full NetworkPolicy enforcement, zero ignores) ==="
{
  helm template ns charts/zero-trust-namespace -f charts/zero-trust-namespace/ci/multi-tier-values.yaml
  helm template sample-api charts/bum-app -f charts/bum-app/ci/standard-values.yaml
  helm template rclone-bridge charts/backup-bridge -f charts/backup-bridge/ci/storage-k8up-values.yaml
  helm template edge charts/edge-gateway -f charts/edge-gateway/ci/full-edge-values.yaml
  helm template obs charts/observability-lite -f charts/observability-lite/ci/full-stack-values.yaml
} | kube-score score --kubernetes-version "$K8S_MINOR" -

if [ "$SKIP_TRIVY" != "true" ]; then
  echo "=== Trivy Misconfiguration Scan on Rendered Manifests ==="
  trivy config --config trivy.yaml --ignorefile .trivyignore.yaml "$RENDER_DIR"
fi
