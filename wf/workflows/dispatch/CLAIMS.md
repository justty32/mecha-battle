# CLAIMS — 領地登記（現役／保留／歷史）

[dispatch](README.md)｜[handoffs](handoffs/README.md)

現役、保留兩張表在本檔，歷史在資料檔，都是活狀態，隨每輪派線增減；登記與收線規則見 README「流程」第 2、6 步。

## 現役

| 線 | 可寫目錄 | 唯讀 / 禁區 | 上線時間 |
|----|---------|------------|---------|

## 保留給調度者，任何線都不得寫

| 目錄 | 理由 |
|------|------|
| `AGENTS.md`、`wf/`（SESSION-LOG、WAIT_USER、INDEX、code-map）| 多條線同時動會互相打架，收線時由調度者統一更新 |
| 本檔既有內容、[CLAIMS-history.json](CLAIMS-history.json)、交接書目錄 | 線只能追加自己那一格 |

## 歷史（收線後移來，附完成證據）

已抽到 [CLAIMS-history.json](CLAIMS-history.json)（17 列，依收線先後；收線時追加一列）。

欄位說明：

- `lane`：線（括號內為上線時間、執行者）。
- `evidence`：完成證據。
- `closed`：收線時間。
