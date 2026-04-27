"""
loop-guard.py — 在 /loop 每輪開頭執行，自動偵測 5h 額度不足並暫停續跑。

輸出格式（tab 分隔）：
    OK\t<pct>                          額度正常，繼續工作
    LOW\t<pct>\t<delay>\t<h>\t<m>     額度不足，用 delay 呼叫 ScheduleWakeup
    ERR\t<message>                     state file 不存在或解析失敗

用法（在 /loop 任務每輪開頭）：
    result=$(python3 ~/.claude/loop-guard.py)        # 預設閾值 2%
    result=$(python3 ~/.claude/loop-guard.py 5)      # 自訂閾值 5%
"""

import json, time, os, sys

STATE = os.path.expanduser("~/.claude/rate_limit_state.json")
THRESHOLD = int(sys.argv[1]) if len(sys.argv) > 1 else 2

try:
    with open(STATE) as f:
        s = json.load(f)
    five = s["five_hour"]
    pct, resets_at = five["remaining_pct"], five["resets_at"]
    if pct is not None and pct < THRESHOLD and resets_at:
        delay = resets_at - int(time.time()) + 60   # 重置後 +1 分鐘
        h, rem = divmod(delay, 3600)
        print(f"LOW\t{pct}\t{delay}\t{h}\t{rem // 60}")
    else:
        print(f"OK\t{pct if pct is not None else 'N/A'}")
except FileNotFoundError:
    print("ERR\tstate file not found — statusline not yet run")
except Exception as e:
    print(f"ERR\t{e}")
