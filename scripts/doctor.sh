#!/usr/bin/env bash
# Kiểm tra môi trường dev cơ bản. Không thay đổi gì.
set -u

check() {
  if command -v "$1" >/dev/null 2>&1; then
    printf "  [ok]   %-6s %s\n" "$1" "$(command -v "$1")"
  else
    printf "  [miss] %-6s not found in PATH\n" "$1"
  fi
}

echo "Checking environment..."
for t in git node npm java mvn; do check "$t"; done
echo "Doctor check completed."
exit 0
