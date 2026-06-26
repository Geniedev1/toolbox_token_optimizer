#!/usr/bin/env bash
# Cài agent-toolbox vào một project (macOS/Linux). An toàn: backup trước khi merge.
# Dùng: ./bootstrap.sh [-p preset] [-d project_path]
set -euo pipefail

PRESET=""
PROJECT="."
while [ $# -gt 0 ]; do
  case "$1" in
    -p|--preset)  PRESET="$2"; shift 2 ;;
    -d|--project) PROJECT="$2"; shift 2 ;;
    *) echo "Unknown arg: $1" >&2; exit 1 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLBOX_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$PROJECT" && pwd)"

if [ "$PROJECT" = "$TOOLBOX_ROOT" ]; then
  echo "ProjectPath trùng với toolbox. Mở project thật rồi chạy lại." >&2
  exit 1
fi

echo "Toolbox : $TOOLBOX_ROOT"
echo "Project : $PROJECT"

# --- Detect preset ---
detect_preset() {
  if [ -f "$PROJECT/pom.xml" ] || [ -f "$PROJECT/build.gradle" ]; then echo "java-spring"; return; fi
  if [ -f "$PROJECT/package.json" ]; then echo "node"; return; fi
  echo "generic"
}
if [ -z "$PRESET" ]; then PRESET="$(detect_preset)"; echo "Auto-detected preset: $PRESET";
else echo "Using preset: $PRESET"; fi

PRESET_FILE="$TOOLBOX_ROOT/tools/presets/$PRESET.yml"
[ -f "$PRESET_FILE" ] || { echo "Preset '$PRESET' không tồn tại ($PRESET_FILE)." >&2; exit 1; }

# --- Tạo .agent/ ---
AGENT_DIR="$PROJECT/.agent"
mkdir -p "$AGENT_DIR/scripts" "$AGENT_DIR/context"

cp "$TOOLBOX_ROOT/tools/tools.yml"  "$AGENT_DIR/tools.yml"
cp "$TOOLBOX_ROOT/tools/policy.yml" "$AGENT_DIR/policy.yml"
cp "$PRESET_FILE" "$AGENT_DIR/preset.yml"
echo "Copied tools.yml, policy.yml, preset.yml (-> $PRESET)"

for s in doctor pack-context agent-check review-diff safe-git guard-bash; do
  cp "$SCRIPT_DIR/$s.sh" "$AGENT_DIR/scripts/$s.sh"
  chmod +x "$AGENT_DIR/scripts/$s.sh"
done
echo "Copied scripts -> .agent/scripts/"

# --- Helper backup-then-write ---
AGENTS_CREATED=0
ensure_file() { # template dest label  -> sets RET=created|exists
  local tpl="$1" dest="$2" label="$3"
  if [ -e "$dest" ]; then
    cp "$dest" "$dest.bak"
    echo "[merge] $label đã tồn tại -> backup: $dest.bak (KHÔNG overwrite)"
    RET="exists"
  else
    cp "$tpl" "$dest"; echo "[new]   tạo $label"; RET="created"
  fi
}

ensure_file "$TOOLBOX_ROOT/templates/AGENTS.md.template"     "$PROJECT/AGENTS.md"      "AGENTS.md"
[ "$RET" = "created" ] && AGENTS_CREATED=1
ensure_file "$TOOLBOX_ROOT/templates/CLAUDE.md.template"     "$PROJECT/CLAUDE.md"      "CLAUDE.md"
ensure_file "$TOOLBOX_ROOT/templates/repomixignore.template" "$PROJECT/.repomixignore" ".repomixignore"

# --- Chèn preset rules vào AGENTS.md (chỉ khi mới tạo) ---
if [ "$AGENTS_CREATED" = "1" ]; then
  RULES="$(grep -E '^\s*-\s+"' "$PRESET_FILE" | sed -E 's/^\s*-\s+"(.*)"\s*$/- \1/')"
  if [ -n "$RULES" ]; then
    BLOCK="$(printf '<!-- PRESET-RULES:START -->\n## Preset rules (%s)\n\n%s\n\n<!-- PRESET-RULES:END -->' "$PRESET" "$RULES")"
    # Thay block giữa 2 marker bằng awk (an toàn với ký tự đặc biệt).
    awk -v blk="$BLOCK" '
      /<!-- PRESET-RULES:START -->/ {print blk; skip=1; next}
      /<!-- PRESET-RULES:END -->/   {skip=0; next}
      skip!=1 {print}
    ' "$PROJECT/AGENTS.md" > "$PROJECT/AGENTS.md.tmp" && mv "$PROJECT/AGENTS.md.tmp" "$PROJECT/AGENTS.md"
    echo "Injected $PRESET rules into AGENTS.md"
  fi
fi

# --- Cài .claude/settings.json (enforcement cứng) ---
mkdir -p "$PROJECT/.claude"
SETTINGS="$PROJECT/.claude/settings.json"
GUARD_CMD="bash .agent/scripts/guard-bash.sh"
if [ -e "$SETTINGS" ]; then
  cp "$SETTINGS" "$SETTINGS.bak"
  echo "[merge] .claude/settings.json đã tồn tại -> backup: $SETTINGS.bak (KHÔNG overwrite)"
  echo "        Agent nên merge permissions.ask + hooks.PreToolUse từ template."
else
  sed "s#__GUARD_COMMAND__#$GUARD_CMD#" \
    "$TOOLBOX_ROOT/templates/claude-settings.json.template" > "$SETTINGS"
  echo "[new]   tạo .claude/settings.json (permissions.ask + PreToolUse guard)"
fi

# --- doctor ---
echo; echo "--- doctor ---"
bash "$AGENT_DIR/scripts/doctor.sh"

echo; echo "Bootstrap done. Preset = $PRESET"
echo "Xem lại AGENTS.md (và *.bak nếu có merge) trước khi làm task."
