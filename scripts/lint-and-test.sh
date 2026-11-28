#!/usr/bin/env bash
set -euo pipefail

CHARTS=(
  charts/bum-app
  charts/zero-trust-namespace
  charts/backup-bridge
  charts/edge-gateway
  charts/observability-lite
)

echo "=== Linting charts/bum-common ==="
helm lint --strict charts/bum-common

for chart in "${CHARTS[@]}"; do
  echo "=== Updating dependencies for ${chart} ==="
  helm dependency update "$chart"

  echo "=== Linting ${chart} (default values) ==="
  helm lint --strict "$chart"

  for vf in "${chart}"/ci/*-values.yaml; do
    [ -e "$vf" ] || continue
    echo "=== Linting ${chart} with ${vf} ==="
    helm lint --strict "$chart" -f "$vf"
  done
done

for chart in "${CHARTS[@]}"; do
  echo "=== Running helm unittest for ${chart} ==="
  helm unittest "$chart"
done
