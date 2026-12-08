# INDEX — mecha-battle 專案地圖

mecha-battle = **用 Godot 製作的 2D 即時戰略遊戲（可暫停）：2D 網格地圖、45 度角俯視，一堆機甲在地圖上作戰；類似超級機器人大戰但為即時制，類似英雄連、戰鎚 40k 靈魂風暴；美術素材先用佔位符或程式生成（簡單 SVG 或圖塊）**。本檔只描述**頂層**：每列一句話＋連結；目錄內部複雜就放它自己的 README / INDEX。

## Repo 佈局

| 路徑 | 內容 |
|------|------|
| （遊戲原始碼目錄）| 待定（技術選型後補）：Godot 專案（`project.godot`）尚未建立，建立後補這列並更新 [code-map](workflows/common/code-map.md) |
| `Godot_v4.7.2-stable_win64.exe`、`Godot_v4.7.2-stable_win64_console.exe` | 專案根的 Godot 4.7.2 執行檔（使用者放置）|
| `AGENTS.md`、`CLAUDE.md` | 專案根：agent 入口（薄路由器）與 Claude Code 轉址檔 |
| `wf/` | 工作流文件全收在這（非侵入式佈局）；本檔即 `wf/INDEX.md` |
| `wf/workflows/` | 工作流（派發見 [WORKFLOWS.md](WORKFLOWS.md)；共享區 [workflows/common/](workflows/common/README.md)）|
| `.claude/commands/` | slash 指令適配層（可選）。Claude Code 為例：只讀專案根的這層，非侵入式佈局也留在根；沒有 slash 機制的工具忽略本目錄，直接跑 `wf/tools/wf-lint.sh` |
| `wf/tools/` | kernel 工具：`wf-lint.sh`（檢查）、`tabledb.py`（資料檔 CRUD／連結）、`find_big_lists.py`、`fix_moved_links.py`；資料檔契約見 [workflows/common/data-files.md](workflows/common/data-files.md) |
| `inbox/`（專案根）| agent 之間的信件收件匣：頂層＝未處理、`done/`＝已處理；使用方式 [workflows/inbox/](workflows/inbox/README.md) |
| `tools/`（專案根）| inbox 腳本（multi-agent 包）：`inbox_send.sh`（原子投遞一封信）、`inbox_read.sh`（唯讀列出未處理的信）；升級五通道後另加 `inbox_mail.sh`、`inbox_poll.sh`、`inbox_team.sh`、`notify_watch.sh`、`test_inbox.sh` |
<!-- wf-insert:INDEX -->

## 頂層文件

| 檔案 | 角色 |
|------|------|
| [WORKFLOWS.md](WORKFLOWS.md) | 派發器：意圖 → 工作流入口 |
| [STRUCTURE.md](STRUCTURE.md) | 結構整理參考（被動）：分層、膨脹即拆、四級成長、archive、工作流形式 |
| [SESSION-LOG.md](SESSION-LOG.md) | 我的 open 進度 |
| [WAIT_USER.md](WAIT_USER.md) | 等使用者親自做 / 驗證的事 |
