# SESSION-LOG — 進度（只列 open）

[INDEX](INDEX.md)｜等使用者的另記 [WAIT_USER](WAIT_USER.md)

**寫入時機**：
1. **開始**多步驟工作前先寫一行 open（不是做完才寫）；硬中斷時本檔才有「進行中」。
2. **每次 commit 後**更新或刪除該行。
3. 條目格式：`- [工作流] 一句 open 狀態 → 下一步 / 連結`；完成即刪，歷史交給 git log，決策落到 [workflows/decisions.md](workflows/decisions.md)。

> 膨脹就拆：過大就開 `session_logs/` 按工作流拆檔＋index（照 [STRUCTURE](STRUCTURE.md)）；記成日誌時照 [STRUCTURE 日誌寫法](STRUCTURE.md#日誌寫法)。

## 最新進度

- [續行點] 2026-12-10 小隊單位第一版完成（正規派線 sonnet 研究→opus 簡報→fable 設計→opus 工作單→sonnet 實作 S1→S2b→S2a→S3；產物與驗收證據在 `.local/tmp/SQ/`，log.md 有各階段模型）；VERIFY OK、基準軌跡逐位元相同、冒煙 5/5；下一步＝等使用者目視（[visual](wait-user/visual.md)）與 U1–U4（[wait-user/planning](wait-user/planning.md)），選做就排 S4；codex 暫停，寫碼走 Claude opus 帶 sonnet；wf 文件檢查一律 `bash dev/wf-lint.sh --strict`
- [planning] 未做小項：space／sea 配色與參考平面仍是佔位值（使用者目視回報 OK，未另定值）；`mech_parts` 的 `voxel_sample` 無消費者（選配 `view3d/voxel_mesh.gd` 未做）；`dev/snapshot3d.ps1 -Method wire`（D4 線框快照）未做 → 使用者要做再排線

## 各工作流 session-log

| 工作流 | session-log | open 摘要 |
|--------|-------------|----------|

