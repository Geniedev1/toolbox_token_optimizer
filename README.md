# agent-toolbox

Bộ "toolbox cho agent": user clone repo này về, bảo Codex/Claude đọc
[`AGENT_ENTRYPOINT.md`](AGENT_ENTRYPOINT.md), agent sẽ tự setup `.agent/`, `AGENTS.md`,
`tools.yml` và các script check/review/context vào project thật. Về sau user chỉ cần
prompt task bình thường.

## Dùng nhanh

```powershell
# 1. Clone toolbox (1 lần)
git clone https://github.com/your-name/agent-toolbox.git D:\tools\agent-toolbox

# 2. Mở project thật của bạn
cd D:\path\to\your-project

# 3. Bảo agent setup
#    "Đọc D:\tools\agent-toolbox\AGENT_ENTRYPOINT.md và setup toolbox cho project này,
#     preset java-spring, không sửa source nghiệp vụ, không commit."
```

Hoặc chạy bootstrap trực tiếp:

```powershell
& D:\tools\agent-toolbox\scripts\bootstrap.ps1 -Preset java-spring -ProjectPath .
```

## Cấu trúc

```text
agent-toolbox/
├── AGENT_ENTRYPOINT.md     # manual cho agent (đọc đầu tiên)
├── templates/              # AGENTS.md / CLAUDE.md / .repomixignore
├── tools/
│   ├── tools.yml           # registry tool cho agent chọn
│   ├── policy.yml          # quyền (ý định)
│   └── presets/            # generic / java-spring / node
├── scripts/                # bootstrap(.ps1/.sh), doctor, pack-context, agent-check,
│                           #   review-diff, safe-git, guard-bash (hook) — cả PS lẫn sh
└── docs/                   # tool-selection, safety-rules, workflow
```

Trên macOS/Linux dùng bản `.sh`:

```bash
bash /path/to/agent-toolbox/scripts/bootstrap.sh -p java-spring -d .
```

## Lưu ý quan trọng

- `tools.yml` / `policy.yml` là **hướng dẫn**; hàng rào cứng là `.claude/settings.json`
  (permissions + PreToolUse hook `guard-bash`) — bootstrap **tự sinh**. Xem
  [docs/safety-rules.md](docs/safety-rules.md).
- Guard chặn cứng (exit 2): `git reset --hard`, `git clean -f`, `git push --force`,
  `rm -rf`, `Remove-Item -Recurse -Force`.
- Bootstrap **không overwrite** `AGENTS.md`/`CLAUDE.md`/`.claude/settings.json` đã có:
  nó backup `.bak` rồi để agent merge.
- `pack-context` **pin version repomix** để hành vi ổn định.
- Hỗ trợ cả Windows (`.ps1`) lẫn macOS/Linux (`.sh`).

## Trạng thái

MVP+ : Phase 1–4 của `plan.md`, **cộng** enforcement cứng (`.claude/settings.json` +
hook guard) và cross-platform (`bootstrap.sh`). Chưa có: MCP server, GUI, npm package
global. Xem `plan.md` cho roadmap.
