#!/usr/bin/env bash
# Sinh context nén bằng repomix (version PIN) để phân tích cấp module.
# Dùng: ./pack-context.sh [path] [output]
set -euo pipefail

REPOMIX_VERSION="0.2.45"   # pin để hành vi ổn định
PATH_IN="${1:-.}"
OUTPUT="${2:-.agent/context/context.xml}"

if ! command -v npx >/dev/null 2>&1; then
  echo "npx not found. Cài Node.js trước." >&2
  exit 1
fi

mkdir -p "$(dirname "$OUTPUT")"
echo "Packing context (repomix@$REPOMIX_VERSION) from '$PATH_IN' ..."
npx --yes "repomix@$REPOMIX_VERSION" "$PATH_IN" --compress --output "$OUTPUT"
echo "Context packed to $OUTPUT"
