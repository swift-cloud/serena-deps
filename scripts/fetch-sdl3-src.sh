#!/usr/bin/env bash
set -euo pipefail

SDL3_TAG="${1:-release-3.4.22}"
SDL3_VER="${SDL3_TAG#release-}"
OUT_DIR="${2:-sdl3-src}"
EXPECTED_SHA256="60311d7eb782ba4db8dcf29c01c25e04071973a464a31dd96016dcdbe3ec9427"

TARBALL="SDL3-${SDL3_VER}.tar.gz"
URL="https://github.com/libsdl-org/SDL/releases/download/${SDL3_TAG}/${TARBALL}"

echo "==> Downloading ${URL}"
curl -fsSL -o "${TARBALL}" "${URL}"

if [[ "${SDL3_TAG}" == "release-3.4.22" ]]; then
  if command -v sha256sum >/dev/null 2>&1; then
    ACTUAL="$(sha256sum "${TARBALL}" | awk '{print $1}')"
  else
    ACTUAL="$(shasum -a 256 "${TARBALL}" | awk '{print $1}')"
  fi
  if [[ "${ACTUAL}" != "${EXPECTED_SHA256}" ]]; then
    echo "ERROR: SHA-256 mismatch for ${TARBALL}: expected ${EXPECTED_SHA256}, got ${ACTUAL}" >&2
    exit 1
  fi
  echo "==> SHA-256 verified: ${ACTUAL}"
fi

rm -rf "${OUT_DIR}"
mkdir -p "${OUT_DIR}"
tar -xzf "${TARBALL}" -C "${OUT_DIR}" --strip-components=1
rm -f "${TARBALL}"
