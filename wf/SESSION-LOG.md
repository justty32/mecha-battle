# SESSION-LOG — 進度（只列 open）

[INDEX](INDEX.md)｜等使用者的另記 [WAIT_USER](WAIT_USER.md)

**寫入時機**：
1. **開始**多步驟工作前先寫一行 open（不是做完才寫）；硬中斷時本檔才有「進行中」。
2. **每次 commit 後**更新或刪除該行。
3. 條目格式：`- [工作流] 一句 open 狀態 → 下一步 / 連結`；完成即刪，歷史交給 git log，決策落到 [workflows/decisions.md](workflows/decisions.md)。

> 膨脹就拆：過大就開 `session_logs/` 按工作流拆檔＋index（照 [STRUCTURE](STRUCTURE.md)）；記成日誌時照 [STRUCTURE 日誌寫法](STRUCTURE.md#日誌寫法)。

## 最新進度

- [planning] 3D 呈現層動工計畫與交接書已寫完、未啟動 → 下一步＝實作領導照 [計畫](workflows/planning/plans/2026-12-08-view3d-plan.md)「步驟 / 驗證」啟動 V0（[交接書](workflows/dispatch/handoffs/V0-foundation.md)，領導親自做）；待使用者確認：是否授權開視窗截圖（未授權前 3D 只交目視）、畫面驗收方式選項（verify spec 的 A–D）

## 各工作流 session-log

| 工作流 | session-log | open 摘要 |
|--------|-------------|----------|

