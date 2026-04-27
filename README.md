# claude-zh-statusline

Claude Code 中文狀態列 + 自動續跑機制。

**狀態列格式：**
```
Claude Sonnet 4.6 (200K context) · 專案 my-project ↘ main · 已跑 1時19分 · ● 記憶剩 88% · ● 5h剩 79%（2時43分後重置） · ◐ 7d剩 47%（14時53分後重置）
```

**顏色規則：**
- 模型：Opus 洋紅 / Sonnet 青色 / Haiku 亮綠
- 額度：`●` ≥50% 綠 / `◐` 25–49% 黃 / `▲` <25% 粗體紅

---

## 安裝

```bash
git clone https://github.com/<your-username>/claude-zh-statusline-autorun
cd claude-zh-statusline
bash setup.sh
```

重新開啟 Claude Code 生效。需求：Python 3，不需要 `jq`。

---

## 自動續跑（永久生效，不需 /loop）

`setup.sh` 會在 `settings.json` 安裝一個 `PreToolUse` hook。  
**效果：任何 Claude session、任何任務，只要 5h 額度低於 2%，Claude 就會自動暫停並排定重置後續跑。**

### 運作原理

```
每次 Claude 使用工具前
  → hook 執行 loop-guard.py
  → 額度正常（≥2%）：靜默，不消耗 token
  → 額度不足（<2%）：注入警告訊息進 Claude context
       Claude 讀到警告 → 呼叫 ScheduleWakeup(delay = resets_at - now + 60s)
       → 精確在重置後 1 分鐘自動喚醒繼續工作
```

### 手動使用 loop-guard.py

```bash
python3 ~/.claude/loop-guard.py        # 預設閾值 2%
python3 ~/.claude/loop-guard.py 5      # 自訂閾值 5%
```

輸出格式：

| 狀況 | 輸出範例 | 說明 |
|------|----------|------|
| 正常 | `OK\t65` | 65% 剩餘，繼續 |
| 不足 | `LOW\t1\t14460\t4\t1` | 1% 剩餘，14460s 後喚醒（4h1m）|
| 錯誤 | `ERR\tstate file not found` | statusline 尚未執行過 |

---

## 檔案說明

| 檔案 | 用途 |
|------|------|
| `statusline.sh` | 主狀態列腳本，同時寫入 `~/.claude/rate_limit_state.json` |
| `loop-guard.py` | 讀取 rate limit 狀態，輸出 OK / LOW |
| `setup.sh` | 一鍵安裝：複製檔案、設定 statusLine、安裝 PreToolUse hook |
