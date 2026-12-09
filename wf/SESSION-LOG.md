# SESSION-LOG — 進度（只列 open）

[INDEX](INDEX.md)｜等使用者的另記 [WAIT_USER](WAIT_USER.md)

**寫入時機**：
1. **開始**多步驟工作前先寫一行 open（不是做完才寫）；硬中斷時本檔才有「進行中」。
2. **每次 commit 後**更新或刪除該行。
3. 條目格式：`- [工作流] 一句 open 狀態 → 下一步 / 連結`；完成即刪，歷史交給 git log，決策落到 [workflows/decisions.md](workflows/decisions.md)。

> 膨脹就拆：過大就開 `session_logs/` 按工作流拆檔＋index（照 [STRUCTURE](STRUCTURE.md)）；記成日誌時照 [STRUCTURE 日誌寫法](STRUCTURE.md#日誌寫法)。

## 最新進度

- [feature-dev] 3D 呈現層 V0–V3 已收線（[done/V3](workflows/dispatch/handoffs/done/V3-integration.md)），已推送 origin main（`539376c`）→ 等使用者目視（WAIT_USER 3D 目視 8 項）後調鏡頭預設／HUD 說明行
- [planning] 現成輪子試作 1–3（AStar3D、NavigationServer2D 尋路對比、RVO 避讓對比）進行中，只寫 `.local/tmp/trials/` → 結果對照 [decisions](workflows/decisions.md) 判準，決定 sim 走 A 或 B；見 [研究主檔](workflows/planning/research/07-existing-wheels.md)
- [tidy] 2D 原型的 spec／plan／research 尚未移 `archive/`：契約檔（plan-contracts）仍被 conventions、handoffs/README、view3d 文件當現行契約引用，verify spec 仍被 wait-user/visual 的 open 目視項引用 → 3D 線收完、目視項清掉後再盤點入鏈、整批 `git mv` 並拿掉活文件裡的連結

## 各工作流 session-log

| 工作流 | session-log | open 摘要 |
|--------|-------------|----------|

