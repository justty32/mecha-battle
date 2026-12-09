# z 軸分層：跨線契約（計畫附檔）

[計畫](2026-12-09-zaxis-plan.md)｜spec：[sim](../specs/2026-12-09-zaxis-sim.md)、[rules](../specs/2026-12-09-zaxis-rules.md)、[view](../specs/2026-12-09-zaxis-view.md)｜前輪：[原型契約](2026-12-08-prototype-plan-contracts.md)、[3D 契約](2026-12-08-view3d-plan-contracts.md)

本檔與 spec 衝突以本檔為準；**可加欄位不可改名**。名稱已對過 HEAD `0e78d0e` 原始碼。

## 1. 共通與出入

- preload 常數名：`Layers`、`ScenarioLayers`、`Envs`、`Cmds`、`Coords3`（不與內建型別同名）。
- 層一律 Array＋int 索引遞增迴圈；不走訪字典的層；無亂數；單位迴圈依 id。
- **單層（`Layers.count(cfg) == 1`）必走舊路徑**：`shares` 恆真、`dist`＝`a.pos.distance_to(b.pos)`、`fire_layer`＝0、`grid_of`＝`grids[0]`；字典（order、事件）逐鍵與現行相同。
- `game/view*` 不 preload `res://sim/`；層數一律 `cfg.get("layer_alts", [0.0]).size()`。
- 與 spec 出入：基準改用入庫 `tools/trace.gd`（第 7 節）；`shot` 新鍵只在多層帶（第 6 節）。
- 程式碼對照：`verify.gd` 缺 sim 案例檔印 `SKIP Tn …: 案例檔不存在`（不是 view3d 的「未建」），T1 對缺檔只計「缺」不算失敗；`markers3d._height_cue(unit, point, radius, color)` 現無 `alpha`；`combat.fire_clear(world, from, to)` 收位置，`fire_layer` 由呼叫端算好傳末參。

## 2. data（Z0）

- `defs.gd` 頂層加 `"layers": {"max_count": 4, "shift_s": 1.5, "cross_fire": true, "fire_while_shifting": false, "capture_layer": 0}`。
- `environments.gd`：三筆都加 `layer_alts`（ground `[0.0]`）；新增 `space`、`sea`，鍵與 ground 相同，值照 rules 第 4 節。
- `scenario_layers.gd`：`static func data(env: String = "space") -> Dictionary`，回 `{env, layer_alts, units, buildings, points}`；`layer_alts` 取自 `Envs.data()[env]`；未知 env 當 `"space"`；`units[i]` 可帶 `layer: int`；內容照 rules 第 5 節。

## 3. sim 欄位與存取（Z1）

- scenario 選填：`env: String`、`layer_alts: Array`（float）、`units[].layer: int`。
- cfg（`create` 寫入）：`env`（缺省 `"ground"`）、`layer_alts`（不合法或缺 → `[0.0]`）、`layers.shift_ticks = maxi(1, roundi(shift_s * tick_hz))`。單位建立前寫好。
- `SimWorld`：`var grids: Array`、`var pathfinders: Array`（索引＝層）；`grid` 與 `grids[0]`、`pathfinder` 與 `pathfinders[0]` 是同一物件。
- `Unit`：`layer: int = 0`、`layer_to: int = 0`、`shift_left: int = 0`、`alt: float = 0.0`、`prev_alt: float = 0.0`。`_init` 依 `spawn.get("layer", 0)` 夾範圍並設 `alt = prev_alt = layer_alts[layer]`；`stop()` 不動這五欄；之後 `alt`、`prev_alt` 只由 `layers.gd` 寫。

## 4. `game/sim/layers.gd`（Z1，全 static，簽名寫死）

`count(cfg) -> int`、`valid_alts(raw, max_count: int) -> Array`、`reaches(cfg, kind: String, k: int) -> bool`、`grid_of(world, unit)`（`grids[mini(layer, layer_to)]`）、`path_of(world, unit)`（`pathfinders[unit.layer]`）、`shifting(unit) -> bool`、`shares(a, b) -> bool`、`dist(a, b) -> float`、`fire_layer(a, b) -> int`、`can_engage(world, a, b) -> bool`、`can_shift(world, unit, to: int) -> bool`、`begin(world, unit, to: int) -> bool`、`tick(world, unit) -> bool`。

`tick` 在 `Movement.step` 開頭對每台存活單位依 id 呼叫一次，先 `prev_alt = alt` 再推進；完成那 tick 設 `layer = layer_to`、`alt` 對齊、`path_epoch = -1`。可加私有函式。

## 5. 命令（Z1 驗證；Z2 送出）

| type | 鍵 | 規則 |
|------|----|------|
| `MOVE` | 加選填 `layer: int` | 非 int 或超範圍 → `apply` 回 false；`unit.order` 只在來源帶 `layer` 時多此鍵 |
| `LAYER`（新，`Orders.LAYER`）| `unit_ids: Array`、`layer: int` | 單位驗證同現行；各單位在該層當前位置無實心；`unit.order = {"type": "LAYER", "layer": n}` |

- W > L：下令當下**不** `repath`，只設 `order` 與 `goal`；升完（`path_epoch = -1`）才在新層尋路。
- `enemy_ai._advance`：只在 `count > 1` 時 MOVE 加 `"layer": capture_layer`；比較仍只比 `type`、`pos`。
- `Cmds.submit` 暫停把關清單加 `"LAYER"`。

