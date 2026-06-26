# Safety rules & enforcement

## Hai lớp khác nhau — đừng nhầm

1. **Guidance (mềm)** — `AGENTS.md`, `.agent/tools.yml`, `.agent/policy.yml`.
   Agent *đọc và tự nguyện tuân theo*. Không có gì chặn nếu agent quên.
2. **Enforcement (cứng)** — `.claude/settings.json` (permissions + hooks).
   Claude Code *thực thi*, chặn lệnh trước khi chạy. Đây mới là hàng rào thật.

`policy.yml` mô tả *ý định*; muốn nó có răng thì map sang lớp 2.

## Map policy.yml -> Claude Code

### a) `ask_first` -> permissions (hỏi trước)
Trong `.claude/settings.json`:

```jsonc
{
  "permissions": {
    "ask": [
      "Bash(git commit:*)",
      "Bash(git push:*)",
      "Bash(npm install -g:*)"
    ]
  }
}
```

### b) `always_block` -> PreToolUse hook (chặn cứng) — ĐÃ TỰ ĐỘNG
Bootstrap **tự sinh** `.claude/settings.json` với một PreToolUse hook trỏ tới
`.agent/scripts/guard-bash.ps1` (Windows) hoặc `guard-bash.sh` (macOS/Linux).
Hook chạy trước mỗi Bash tool call; nếu lệnh khớp pattern phá hủy -> exit 2 ->
Claude Code CHẶN tool call và đưa lý do cho model.

```jsonc
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command",
            "command": "powershell -NoProfile -ExecutionPolicy Bypass -File .agent/scripts/guard-bash.ps1" }
        ]
      }
    ]
  }
}
```

Guard hiện chặn: `git reset --hard`, `git clean -f`, `git push --force`,
`rm -rf`, `Remove-Item -Recurse -Force`. Muốn thêm/bớt: sửa mảng `$blocked`
trong `guard-bash.ps1` (và pattern tương ứng trong `guard-bash.sh`).

> Lưu ý: nếu project đã có sẵn `.claude/settings.json`, bootstrap KHÔNG overwrite —
> nó backup `.bak` và để agent merge `permissions.ask` + `hooks.PreToolUse` vào.
> `safe-git.ps1`/`safe-git.sh` vẫn còn như wrapper thủ công cho ai gọi git ngoài hook.

## Lằn ranh đỏ (luôn từ chối)
- `git reset --hard`, `git clean -f`, `git push --force`
- `rm -rf` / `Remove-Item -Recurse -Force` ở phạm vi rộng
- Commit/push secret, sửa migration/CI/security mà không có xác nhận của user
