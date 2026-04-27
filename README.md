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
git clone https://github.com/<your-username>/claude-zh-statusline
cd claude-zh-statusline
bash setup.sh
```

重新開啟 Claude Code 生效。需求：Python 3，不需要 `jq`。

---

## 自動續跑（Auto-resume）

適用於長時間 `/loop` 任務。`statusline.sh` 每次回應後自動將 rate limit 狀態寫入 `~/.claude/rate_limit_state.json`。

在 `/loop` 任務每輪開頭加入以下指令：

```
每輪開始前先執行 rate limit 檢查：
  result=$(python3 ~/.claude/loop-guard.py)
  若結果以 LOW 開頭，取第三欄為 delay 秒數，
  呼叫 ScheduleWakeup(delaySeconds=<delay>)，
  輸出「⏸ 額度不足 X%，排定 Xh Xm 後喚醒」，停止本輪。
  若結果以 OK 開頭，繼續正常工作。
```

**loop-guard.py 輸出：**

| 狀況 | 輸出範例 | 說明 |
|------|----------|------|
| 正常 | `OK\t65` | 65% 剩餘，繼續 |
| 不足 | `LOW\t1\t14460\t4\t1` | 1% 剩餘，14460s 後喚醒（4h1m）|
| 錯誤 | `ERR\tstate file not found` | statusline 尚未執行過 |

ScheduleWakeup delay = `resets_at − now + 60s`，重置後 1 分鐘恢復工作。

自訂閾值（預設 2%）：

```bash
python3 ~/.claude/loop-guard.py 5   # 5% 以下才暫停
```

---

## 檔案說明

| 檔案 | 用途 |
|------|------|
| `statusline.sh` | 主狀態列腳本，同時寫入 `~/.claude/rate_limit_state.json` |
| `loop-guard.py` | 在 `/loop` 任務中讀取 rate limit 狀態 |
| `setup.sh` | 安裝腳本，複製檔案並更新 `settings.json` |