## 6. 事件與 digest（Z1）

- `shot` 加 `from_alt`、`to_alt`（float），**只在 `count > 1` 時帶**；呈現端有才用，沒有走現行 `_shot_point`。
- `digest()` 的 `unit_state` 每列尾加 `layer, layer_to, shift_left, alt, prev_alt`；`cells` 外層依層索引遞增。

## 7. 基準軌跡工具 `game/tools/trace.gd`（Z0）

- `extends SceneTree`；引數 `--out <絕對路徑>`（須在 `<repo>/.local/tmp/` 下，否則 `push_error`、`quit(2)`；判法照 `tools/snapshot.gd`）、`--ticks=N`（預設 1800）、`--perturb`（defs 副本所有 `frames.*.speed` ×1.01）。
- 世界：`SimWorld.create(Defs.data(), Switches.defaults(), Scenario.data())`。
- 固定命令（該 tick 的 `step` 前 `world.submit`，回傳值寫進該行）：t10 MOVE [1..6]→(24,16)；t300 ATTACK [1,2]→7；t450 STOP [3]；t500 PLACE block (22,4) team 0；t700 REMOVE id 13；t900 MOVE [4,5,6]→(40,16)。
- 每 tick 一行 `<tick> <submit 結果或 -> <hash>`；hash＝`hash([tick, unit_rows, buildings, points, winner, order_log, path_epoch, events, next_building_id, cells, contacted_enemies, point_hold_team, point_hold_ticks])`，`unit_rows`、`cells` 照現行 `digest()` 的 25 欄與第 0 層四旗標自己組，`events` 為該 tick `take_events()`。**不含 cfg、不含新欄位、不呼叫 `digest()`**，所以 Z0–Z4 的加法不改它。
- 每 300 tick 加一行 `D <tick>`＋各單位 `id:pos:hp`（`var_to_str`）供定位；結尾印 `TRACE OK ticks=<N>`、`quit(0)`。
- 本工具只讀 sim 既有欄位；Z1–Z4 不得改它（不在任何後續清單）。

## 8. 呈現端（Z2、Z3）

- 容忍缺鍵：`alt` 缺 → 0.0；`prev_alt` 缺 → `alt`；`layer`／`layer_to` 缺 → 0；`cfg.layer_alts` 缺 → 單層。一律 `u.get(...)`。
- `alt == 0` 時 2D 圖元逐項與現行相同；單層時 HUD 逐字相同。
- `Cmds.shift_layer(world, main, clock, ids: Array, delta: int) -> void`（Z2 寫、Z3 照簽名呼叫）：依 id 遞增；目標＝`clampi(layer_to + delta, 0, n - 1)`，同則略過；現命令是 MOVE → 送同 `pos` 帶 `layer` 的 MOVE，否則 `LAYER`；一台一筆；n＝1 不送。
- `projection.gd` 加 `static func unit_alt(u, alpha: float) -> float`（Z2）；`coords3d.gd` 加 `unit_alt_at(u, alpha: float) -> float`＝`lerpf(prev_alt, alt, alpha)`，`unit_alt` 不改（Z3）；`markers3d._height_cue` 加末參 `alpha`。
- HUD（只多層）：已選單位行尾 ` L<layer>`，升降中 ` L<layer>>L<layer_to>`；末加一行 `PGUP/PGDN LAYER`。
- 輸入：`input3d._key` 的 `alt_up`／`alt_down` 改呼叫 `shift_layer(…, 1)`／`(…, -1)`，`view_toggle` 維持 `pass`；`input_controller._key` 加同兩分支。

## 9. 啟動參數（Z4）

- `main.gd` 認 `--scenario=space|sea` → `ScenarioLayers.data(值)`，重開（R）沿用；其他值 `push_warning` 一次並用預設；沒帶 → `Scenario.data()`，行為一字不改。
- 有 `--scenario` 時冒煙行尾加 ` scenario=<值> layers=<n>`；沒帶則格式不變。
- `dev/play-space.cmd`、`play-sea.cmd` 照 `play.cmd` 加 `--scenario=…`；只寫不執行。`tools/snapshot.gd` 不讀此旗標。

## 10. T13–T15（範圍照 spec lanes 第 3 節）

- 檔：`game/tests/cases_layers.gd`（Z1），scope `sim`。世界一律以 `ctx.defs.duplicate(true)` 建，副本寫死依賴值（`cross_fire=true`、`fire_while_shifting=false`）；兩層世界自帶 `layer_alts: [0.0, 3.0]`，不讀 environments。T15 第三步用 `ctx.scenario`。
- 破壞跑須出 `FAIL T13`、`FAIL T14`；三案合計 ≤ 10 秒。
- `verify.gd`（Z0）：`CASES_LAYERS := "res://tests/cases_layers.gd"`；TESTS 加 `["T13", "分層移動", CASES_LAYERS, "sim"]`、`["T14", "跨層戰鬥", …]`、`["T15", "分層決定性", …]`；`SCRIPTS_SIM` 加 `sim/layers.gd`、`tests/cases_layers.gd`、`tools/trace.gd`；`SCRIPTS_COMMON` 加 `data/scenario_layers.gd`。檔頭註解 T1–T12 改 T1–T15。
