# SESSION-LOG — 進度（只列 open）

[INDEX](INDEX.md)｜等使用者的另記 [WAIT_USER](WAIT_USER.md)

**寫入時機**：
1. **開始**多步驟工作前先寫一行 open（不是做完才寫）；硬中斷時本檔才有「進行中」。
2. **每次 commit 後**更新或刪除該行。
3. 條目格式：`- [工作流] 一句 open 狀態 → 下一步 / 連結`；完成即刪，歷史交給 git log，決策落到 [workflows/decisions.md](workflows/decisions.md)。

> 膨脹就拆：過大就開 `session_logs/` 按工作流拆檔＋index（照 [STRUCTURE](STRUCTURE.md)）；記成日誌時照 [STRUCTURE 日誌寫法](STRUCTURE.md#日誌寫法)。

## 最新進度

- [續行點] compact 後從這接：等使用者目視（3D 8 項＋z 軸 7 項，清單在 [wait-user/visual](wait-user/visual.md)）→ 依回報派 codex 線修；HEAD `0c5a608`（Z5 收線：邊走邊升降＋3D 點選本體，見 [done/Z5](workflows/dispatch/handoffs/done/Z5-walk-shift.md)；之後只有續行點 commit）已推 origin main、無現役線。待補小項：space／sea 配色與參考平面為佔位值（等使用者目視再定）；`voxel_sample` 已補但無消費者（`voxel_mesh.gd` 選配未做）
- [tidy] 2D 原型的 spec／plan／research 尚未移 `archive/`；view3d、zaxis 的 spec／plan 完工後同為封存候選：契約檔（prototype-plan-contracts、view3d／zaxis plan-contracts）仍被 conventions、handoffs/README 當現行契約引用，verify spec 仍被 wait-user/visual 的 open 目視項引用 → 目視項清掉後再盤點入鏈、整批 `git mv` 並拿掉活文件裡的連結（本次只登記、未搬）

## 各工作流 session-log

| 工作流 | session-log | open 摘要 |
|--------|-------------|----------|

