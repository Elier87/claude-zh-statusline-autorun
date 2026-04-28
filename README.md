# claude-tools

Claude Code 實用工具包，一鍵安裝，逐步擴充。

```bash
git clone https://github.com/<your-username>/claude-tools
cd claude-tools
bash setup.sh
```

需求：Python 3，不需要 `jq`。

---

## 工具一覽

| 工具 | 說明 |
|------|------|
| [中文狀態列](#1-中文狀態列) | 顯示模型、專案、額度等資訊 |
| [自動續跑](#2-自動續跑) | 額度不足時自動暫停並排定喚醒 |
| [多帳號切換](#3-多帳號切換claude-switch) | 用暱稱快速切換 Claude 帳號 |

---

## 1. 中文狀態列

狀態列即時顯示模型名稱、專案、git 分支、執行時間、記憶體與額度剩餘：

```
Claude Sonnet 4.6 (200K context) · 專案 my-project ↘ main · 已跑 1時19分 · ● 記憶剩 88% · ● 5h剩 79%（2時43分後重置） · ◐ 7d剩 47%（14時53分後重置）
```

**顏色規則：**
- 模型：Opus 洋紅 / Sonnet 青色 / Haiku 亮綠
- 額度：`●` ≥50% 綠 / `◐` 25–49% 黃 / `▲` <25% 粗體紅

---

## 2. 自動續跑

`setup.sh` 在 `settings.json` 安裝 `PreToolUse` hook。  
**效果：任何 session、任何任務，只要 5h 額度低於 2%，Claude 自動暫停並排定重置後續跑。**

```
每次 Claude 使用工具前
  → hook 執行 loop-guard.py
  → 額度正常（≥2%）：靜默，不消耗 token
  → 額度不足（<2%）：注入警告進 context
       Claude 呼叫 ScheduleWakeup(delay = resets_at - now + 60s)
       → 精確在重置後 1 分鐘自動喚醒
```

手動檢查：

```bash
python3 ~/.claude/loop-guard.py        # 預設閾值 2%
python3 ~/.claude/loop-guard.py 5      # 自訂閾值 5%
```

| 狀況 | 輸出範例 | 說明 |
|------|----------|------|
| 正常 | `OK\t65` | 65% 剩餘，繼續 |
| 不足 | `LOW\t1\t14460\t4\t1` | 1% 剩餘，14460s 後喚醒 |
| 錯誤 | `ERR\tstate file not found` | statusline 尚未執行過 |

---

## 3. 多帳號切換（claude-switch）

`setup.sh` 將 `claude-switch` 安裝到 `~/.local/bin/`，支援暱稱管理多個帳號：

```bash
claude-switch save max          # 儲存目前帳號，暱稱 max
claude-switch use max           # 切換到 max
claude-switch list              # 列出所有帳號
claude-switch rename max claude-max   # 重新命名
claude-switch delete old-name   # 刪除帳號
```

帳號資料儲存於 `~/.claude/profiles/<暱稱>.json`。

---

## 檔案說明

| 檔案 | 用途 |
|------|------|
| `statusline.sh` | 狀態列腳本，同時寫入 `~/.claude/rate_limit_state.json` |
| `loop-guard.py` | 讀取 rate limit 狀態，輸出 OK / LOW |
| `claude-switch` | 多帳號切換工具 |
| `setup.sh` | 一鍵安裝所有工具 |
