#!/usr/bin/env bash
set -euo pipefail

WGPU_VERSION="${1:-v29.0.1.1}"
OUT_DIR="${2:-out}"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

mkdir -p "${OUT_DIR}"

declare -A EXPECTED_SHA=(
  ["macos-aarch64"]="a5797a37b1adf720bcd5dcffb291edbbd5b7b14be0a3874c28e6393a655a7a3e"
  ["macos-x86_64"]="8e2f7378548ddd0e2cf21e7d864dda46e953f0af724855a33778b85ead206d41"
  ["linux-x86_64"]="95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a"
  ["linux-aarch64"]="015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a"
  ["windows-x86_64-msvc"]="7e67d7445c42aeb85e30f88930fd8d7d83ee769e3390aeb1ada75ebf3cf78132"
)

fetch_slice() {
  local key="$1"
  local zip_name="wgpu-${key}-release.zip"
  local url="https://github.com/gfx-rs/wgpu-native/releases/download/${WGPU_VERSION}/${zip_name}"
  local zip_path="${WORK_DIR}/${zip_name}"
  local slice_dir="${WORK_DIR}/unpacked/${key}"

  echo "==> Fetching ${url}"
  curl -fsSL -o "${zip_path}" "${url}"

  if [[ "${WGPU_VERSION}" == "v29.0.1.1" ]]; then
    local actual
    actual="$(sha256sum "${zip_path}" | awk '{print $1}')"
    local expected="${EXPECTED_SHA[${key}]}"
    if [[ "${actual}" != "${expected}" ]]; then
      echo "ERROR: SHA-256 mismatch for ${zip_name}: expected ${expected}, got ${actual}" >&2
      exit 1
    fi
    echo "    SHA-256 OK: ${actual}"
  fi

  mkdir -p "${slice_dir}"
  unzip -q "${zip_path}" -d "${slice_dir}"
}

for key in macos-aarch64 macos-x86_64 linux-x86_64 linux-aarch64 windows-x86_64-msvc; do
  fetch_slice "${key}"
done

write_headers() {
  local bundle_dir="$1"
  mkdir -p "${bundle_dir}/include/webgpu"
  cp "${WORK_DIR}/unpacked/macos-aarch64/include/webgpu/webgpu.h" "${bundle_dir}/include/webgpu/"
  cp "${WORK_DIR}/unpacked/macos-aarch64/include/webgpu/wgpu.h" "${bundle_dir}/include/webgpu/"
  cat <<'HDR' > "${bundle_dir}/include/cwgpunativebin.h"
#ifndef SERENA_CWGPUNATIVEBIN_H_
#define SERENA_CWGPUNATIVEBIN_H_
#include "webgpu/webgpu.h"
#include "webgpu/wgpu.h"
#endif
HDR
  cat <<'MAP' > "${bundle_dir}/include/module.modulemap"
module CWGPUNativeBin {
    header "cwgpunativebin.h"
    export *
}
MAP
}

make_bundle() {
  local bundle_name="$1"
  shift
  local bundle_dir="${OUT_DIR}/${bundle_name}.artifactbundle"
  rm -rf "${bundle_dir}"
  mkdir -p "${bundle_dir}"
  write_headers "${bundle_dir}"

  local variants_json=""
  local first=1
  for spec in "$@"; do
    IFS=':' read -r key subdir triple libfile <<< "${spec}"
    mkdir -p "${bundle_dir}/${subdir}/lib"
    cp "${WORK_DIR}/unpacked/${key}/lib/${libfile}" "${bundle_dir}/${subdir}/lib/${libfile}"
    if [[ "${triple}" == *"-linux-"* ]] && command -v objcopy >/dev/null 2>&1; then
      objcopy --weaken-symbol=rust_eh_personality "${bundle_dir}/${subdir}/lib/${libfile}"
    fi
    if [[ "${first}" -eq 0 ]]; then
      variants_json+=","
    fi
    first=0
    variants_json+="$(cat <<JSON
        {
          "path": "${subdir}/lib/${libfile}",
          "supportedTriples": ["${triple}"],
          "staticLibraryMetadata": {
            "headerPaths": ["include"],
            "moduleMapPath": "include/module.modulemap"
          }
        }
JSON
)"
  done

  cat <<JSON > "${bundle_dir}/info.json"
{
  "schemaVersion": "1.2",
  "artifacts": {
    "CWGPUNativeBin": {
      "version": "${WGPU_VERSION#v}",
      "type": "staticLibrary",
      "variants": [
${variants_json}
      ]
    }
  }
}
JSON
  echo "==> Built ${bundle_dir}"
}

make_bundle "SerenaWGPU-macos" \
  "macos-aarch64:macos-arm64:arm64-apple-macosx:libwgpu_native.a" \
  "macos-x86_64:macos-x86_64:x86_64-apple-macosx:libwgpu_native.a"

make_bundle "SerenaWGPU-linux" \
  "linux-x86_64:linux-x86_64:x86_64-unknown-linux-gnu:libwgpu_native.a" \
  "linux-aarch64:linux-aarch64:aarch64-unknown-linux-gnu:libwgpu_native.a"

make_bundle "SerenaWGPU-windows" \
  "windows-x86_64-msvc:windows-x86_64:x86_64-unknown-windows-msvc:wgpu_native.lib"

make_bundle "SerenaWGPU-all" \
  "macos-aarch64:macos-arm64:arm64-apple-macosx:libwgpu_native.a" \
  "macos-x86_64:macos-x86_64:x86_64-apple-macosx:libwgpu_native.a" \
  "linux-x86_64:linux-x86_64:x86_64-unknown-linux-gnu:libwgpu_native.a" \
  "linux-aarch64:linux-aarch64:aarch64-unknown-linux-gnu:libwgpu_native.a" \
  "windows-x86_64-msvc:windows-x86_64:x86_64-unknown-windows-msvc:wgpu_native.lib"
