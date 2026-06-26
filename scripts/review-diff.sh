#!/usr/bin/env bash
# Hiển thị thay đổi hiện tại của working tree. Read-only.
set -u

if [ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" != "true" ]; then
  echo "Not inside a git work tree. Nothing to review."
  exit 0
fi

echo "Git status:";   git status --short
echo; echo "Diff stat:"; git diff --stat
echo; echo "Diff:";      git diff
