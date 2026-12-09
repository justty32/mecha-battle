# SESSION-LOG — 進度（只列 open）

[INDEX](INDEX.md)｜等使用者的另記 [WAIT_USER](WAIT_USER.md)

**寫入時機**：
1. **開始**多步驟工作前先寫一行 open（不是做完才寫）；硬中斷時本檔才有「進行中」。
2. **每次 commit 後**更新或刪除該行。
3. 條目格式：`- [工作流] 一句 open 狀態 → 下一步 / 連結`；完成即刪，歷史交給 git log，決策落到 [workflows/decisions.md](workflows/decisions.md)。

> 膨脹就拆：過大就開 `session_logs/` 按工作流拆檔＋index（照 [STRUCTURE](STRUCTURE.md)）；記成日誌時照 [STRUCTURE 日誌寫法](STRUCTURE.md#日誌寫法)。

## 最新進度

- [續行點] 路線圖已清空（2D 原型、3D、輪子試作、z 軸 Z0–Z5、P1 全部完成；目視已過），下一大項待使用者定方向；無現役線。完工的 spec／plan／research 已封存到 `planning/archive/`，現行契約見 [planning](workflows/planning.md)；wf 文件檢查一律 `bash dev/wf-lint.sh --strict`（六項全 0；>1 KB 條列已全數走資料檔）
- [planning] 未做小項：space／sea 配色與參考平面仍是佔位值（使用者目視回報 OK，未另定值）；`mech_parts` 的 `voxel_sample` 無消費者（選配 `view3d/voxel_mesh.gd` 未做）；`dev/snapshot3d.ps1 -Method wire`（D4 線框快照）未做 → 使用者要做再排線

## 各工作流 session-log

| 工作流 | session-log | open 摘要 |
|--------|-------------|----------|

