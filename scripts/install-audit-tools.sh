#!/usr/bin/env bash
set -euo pipefail

BIN_DIR="${BIN_DIR:-${HOME}/.local/bin}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$BIN_DIR"

KUBECONFORM_VERSION="v0.6.7"
KUBECONFORM_SHA256="95f14e87aa28c09d5941f11bd024c1d02fdc0303ccaa23f61cef67bc92619d73"

KUBESCORE_VERSION="v1.18.0"
KUBESCORE_SHA256="2f4c3a43045ac4006fa1adcf970660828d2df09c4e9165bafe27d36479fa355a"

TRIVY_VERSION="v0.76.2"
TRIVY_SHA256="bc0fc726e017b8927a62b2d3531d7a84ee01769daf5c99ed866dced54089fdbf"

download_and_verify() {
  local url="$1"
  local expected_sha="$2"
  local archive="$3"
  local target_bin="$4"

  curl -fsSL --proto '=https' --tlsv1.2 -o "${TMP_DIR}/${archive}" "$url"
  echo "${expected_sha}  ${TMP_DIR}/${archive}" | sha256sum -c -
  tar -xzf "${TMP_DIR}/${archive}" -C "$BIN_DIR" "$target_bin"
  chmod +x "${BIN_DIR}/${target_bin}"
}

download_and_verify \
  "https://github.com/yannh/kubeconform/releases/download/${KUBECONFORM_VERSION}/kubeconform-linux-amd64.tar.gz" \
  "$KUBECONFORM_SHA256" \
  "kubeconform.tar.gz" \
  "kubeconform"

download_and_verify \
  "https://github.com/zegl/kube-score/releases/download/${KUBESCORE_VERSION}/kube-score_${KUBESCORE_VERSION#v}_linux_amd64.tar.gz" \
  "$KUBESCORE_SHA256" \
  "kube-score.tar.gz" \
  "kube-score"

download_and_verify \
  "https://github.com/aquasecurity/trivy/releases/download/${TRIVY_VERSION}/trivy_${TRIVY_VERSION#v}_Linux-64bit.tar.gz" \
  "$TRIVY_SHA256" \
  "trivy.tar.gz" \
  "trivy"

if [ -n "${GITHUB_PATH:-}" ]; then
  echo "$BIN_DIR" >> "$GITHUB_PATH"
fi
