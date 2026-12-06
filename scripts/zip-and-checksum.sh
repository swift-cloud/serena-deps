#!/usr/bin/env bash
set -euo pipefail

IN_DIR="${1:-out}"
RELEASE_DIR="${2:-release-assets}"
rm -rf "${RELEASE_DIR}"
mkdir -p "${RELEASE_DIR}"

ABS_IN="$(cd "${IN_DIR}" && pwd)"
ABS_OUT="$(cd "${RELEASE_DIR}" && pwd)"

echo "# Serena Binary Dependency Checksums" > "${ABS_OUT}/CHECKSUMS.md"
echo "" >> "${ABS_OUT}/CHECKSUMS.md"
echo "| Artifact | Size | SwiftPM SHA-256 Checksum |" >> "${ABS_OUT}/CHECKSUMS.md"
echo "|---|---|---|" >> "${ABS_OUT}/CHECKSUMS.md"
echo "{" > "${ABS_OUT}/checksums.json"
first=1

for bundle in "${ABS_IN}"/*.artifactbundle; do
  name="$(basename "${bundle}")"
  zip_name="${name}.zip"
  zip_path="${ABS_OUT}/${zip_name}"
  echo "==> Zipping ${name} -> ${zip_name}"
  (cd "${ABS_IN}" && zip -r -q -y "${zip_path}" "${name}")
  checksum="$(swift package compute-checksum "${zip_path}")"
  size="$(ls -lh "${zip_path}" | awk '{print $5}')"
  echo "| \`${zip_name}\` | ${size} | \`${checksum}\` |" >> "${ABS_OUT}/CHECKSUMS.md"
  if [[ "${first}" -eq 0 ]]; then
    echo "," >> "${ABS_OUT}/checksums.json"
  fi
  first=0
  printf '  "%s": "%s"' "${zip_name}" "${checksum}" >> "${ABS_OUT}/checksums.json"
done

echo "" >> "${ABS_OUT}/checksums.json"
echo "}" >> "${ABS_OUT}/checksums.json"
cat "${ABS_OUT}/CHECKSUMS.md"
