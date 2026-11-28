#!/usr/bin/env bash
set -euo pipefail

: "${GITHUB_TOKEN:?GITHUB_TOKEN must be set}"
: "${GITHUB_ACTOR:?GITHUB_ACTOR must be set}"
: "${REPOSITORY_OWNER:?REPOSITORY_OWNER must be set}"

if [ -n "${PKG_DIR:-}" ]; then
  mkdir -p "$PKG_DIR"
  CLEAN_PKG_DIR="false"
else
  PKG_DIR="$(mktemp -d)"
  CLEAN_PKG_DIR="true"
fi

cleanup() {
  helm registry logout ghcr.io >/dev/null 2>&1 || true
  if [ "$CLEAN_PKG_DIR" = "true" ]; then
    rm -rf "$PKG_DIR"
  fi
}
trap cleanup EXIT

echo "$GITHUB_TOKEN" | helm registry login ghcr.io -u "$GITHUB_ACTOR" --password-stdin

OWNER_LOWER="$(printf '%s' "$REPOSITORY_OWNER" | tr '[:upper:]' '[:lower:]')"
REGISTRY="oci://ghcr.io/${OWNER_LOWER}/charts"

CHARTS=(
  charts/bum-app
  charts/zero-trust-namespace
  charts/backup-bridge
  charts/edge-gateway
  charts/observability-lite
)

for chart in "${CHARTS[@]}"; do
  meta="$(helm show chart "$chart")"
  name="$(printf '%s\n' "$meta" | awk -F': *' '/^name:/ {print $2; exit}' | tr -d '"'\''')"
  version="$(printf '%s\n' "$meta" | awk -F': *' '/^version:/ {print $2; exit}' | tr -d '"'\''')"

  if [ -z "$name" ] || [ -z "$version" ]; then
    echo "Failed to resolve name/version for ${chart}" >&2
    exit 1
  fi

  if helm show chart "${REGISTRY}/${name}" --version "$version" >/dev/null 2>&1; then
    echo "Skipping ${name}:${version} (already published at ${REGISTRY}/${name})"
    continue
  fi

  echo "Packaging and pushing ${name}:${version} -> ${REGISTRY}"
  helm dependency update "$chart"
  helm package "$chart" --destination "$PKG_DIR"
  helm push "${PKG_DIR}/${name}-${version}.tgz" "$REGISTRY"
done
