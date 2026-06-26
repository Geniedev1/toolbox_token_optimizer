#!/usr/bin/env bash
# Wrapper git chặn lệnh phá hủy (always_block). Dùng: ./safe-git.sh status
# Lưu ý: enforcement thật nên đặt ở PreToolUse hook (guard-bash.sh).
set -u

joined="$(printf '%s ' "$@" | tr '[:upper:]' '[:lower:]')"

deny() { echo "BLOCKED: $1 bị chặn." >&2; exit 1; }

echo "$joined" | grep -Eq 'reset[[:space:]]+.*--hard'          && deny 'git reset --hard'
echo "$joined" | grep -Eq 'clean[[:space:]]+-[a-z]*f'          && deny 'git clean -f'
echo "$joined" | grep -Eq 'push[[:space:]]+.*(--force|-f)\b'   && deny 'git push --force'

exec git "$@"
