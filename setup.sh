#!/usr/bin/env bash
# setup.sh — 安裝 Claude Code 中文狀態列 + 自動續跑機制
set -e

CLAUDE_DIR="$HOME/.claude"
SETTINGS="$CLAUDE_DIR/settings.json"

echo "==> 複製腳本..."
cp statusline.sh  "$CLAUDE_DIR/statusline.sh"
cp loop-guard.py  "$CLAUDE_DIR/loop-guard.py"
chmod +x "$CLAUDE_DIR/statusline.sh"

echo "==> 更新 settings.json..."
python3 - "$SETTINGS" <<'PYEOF'
import json, sys, os

path = sys.argv[1]

if os.path.exists(path):
    with open(path) as f:
        cfg = json.load(f)
else:
    cfg = {}

cfg["statusLine"] = {
    "type": "command",
    "command": f"bash \"{os.path.expanduser('~/.claude/statusline.sh')}\""
}

with open(path, "w") as f:
    json.dump(cfg, f, indent=2, ensure_ascii=False)

print("  settings.json updated")
PYEOF

echo ""
echo "Done. Restart Claude Code to see the statusline."
echo ""
echo "Auto-resume usage (paste at the top of each /loop iteration):"
echo '  result=$(python3 ~/.claude/loop-guard.py)'
echo '  # LOW → read delay field, call ScheduleWakeup(delaySeconds=<delay>)'
echo '  # OK  → continue working'
