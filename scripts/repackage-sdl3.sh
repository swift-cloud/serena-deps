#!/usr/bin/env bash
set -euo pipefail

SDL3_VERSION="${1:-release-3.4.22}"
ARTIFACTS_DIR="${2:-artifacts}"
OUT_DIR="${3:-out}"

BUNDLE_DIR="${OUT_DIR}/SerenaSDL3.artifactbundle"
rm -rf "${BUNDLE_DIR}"
mkdir -p "${BUNDLE_DIR}/include"

# Copy canonical SDL3 headers from the macos-arm64 install tree (platform-neutral C headers).
cp -R "${ARTIFACTS_DIR}/sdl3-macos-arm64/include/SDL3" "${BUNDLE_DIR}/include/SDL3"

cat <<'HDR' > "${BUNDLE_DIR}/include/csdl3bin.h"
#ifndef SERENA_CSDL3BIN_H_
#define SERENA_CSDL3BIN_H_
#include "SDL3/SDL.h"
#if defined(__APPLE__)
#include "SDL3/SDL_metal.h"
#endif
#endif
HDR

cat <<'MAP' > "${BUNDLE_DIR}/include/module.modulemap"
module CSDL3Bin {
    header "csdl3bin.h"
    export *
}
MAP

find_static_lib() {
  local dir="$1"
  local candidate
  for candidate in \
    "${dir}/lib/libSDL3.a" \
    "${dir}/lib64/libSDL3.a" \
    "${dir}/lib/SDL3-static.lib" \
    "${dir}/lib/SDL3.lib"; do
    if [[ -f "${candidate}" ]]; then
      echo "${candidate}"
      return 0
    fi
  done
  echo "ERROR: Could not find SDL3 static library in ${dir}" >&2
  find "${dir}" -maxdepth 3 -ls >&2
  exit 1
}

SLICES=(
  "sdl3-macos-arm64:macos-arm64:arm64-apple-macosx:libSDL3.a"
  "sdl3-macos-x86_64:macos-x86_64:x86_64-apple-macosx:libSDL3.a"
  "sdl3-linux-x86_64:linux-x86_64:x86_64-unknown-linux-gnu:libSDL3.a"
  "sdl3-linux-aarch64:linux-aarch64:aarch64-unknown-linux-gnu:libSDL3.a"
  "sdl3-windows-x86_64:windows-x86_64:x86_64-unknown-windows-msvc:SDL3-static.lib"
)

variants_json=""
first=1
for spec in "${SLICES[@]}"; do
  IFS=':' read -r art_dir subdir triple target_name <<< "${spec}"
  src_lib="$(find_static_lib "${ARTIFACTS_DIR}/${art_dir}")"
  mkdir -p "${BUNDLE_DIR}/${subdir}/lib"
  cp "${src_lib}" "${BUNDLE_DIR}/${subdir}/lib/${target_name}"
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

cat <<JSON > "${BUNDLE_DIR}/info.json"
{
  "schemaVersion": "1.2",
  "artifacts": {
    "CSDL3Bin": {
      "version": "${SDL3_VERSION#release-}",
      "type": "staticLibrary",
      "variants": [
${variants_json}
      ]
    }
  }
}
JSON
echo "==> Built ${BUNDLE_DIR}"
