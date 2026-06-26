#!/usr/bin/env bash
# PreToolUse hook cho Claude Code (macOS/Linux): chặn cứng lệnh phá hủy.
# Đọc JSON từ stdin: { "tool_name": "Bash", "tool_input": { "command": "..." } }
# Khớp pattern nguy hiểm -> exit 2 (Claude Code chặn tool call). Ngược lại exit 0.
set -euo pipefail

raw="$(cat || true)"
[ -z "$raw" ] && exit 0

# Lấy command: ưu tiên jq nếu có, fallback grep thô.
if command -v jq >/dev/null 2>&1; then
  cmd="$(printf '%s' "$raw" | jq -r '.tool_input.command // ""')"
else
  cmd="$(printf '%s' "$raw" | grep -oE '"command"[[:space:]]*:[[:space:]]*"([^"]*)"' | sed -E 's/.*:[[:space:]]*"(.*)"/\1/' | head -n1)"
fi
[ -z "$cmd" ] && exit 0

lc="$(printf '%s' "$cmd" | tr '[:upper:]' '[:lower:]')"

block() {
  echo "BLOCKED by agent-toolbox: '$1' is in always_block (.agent/policy.yml)." >&2
  echo "This destructive command is not allowed via the agent. The user must run it manually if truly needed." >&2
  exit 2
}

echo "$lc" | grep -Eq 'git[[:space:]]+reset[[:space:]]+.*--hard'                 && block 'git reset --hard'
echo "$lc" | grep -Eq 'git[[:space:]]+clean[[:space:]]+-[a-z]*f'                 && block 'git clean -f'
echo "$lc" | grep -Eq 'git[[:space:]]+push[[:space:]]+.*(--force|-f|--force-with-lease)' && block 'git push --force'
echo "$lc" | grep -Eq 'rm[[:space:]]+-[a-z]*r[a-z]*f|rm[[:space:]]+-[a-z]*f[a-z]*r' && block 'rm -rf'

exit 0
