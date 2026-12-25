# planning — 想法成熟管線（idea → roadmap → 詳規 → 執行）

[WORKFLOWS](../WORKFLOWS.md)｜[INDEX](../INDEX.md)

從萌芽到動工的四階段收在**同一條管線**，不拆成四個工作流——免得卡在「這算 idea 還是 roadmap」。

**何時用**：使用者說「記個想法」「以後要做」「排進 roadmap」「幫我規劃」。
**何時不用**：三兩步的小事直接做；已有 spec / plan 且在動工 → 執行工作流；只是要調查清楚 → investigation（dev 包）。

## Done when

- idea / roadmap：對應表多一列，或既有列狀態欄更新。
- 詳規：spec 有「方案 / 取捨」段、plan 有「步驟 / 驗證」段；動工完成後移 `archive/`（`planning/archive/`）；仍被 [conventions](common/conventions.md) 當現行契約的 `*-plan-contracts.md` 與其附錄留在 `planning/plans/`。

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
| 建築、音效、動畫、載具、怪獸、粒子特效也用「骨架＋部件＋風格疊加＋材料工藝」生成 | 使用者 2026-12-25：「先機甲就好，後續再用類似理念去規劃」 | 會做；等機甲部件系統的設計過了再逐項規劃 |

## roadmap（會做，何時）

<!-- wf-nav -->
| 事項 | 何時 / 順序 | 前提 |
|------|------------|---------|
| 佔位符原型（L0 →（L1 ∥ L2）→ L3）| 已完成（2026-12-08）| spec／plan 已封存；現行契約見 [原型契約](planning/plans/2026-12-08-prototype-plan-contracts.md)；交接書在 `dispatch/handoffs/done/` |
| 3D 呈現層（V0 →（V1 ∥ V2）→ V3；沿用 game/sim，2D 保留為除錯視圖）| 已完成（2026-12-09），使用者目視已過 | 現行契約見 [3D 契約](planning/plans/2026-12-08-view3d-plan-contracts.md)；開視窗截圖、D4 線框快照待使用者授權／再議（[WAIT_USER](../WAIT_USER.md)）|
| 現成輪子試作（AStar3D、NavigationServer2D 尋路對比、RVO 避讓對比、MultiMesh、程式建 Animation）| 試作 1–5 完成（[08 結果](planning/research/08-wheel-trials.md)：sim 尋路與避讓維持自寫、AStar3D 可用於 z 軸層、MultiMesh headless 讀不回實例資料、程式建 Animation 可行） | [研究主檔](planning/research/07-existing-wheels.md)；採用判準見 [decisions](decisions.md)；試作只在 `.local/`，不碰 `game/` |
| z 軸分層機動與宇宙／海底環境（Z0–Z4；Z5 改邊走邊升降、3D 點選點到單位本體）| 已完成（2026-12-09），使用者目視已過；`dev\play-space.cmd`／`play-sea.cmd` 開分層場景 | 現行契約見 [z 軸契約](planning/plans/2026-12-09-zaxis-plan-contracts.md)；分層與邊走邊升降見 [decisions](decisions.md)；5 題使用者已定照預設不改（見 [decisions](decisions.md)）|
| P1 待補小項（3D HUD 補 Q／E 旋轉說明、`mech_parts` 補 `voxel_sample`、試作 4–5）| 已完成（2026-12-09）| 交接書 [done/P1](dispatch/handoffs/done/P1-small-items.md) |
| 小隊單位（可含單一單位）| 第一版已完成（2026-12-10，S1→S2b→S2a→S3）；目視待使用者（[visual](../wait-user/visual.md)）| 現行契約見 [小隊契約](planning/plans/2026-12-10-squads-plan-contracts.md)；4 題玩法照預設、待使用者定（[wait-user/planning](../wait-user/planning.md)）|
| 小隊後續 S4（敵 AI 以隊下令、攻擊敵小隊換目標、歸隊／同層）| 未排程，看 U3／U4 答案（[wait-user/planning](../wait-user/planning.md)）| U4 要先拆 `movement.gd`（273 行）|
| 機甲部件系統：骨架→部件槽→接口→特效點；部件由程式生成（形狀→尺寸→風格→裝飾→材料與工藝）| 調查中（2026-12-25）；只做機甲 | 設計給使用者點頭後才實作 |
| 開放資料與多方陣營（規模、國家、道途、能力數都不寫死）| 第一批施工中（2026-12-25）；[契約](planning/plans/2026-12-25-open-data-contracts.md) | 技能與狀態、巨體要使用者點頭 |

路線圖上除「小隊後續 S4」外都已完成。

## 交接

- 定下的決定 → [decisions](decisions.md)。卡在使用者 → [WAIT_USER](../WAIT_USER.md) 一行；跨 session → [SESSION-LOG](../SESSION-LOG.md) 一行。
