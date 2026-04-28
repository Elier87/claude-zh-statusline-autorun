#!/usr/bin/env bash
# ~/.claude/statusline-zh.sh — Chinese status line, jq-free (uses python3)
# Colors: model tier (opus/sonnet/haiku) + dynamic % indicators with symbols

input=$(cat)

python3 - "$input" <<'PYEOF'
import sys, json, os, subprocess, time

try:
    data = json.loads(sys.argv[1]) if len(sys.argv) > 1 else {}
except Exception:
    data = {}

def g(obj, *keys, default=""):
    for k in keys:
        if isinstance(obj, dict) and k in obj:
            obj = obj[k]
        else:
            return default
    return obj if obj is not None else default

# ── ANSI ────────────────────────────────────────────────────────────────────
R   = "\033[0m"
BLD = "\033[1m"

# % status colors + symbols
GRN = "\033[32m";  SYM_OK   = "●"   # ≥50%
YLW = "\033[33m";  SYM_WARN = "◐"   # 25–49%
RED = "\033[31m";  SYM_CRIT = "▲"   # <25%  (bold red)

# Model tier colors (deep → light by token cost)
M_OPUS   = "\033[35m"    # magenta   — deepest / most capable
M_SONNET = "\033[36m"    # cyan      — mid-tier
M_HAIKU  = "\033[92m"    # light green — fastest / lightest

def model_color(name: str) -> str:
    n = name.lower()
    if "opus"   in n: return M_OPUS
    if "sonnet" in n: return M_SONNET
    if "haiku"  in n: return M_HAIKU
    return ""

def colorize_pct(pct, text: str) -> str:
    try:
        p = float(pct)
    except (TypeError, ValueError):
        return text
    if p >= 50:
        return f"{GRN}{SYM_OK} {text}{R}"
    elif p >= 25:
        return f"{YLW}{SYM_WARN} {text}{R}"
    else:
        return f"{BLD}{RED}{SYM_CRIT} {text}{R}"

def countdown(epoch) -> str:
    diff = max(0, int(epoch) - int(time.time()))
    if diff == 0:
        return "已重置"
    h, rem = divmod(diff, 3600)
    m = rem // 60
    return f"{h}時{m}分" if h > 0 else f"{m}分"

# ── 0. Current account nickname ─────────────────────────────────────────────
part0 = ""
try:
    cred_path = os.path.expanduser("~/.claude/.credentials.json")
    profiles_dir = os.path.expanduser("~/.claude/profiles")
    with open(cred_path) as f:
        current_token = json.load(f).get("claudeAiOauth", {}).get("accessToken", "")
    if current_token and os.path.isdir(profiles_dir):
        for fname in os.listdir(profiles_dir):
            if not fname.endswith(".json"):
                continue
            with open(os.path.join(profiles_dir, fname)) as f:
                token = json.load(f).get("claudeAiOauth", {}).get("accessToken", "")
            if token == current_token:
                part0 = f"\033[33m{fname[:-5]}{R}"
                break
except Exception:
    pass

# ── 1. Model + context size ─────────────────────────────────────────────────
model   = g(data, "model", "display_name", default="Claude")
ctx_raw = g(data, "context_window", "context_window_size", default=0)
try:
    ctx_raw = int(ctx_raw)
except:
    ctx_raw = 0

if ctx_raw >= 1_000_000:
    ctx_label = f"{ctx_raw // 1_000_000}M"
elif ctx_raw >= 1_000:
    ctx_label = f"{ctx_raw // 1_000}K"
else:
    ctx_label = ""

mc = model_color(model)
model_str = f"{mc}{BLD}{model}{R}" if mc else f"{BLD}{model}{R}"
part1 = f"{model_str} ({ctx_label} context)" if ctx_label else model_str

# ── 2. Project + git branch ─────────────────────────────────────────────────
project_dir  = g(data, "workspace", "project_dir") or g(data, "workspace", "current_dir", default="")
project_name = os.path.basename(project_dir.rstrip("/")) if project_dir else ""

branch = ""
if project_dir and os.path.isdir(project_dir):
    try:
        env = {**os.environ, "GIT_OPTIONAL_LOCKS": "0"}
        r = subprocess.run(
            ["git", "-C", project_dir, "symbolic-ref", "--short", "HEAD"],
            capture_output=True, text=True, timeout=2, env=env
        )
        branch = r.stdout.strip()
    except Exception:
        pass

part2 = f"專案 {project_name} ↘ {branch}" if branch else f"專案 {project_name}"

# ── 3. Elapsed time ─────────────────────────────────────────────────────────
part3 = ""
transcript = g(data, "transcript_path", default="")
if transcript and os.path.isfile(transcript):
    try:
        stat = os.stat(transcript)
        birth = getattr(stat, "st_birthtime", None) or stat.st_mtime
        elapsed = max(0, int(time.time() - birth))
        h, rem = divmod(elapsed, 3600)
        m = rem // 60
        part3 = f"已跑 {h}時{m}分" if h > 0 else f"已跑 {m}分"
    except Exception:
        pass

# ── 4. Context remaining ─────────────────────────────────────────────────────
part4 = ""
remaining = g(data, "context_window", "remaining_percentage", default="")
if remaining != "":
    try:
        pct = round(float(remaining))
        part4 = colorize_pct(pct, f"記憶剩 {pct}%")
    except Exception:
        pass

# ── 5. 5-hour rate limit ─────────────────────────────────────────────────────
STATE_FILE = os.path.expanduser("~/.claude/rate_limit_state.json")
part5 = ""
five_used  = g(data, "rate_limits", "five_hour", "used_percentage", default="")
five_reset = g(data, "rate_limits", "five_hour", "resets_at",       default="")
if five_used != "":
    try:
        five_rem = round(100 - float(five_used))
        label = f"5h剩 {five_rem}%"
        if five_reset != "":
            label += f"（{countdown(five_reset)}後重置）"
        part5 = colorize_pct(five_rem, label)
    except Exception:
        pass

# ── 6. 7-day rate limit ──────────────────────────────────────────────────────
part6 = ""
week_used  = g(data, "rate_limits", "seven_day", "used_percentage", default="")
week_reset = g(data, "rate_limits", "seven_day", "resets_at",       default="")
if week_used != "":
    try:
        week_rem = round(100 - float(week_used))
        label = f"7d剩 {week_rem}%"
        if week_reset != "":
            label += f"（{countdown(week_reset)}後重置）"
        part6 = colorize_pct(week_rem, label)
    except Exception:
        pass

# ── Write rate limit state for loop access ───────────────────────────────────
try:
    state = {
        "updated_at": int(time.time()),
        "five_hour": {
            "remaining_pct": round(100 - float(five_used)) if five_used != "" else None,
            "resets_at":     int(five_reset)               if five_reset != "" else None,
        },
        "seven_day": {
            "remaining_pct": round(100 - float(week_used)) if week_used != "" else None,
            "resets_at":     int(week_reset)               if week_reset != "" else None,
        },
    }
    with open(STATE_FILE, "w") as f:
        json.dump(state, f)
except Exception:
    pass

parts = [p for p in [part0, part1, part2, part3, part4, part5, part6] if p]
print(" · ".join(parts), end="")
PYEOF
