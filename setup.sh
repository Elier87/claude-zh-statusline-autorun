#!/usr/bin/env bash
# setup.sh — 安裝 Claude Code 中文狀態列 + 自動續跑機制
set -e

CLAUDE_DIR="$HOME/.claude"
SETTINGS="$CLAUDE_DIR/settings.json"

echo "==> 複製腳本..."
cp statusline.sh  "$CLAUDE_DIR/statusline.sh"
cp loop-guard.py  "$CLAUDE_DIR/loop-guard.py"
chmod +x "$CLAUDE_DIR/statusline.sh"

echo "==> 安裝 claude-switch..."
mkdir -p "$HOME/.local/bin"
cp claude-switch "$HOME/.local/bin/claude-switch"
chmod +x "$HOME/.local/bin/claude-switch"
if ! echo "$PATH" | grep -q "$HOME/.local/bin"; then
  echo "  ⚠️  請確認 ~/.local/bin 已在 PATH 中（如尚未加入，請在 ~/.bashrc 加上：export PATH=\"\$HOME/.local/bin:\$PATH\"）"
fi

echo "==> 更新 settings.json..."
python3 - "$SETTINGS" <<'PYEOF'
import json, sys, os

path = sys.argv[1]

if os.path.exists(path):
    with open(path) as f:
        cfg = json.load(f)
else:
    cfg = {}

# 1. statusLine
cfg["statusLine"] = {
    "type": "command",
    "command": f"bash \"{os.path.expanduser('~/.claude/statusline.sh')}\""
}

# 2. PreToolUse hook — 注入 rate limit 警告，讓 Claude 自動呼叫 ScheduleWakeup
hook_cmd = (
    "python3 ~/.claude/loop-guard.py | grep -q '^LOW' && "
    "echo '⚠️ RATE LIMIT: 5h 額度不足 2%，請立即呼叫 ScheduleWakeup 暫停工作，"
    "delay = resets_at - now + 60（秒），重置後自動續跑' || true"
)

new_hook = {"type": "command", "command": hook_cmd, "timeout": 5}

hooks = cfg.setdefault("hooks", {})
pre = hooks.setdefault("PreToolUse", [])

# 檢查是否已安裝（避免重複）
already = any(
    any(h.get("command", "").startswith("python3 ~/.claude/loop-guard.py")
        for h in group.get("hooks", []))
    for group in pre
)
if not already:
    pre.append({"hooks": [new_hook]})

with open(path, "w") as f:
    json.dump(cfg, f, indent=2, ensure_ascii=False)

print("  settings.json updated")
PYEOF

echo ""
echo "Done. Restart Claude Code to activate:"
echo "  - Chinese statusline with model colors + quota symbols"
echo "  - Auto-resume hook: Claude will call ScheduleWakeup when 5h quota < 2%"
echo "  - claude-switch: multi-account switcher (save / use / list / delete / rename)"