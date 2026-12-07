#!/usr/bin/env bash
set -euo pipefail

AK_VERSION="${1:-0.23.2}"
AK_VERSION="${AK_VERSION#v}"
OUT_DIR="${2:-out}"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

EXPECTED_SHA256="c7fa84f8f34fca909f662375737a54f98b17cf9eae51fffd94ab3d9f662e3681"
ZIP_NAME="accesskit-c-${AK_VERSION}.zip"
URL="https://github.com/AccessKit/accesskit-c/releases/download/${AK_VERSION}/${ZIP_NAME}"
ZIP_PATH="${WORK_DIR}/${ZIP_NAME}"

echo "==> Fetching ${URL}"
curl -fsSL -o "${ZIP_PATH}" "${URL}"

if [[ "${AK_VERSION}" == "0.23.2" ]]; then
  ACTUAL="$(sha256sum "${ZIP_PATH}" | awk '{print $1}')"
  if [[ "${ACTUAL}" != "${EXPECTED_SHA256}" ]]; then
    echo "ERROR: SHA-256 mismatch for ${ZIP_NAME}: expected ${EXPECTED_SHA256}, got ${ACTUAL}" >&2
    exit 1
  fi
  echo "    SHA-256 OK: ${ACTUAL}"
fi

mkdir -p "${WORK_DIR}/unpacked"
unzip -q "${ZIP_PATH}" -d "${WORK_DIR}/unpacked"
ROOT="${WORK_DIR}/unpacked/accesskit-c-${AK_VERSION}"

write_headers() {
  local bundle_dir="$1"
  mkdir -p "${bundle_dir}/include"
  cp "${ROOT}/include/accesskit.h" "${bundle_dir}/include/accesskit.h"
  cat <<'HDR' > "${bundle_dir}/include/caccesskitbin.h"
#ifndef SERENA_CACCESSKITBIN_H_
#define SERENA_CACCESSKITBIN_H_
#include "accesskit.h"
#endif
HDR
  cat <<'MAP' > "${bundle_dir}/include/module.modulemap"
module CAccessKitBin {
    header "caccesskitbin.h"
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
    IFS=':' read -r rel_src subdir triple target_name <<< "${spec}"
    mkdir -p "${bundle_dir}/${subdir}/lib"
    cp "${ROOT}/${rel_src}" "${bundle_dir}/${subdir}/lib/${target_name}"
    if [[ "${triple}" == *"-linux-"* ]] && command -v objcopy >/dev/null 2>&1; then
      objcopy --weaken-symbol=rust_eh_personality "${bundle_dir}/${subdir}/lib/${target_name}"
    elif [[ "${triple}" == *"-windows-"* ]] && command -v llvm-objcopy >/dev/null 2>&1 && command -v llvm-ar >/dev/null 2>&1 && command -v llvm-nm >/dev/null 2>&1; then
      local lib_path="${bundle_dir}/${subdir}/lib/${target_name}"
      local member
      member="$(llvm-nm -A --defined-only "${lib_path}" | awk '/rust_eh_personality/ && !f {split($1,a,":"); print a[2]; f=1}')"
      if [[ -n "${member}" ]]; then
        local tmp_obj_dir
        tmp_obj_dir="$(mktemp -d)"
        (
          cd "${tmp_obj_dir}"
          llvm-ar x "${lib_path}" "${member}"
          llvm-objcopy --redefine-sym rust_eh_personality=serena_accesskit_eh_personality "${member}"
          llvm-ar r "${lib_path}" "${member}"
        )
        rm -rf "${tmp_obj_dir}"
      fi
    fi
    if [[ "${first}" -eq 0 ]]; then
      variants_json+=","
    fi
    first=0
    variants_json+="$(cat <<JSON
        {
          "path": "${subdir}/lib/${target_name}",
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
    "CAccessKitBin": {
      "version": "${AK_VERSION}",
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

make_bundle "SerenaAccessKit-macos" \
  "lib/macos/arm64/static/libaccesskit.a:macos-arm64:arm64-apple-macosx:libaccesskit.a" \
  "lib/macos/x86_64/static/libaccesskit.a:macos-x86_64:x86_64-apple-macosx:libaccesskit.a"

make_bundle "SerenaAccessKit-linux" \
  "lib/linux/x86_64/static/libaccesskit.a:linux-x86_64:x86_64-unknown-linux-gnu:libaccesskit.a"

make_bundle "SerenaAccessKit-windows" \
  "lib/windows/x86_64/msvc/static/accesskit.lib:windows-x86_64:x86_64-unknown-windows-msvc:accesskit.lib" \
  "lib/windows/arm64/msvc/static/accesskit.lib:windows-arm64:aarch64-unknown-windows-msvc:accesskit.lib"

make_bundle "SerenaAccessKit-all" \
  "lib/macos/arm64/static/libaccesskit.a:macos-arm64:arm64-apple-macosx:libaccesskit.a" \
  "lib/macos/x86_64/static/libaccesskit.a:macos-x86_64:x86_64-apple-macosx:libaccesskit.a" \
  "lib/linux/x86_64/static/libaccesskit.a:linux-x86_64:x86_64-unknown-linux-gnu:libaccesskit.a" \
  "lib/windows/x86_64/msvc/static/accesskit.lib:windows-x86_64:x86_64-unknown-windows-msvc:accesskit.lib" \
  "lib/windows/arm64/msvc/static/accesskit.lib:windows-arm64:aarch64-unknown-windows-msvc:accesskit.lib"
