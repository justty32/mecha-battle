> 封存 2026-12-09，原因：z 軸分層（Z0–Z5）已完工、目視已過；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-09-zaxis-plan-contracts.md`，升降規則以 `wf/workflows/decisions.md` 的「邊走邊升降」為準

# z 軸分層：戰鬥、據點、敵 AI、環境與場景

[主檔](2026-12-09-zaxis-architecture.md)｜相關：[sim](2026-12-09-zaxis-sim.md)、[view](2026-12-09-zaxis-view.md)

只定機制；數值都是佔位，放 `game/data/`。

## 1. 跨層戰鬥

**距離**：射程、最小射程、接敵判定一律用 `Layers.dist(a, b)`（高差為 0 時＝現行平面距離）。因此層差 3 格時近戰打不到異層、步槍水平可及範圍縮小，不需要新數值。受影響處：`combat.gd` 的 `in_range`、`step` 內的 `distance`、`movement.gd` 的 `_can_attack`。

**能否交戰**：`Layers.can_engage(world, a, b)`＝同層，或 `cfg.layers.cross_fire` 為真。為否時 `in_range` 直接回否。

**火線**：平面線段經過的格照舊用 `segment_cells`，但旗標查 `grids[Layers.fire_layer(a, b)]`，`fire_layer`＝兩者 `layer` 的較大值。意義：

- 同在第 0 層：與現行完全相同。
- 一高一低：只有頂高超過高層高度的建築才擋；矮建築擋不住上下對射（雙向對稱）。
- 同在高層：通常無遮擋。

**掩體**：`_cover_multiplier` 同樣查 `fire_layer` 那層的 `cover` 旗標。掩體建築很矮，只寫在第 0 層，所以只有雙方都在第 0 層時掩體才減傷。

**升降中**：`shift_left > 0` 的單位在 `combat.step` 的開火迴圈跳過（`fire_while_shifting` 為真則不跳）；被選為目標不受限。

`fire_clear`、`_cover_multiplier` 加選填末參 `layer: int = 0`，舊呼叫不變。`visible_enemies` 不改（本專案沒有視野系統）。高低差命中修正、傷害修正不做。

## 2. 據點

`objectives._capture` 只計 `layer == cfg.layers.capture_layer`（佔位 0）且不在升降中的單位。單層場景所有單位都在第 0 層，結果不變。殲滅勝利不看層。

## 3. 敵 AI 最小配合

- 不主動換層：出生層由場景決定，之後只因命令而變。
- 找最近敵人仍用平面距離（`_nearest_enemy` 不改）。
- `_advance` 走向據點的 MOVE：**只在多層場景**（`Layers.count(cfg) > 1`）加 `"layer": capture_layer`，讓高層敵人抵達後下降佔點；單層時命令字典與現行逐鍵相同。重下令的比較仍只比 `type` 與 `pos`。
- ATTACK 不帶層：高層敵人飛到玩家上方往下打，低層敵人走到目標下方往上打。

## 4. 環境定義（`data/environments.gd`）

新增 `space`、`sea` 兩筆，鍵與 `ground` 相同，另三筆都加 `layer_alts`。

| 鍵 | ground | space | sea |
|----|--------|-------|-----|
| `layer_alts` | `[0.0]` | `[0.0, 3.0]` | `[0.0, 3.0]` |
| `has_ground` | true | false（只留格線當基準面）| true（海床）|
| `background`／`ambient` | 現值 | 近黑／很低 | 深藍綠／偏暗 |
| `light.shadow` | true | false | true |
| `fog.enabled` | false | false | true（密度佔位 0.02）|
| `free_height` | false | true | true |

`ref_plane`、`height_cue`、`free_height` 三鍵照填但**本輪仍無讀者**（能否升降由 `layer_alts` 長度決定）。`has_ground`、`light`、`fog`、`background`、`ambient` 已由 `ground3d.gd`、`env3d.gd` 讀取，兩檔預期不用改。星點、水面、海床起伏不做。

## 5. 場景與啟用

新檔 `game/data/scenario_layers.gd`：`static func data(env: String = "space") -> Dictionary`，回傳含 `env`、`layer_alts`（取自 `environments.gd` 該環境）、`units`、`buildings`、`points` 的場景。內容要求（只求玩得到分層）：

- 玩家 6 台、敵方 6 台；雙方各有 2–3 台出生在第 1 層（`units[i].layer = 1`）。
- 至少一道第 0 層走不過去、要升層才能越過的建築牆（用現有 `wall`／`block`）。
- 據點 1–3 個（都在基準面）。

啟動：`main.gd` 認 `-- --scenario=space|sea`，有就用 `ScenarioLayers.data(該值)`，重開（R）沿用；沒有就用現行 `scenario.gd`，一字不改。附 `dev/play-space.cmd`、`dev/play-sea.cmd`（照 `dev/play.cmd` 加 `-- --scenario=…`）。`tools/snapshot.gd` 不讀這個旗標，7 張快照照舊用預設場景。

## 6. 契約新增一覽（皆為「加」）

- scenario：`env`、`layer_alts`、`units[].layer`。
- cfg：`env`、`layer_alts`、`layers{max_count, shift_s, cross_fire, fire_while_shifting, capture_layer, shift_ticks}`。
- SimWorld：`grids`、`pathfinders`。Unit：`layer`、`layer_to`、`shift_left`、`alt`、`prev_alt`。
- order：`MOVE.layer`（選填）、型別 `LAYER`。事件 `shot`：`from_alt`、`to_alt`（選填）。
- 啟動參數：`--scenario=space|sea`。

## 7. 後續（本輪不做）

限定升降點與跨層路徑搜尋；ATTACK 自動換層追擊；機體別的可進層限制（地形適性）；移動中換層不停步的平滑斜飛（2026-12-09 Z5 已做，見 [decisions](../../decisions.md)）；高低差命中或傷害修正；宇宙星點、海面、霧的調校；第 3、4 層的實際場景；3D 截圖的分層場景。
