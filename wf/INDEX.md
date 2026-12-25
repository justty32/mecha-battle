# INDEX — mecha-battle 專案地圖

mecha-battle = **用 Godot 4.7.2（GDScript）製作的 2D 即時戰略遊戲（可暫停）：3D 呈現（3D 視圖為預設；2D 正方格斜俯視保留為除錯視圖，軸對齊、可調仰角）；方格只用於擺放建築等物件與判定位置，機甲以連續座標自由移動，一堆機甲在地圖上作戰；類似超級機器人大戰但為即時制，類似英雄連、戰鎚 40k 靈魂風暴；佔位圖＝程式繪製的幾何**。本檔只描述**頂層**：每列一句話＋連結；目錄內部複雜就放它自己的 README / INDEX。

## Repo 佈局

| 路徑 | 內容 |
|------|------|
| `game/` | Godot 專案根（`res://`）：`data/`、`sim/`、`app/`、`view/`、`view3d/`、`tests/`、`tools/`；領域見 [code-map](workflows/common/code-map.md) |
| `dev/` | 啟動與驗證包裝腳本。Linux：`godot.sh`（唯一 Godot 入口）、`verify.sh`、`check.sh`（硬規則與基準軌跡）、`snapshot.sh`、`snapshot3d.sh`（虛擬螢幕出 3D 圖）、`play.sh`；Windows：`godot.ps1`（唯一 Godot 入口）、`verify.ps1`、`snapshot.ps1`、`snapshot3d.ps1`、`audit-outside.ps1`、`wf-lint.sh`（用真的 Python 跑 wf-lint）、`play.cmd`（3D）、`play2d.cmd`、`play-space.cmd`、`play-sea.cmd`、`play-squads.cmd`、`editor.cmd` |
| `aos-notes/` | 要寄給 `repo-aos/main` 的東西；[dispatch/](../aos-notes/dispatch/README.md)＝派工帳自動補輪數、token、帳號 |
| `.local/` | 不進 git：Godot 使用者資料、驗證 log、快照、暫存 |
| `.gitignore` | 排除 `.local/`、`.godot/`、執行檔等 |
| `Godot_v4.7.2-stable_win64.exe`、`Godot_v4.7.2-stable_win64_console.exe` | 專案根的 Godot 4.7.2 執行檔（使用者放置，只有 Windows 那台要）|
| `AGENTS.md`、`CLAUDE.md` | 專案根：agent 入口（薄路由器）與 Claude Code 轉址檔 |
| `wf/` | 工作流文件全收在這（非侵入式佈局）；本檔即 `wf/INDEX.md` |
| `wf/world/` | 世界觀設定集（使用者原文，初稿）：[入口](world/README.md) |
| `wf/workflows/` | 工作流（派發見 [WORKFLOWS.md](WORKFLOWS.md)；共享區 [workflows/common/](workflows/common/README.md)）|
| `.claude/commands/` | slash 指令適配層（可選）。Claude Code 為例：只讀專案根的這層，非侵入式佈局也留在根；沒有 slash 機制的工具忽略本目錄，直接跑 `bash dev/wf-lint.sh`（包 `wf/tools/wf-lint.sh`，見 [gotchas](workflows/common/gotchas.md)）|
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
