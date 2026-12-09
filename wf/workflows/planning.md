# planning — 想法成熟管線（idea → roadmap → 詳規 → 執行）

[WORKFLOWS](../WORKFLOWS.md)｜[INDEX](../INDEX.md)

從萌芽到動工的四階段收在**同一條管線**，不拆成四個工作流——免得卡在「這算 idea 還是 roadmap」。

**何時用**：使用者說「記個想法」「以後要做」「排進 roadmap」「幫我規劃」。
**何時不用**：三兩步的小事直接做；已有 spec / plan 且在動工 → 執行工作流；只是要調查清楚 → investigation（dev 包）。

## Done when

- idea / roadmap：對應表多一列，或既有列狀態欄更新。
- 詳規：spec 有「方案 / 取捨」段、plan 有「步驟 / 驗證」段；動工完成後移 `archive/`。

## 階段

| 階段 | 回答的問題 | 落點 |
|------|-----------|------|
| **idea** | 要不要做？ | 下方「想法」表 |
| **roadmap** | 會做，何時？ | 下方「roadmap」表 |
| **詳規** | 怎麼做？ | 開發：**spec**（方案）→ **plan**（動工前詳規），各一檔放 `planning/specs/`、`planning/plans/`，第一份出現時升級成資料夾型。非開發：接 plan-a-thing（knowledge 包）|
| **執行** | — | 開發：feature-dev；非開發：plan-a-thing 的執行段 |

## 想法（要不要做）

| 想法 | 一句話 | 狀態（想想 / 會做→搬 roadmap / 不做＋原因）|
|------|--------|------------------------------------------|

## roadmap（會做，何時）

| 事項 | 何時 / 順序 | 前提 |
|------|------------|---------|
| 佔位符原型動工（L0 →（L1 ∥ L2）→ L3）| 已完成（2026-12-08，L0–L3 收線）；[動工計畫](planning/plans/2026-12-08-prototype-plan.md) | 架構 spec 已定；交接書在 `dispatch/handoffs/done/`；畫面目視待使用者 |
| 3D 呈現層動工（V0 →（V1 ∥ V2）→ V3；沿用 game/sim，2D 保留為除錯視圖）| 已完成（2026-12-09，V0–V3 收線，headless 驗收綠）；[動工計畫](planning/plans/2026-12-08-view3d-plan.md)，交接書在 `dispatch/handoffs/done/` | [3D spec](planning/specs/2026-12-08-view3d-architecture.md) 已定；3D 目視 8 項待使用者（[wait-user/visual](../wait-user/visual.md)）；開視窗截圖、D4 線框快照待使用者授權／再議 |
| 現成輪子試作（AStar3D、NavigationServer2D 尋路對比、RVO 避讓對比、MultiMesh、程式建 Animation）| 試作 1–5 完成（[08 結果](planning/research/08-wheel-trials.md)：sim 尋路與避讓維持自寫、AStar3D 可用於 z 軸層、MultiMesh headless 讀不回實例資料、程式建 Animation 可行） | [研究主檔](planning/research/07-existing-wheels.md)；採用判準見 [decisions](decisions.md)；試作只在 `.local/`，不碰 `game/` |
| z 軸分層機動與宇宙／海底環境（模擬層加層欄位、環境定義擴充）| 已完成（2026-12-09，Z0–Z4 收線，headless 驗收綠、單層基準軌跡逐位元不變）：[spec](planning/specs/2026-12-09-zaxis-architecture.md)、[動工計畫](planning/plans/2026-12-09-zaxis-plan.md)，交接書在 `dispatch/handoffs/done/`；`dev\play-space.cmd`／`play-sea.cmd` 開分層場景 | 已定分層（[decisions](decisions.md)）；z 軸目視 7 項待使用者（[wait-user/visual](../wait-user/visual.md)）；5 題未答、照預設（[WAIT_USER](../WAIT_USER.md)） |

## 交接

- 定下的決定 → [decisions](decisions.md)。卡在使用者 → [WAIT_USER](../WAIT_USER.md) 一行；跨 session → [SESSION-LOG](../SESSION-LOG.md) 一行。
