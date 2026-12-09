> 封存 2026-12-09，原因：z 軸分層（Z0–Z5）已完工、目視已過；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-09-zaxis-plan-contracts.md`，升降規則以 `wf/workflows/decisions.md` 的「邊走邊升降」為準

# z 軸分層：檔案拆分、建議切線、測試與相容驗收

[主檔](2026-12-09-zaxis-architecture.md)｜相關：[sim](2026-12-09-zaxis-sim.md)、[rules](2026-12-09-zaxis-rules.md)、[view](2026-12-09-zaxis-view.md)

約定照 [conventions](../../common/conventions.md)：每支 `.gd` ≤ 300 行、只 `preload`、無 `class_name`；sim 不碰 Node 與 autoload。

## 1. 檔案拆分

新檔三支：`sim/layers.gd`（跨層純函式，約 110 行）、`data/scenario_layers.gd`（分層場景）、`tests/cases_layers.gd`（T13–T15；`cases_sim.gd` 已 229 行，不再塞）。

`grid.gd`（199）、`pathfinder.gd`（88）**不改**——每層一個實例。`movement.gd`（221）預估 +35 行；升降狀態機寫在 `layers.gd`，movement 只呼叫。若實作後超過 280 行，把 `formation_slots`、`assign_slots` 搬到選配檔 `sim/formation.gd`（原型契約第 8 節已預留此名），`orders.gd` 改 preload 它。`world_view3d.gd`（243）約 +10、`input3d.gd`（219）+3，不拆。

## 2. 建議切線：Z0 →（Z1 ∥ Z2 ∥ Z3）→ Z4

同一檔只屬一條線。Z1、Z2、Z3 之間只靠 [rules 第 6 節](2026-12-09-zaxis-rules.md)的鍵名與 [view 第 1 節](2026-12-09-zaxis-view.md)的 `shift_layer` 簽名對接，view 端容忍缺鍵，所以可平行。

**Z0 地基（先行，行為不變）**——4 檔＋一份基準：

- `game/data/defs.gd`（加 `layers` 區塊）
- `game/data/environments.gd`（加 `layer_alts`、`space`、`sea`）
- `game/data/scenario_layers.gd`（新）
- `game/tests/verify.gd`（TESTS 加 T13–T15→`cases_layers.gd`、scope `sim`；`SCRIPTS_SIM` 加 `sim/layers.gd`、`tests/cases_layers.gd`，`SCRIPTS_COMMON` 旁加 `data/scenario_layers.gd`；案例檔未建時照現行印 SKIP）
- 基準軌跡：在動 sim 前，用 `.local/tmp/` 的一次性腳本跑預設場景 1800 tick，每 60 tick 記所有單位的 `id, pos, hp, alive` 與 `winner`，存 `.local/tmp/zaxis-trace-before.txt`（不進 repo）。

**Z1 模擬**（依賴 Z0）——9 檔＋選配 1：

- `game/sim/layers.gd`（新）、`unit.gd`、`sim_world.gd`、`orders.gd`、`movement.gd`、`combat.gd`、`objectives.gd`、`enemy_ai.gd`
- `game/tests/cases_layers.gd`（新）
- 選配 `game/sim/formation.gd`（用了要回報，由 Z4 補進 T1 清單）

**Z2 2D 與共用下令**（依賴 Z0）——7 檔：`game/view/commands.gd`、`hud.gd`、`projection.gd`、`shapes.gd`、`selection.gd`、`draw_overlay.gd`、`input_controller.gd`。

**Z3 3D**（依賴 Z0；呼叫 `Cmds.shift_layer` 照簽名寫）——6 檔：`game/view3d/coords3d.gd`、`pick3d.gd`、`markers3d.gd`、`overlay3d.gd`、`world_view3d.gd`、`input3d.gd`。

**Z4 整合**（依賴 Z1–Z3，領導）——`game/app/main.gd`（`--scenario`）、`dev/play-space.cmd`、`dev/play-sea.cmd`（新）、選配 `sim/formation.gd` 進 `verify.gd` 清單；文件：code-map、testing（T1–T15）、wait-user/visual（[view 第 6 節](2026-12-09-zaxis-view.md) 7 項）、原型契約追加一節指到本 spec。

## 3. 新測試（合計 3 條，全在 `cases_layers.gd`，scope `sim`，一律用 `ctx.defs` 建世界）

**T13 分層移動**：兩層小世界，一道 `wall` 把第 0 層隔成兩半。

- 不帶層的 MOVE 到牆另一側：到不了（命令被清或未抵達）。
- 帶 `layer: 1` 的 MOVE：單位升層、越牆、抵達，結束時 `layer == 1`、`alt == layer_alts[1]`。
- 再下帶 `layer: 0` 的 MOVE 回原側：越過牆後、抵達前就開始下降（2026-12-09 改為邊走邊升降），最後 `layer == 0` 且回到原側。
- 無牆小場景：邊升邊走時升降中水平位置有變化；移動中改下帶 `layer: 0` 的 MOVE，未抵達前高度已開始下降且仍在平移。
- 兩台同一平面位置、不同層：跑若干 tick 位置不變；改成同層則被推開。

**T14 跨層戰鬥**：

- 攻守都在第 0 層、中間隔 `block`：目標不掉血；攻方改在第 1 層：目標掉血。
- 平面距離 5.9 格的步槍手：同層 `in_range` 為真、異層為否。
- 升降中的單位在升降期間不產生 `shot` 事件。

**T15 分層決定性與相容**：

- 內建兩層場景＋固定 tick 送出的 MOVE／LAYER 命令，跑 900 tick 兩次，`digest()` 相等。
- 只把一台的出生層由 0 改 1，初始 `digest()` 必須不同（證明新欄位在 digest 內）。
- 預設場景（`ctx.scenario`）建世界：`grids.size() == 1`、`grid == grids[0]`、所有單位 `layer == 0` 且 `alt == 0.0`；跑 300 tick 後仍成立，且送 `LAYER{layer: 1}` 回 false。

## 4. 變紅證明（每條新檢查都要做，結果寫進收線報告）

- T13、T14 讀 `ctx.defs`：`dev/verify.ps1` 的破壞跑（速度 0、傷害 0）必須印出 `FAIL T13`、`FAIL T14`。
- T13 另做兩次臨時改壞再還原：`Layers.shares` 恆回真 → 「不同層不互推」那步變紅；建築寫進所有層 → 「越牆」那步變紅。
- T14：`fire_layer` 改回恆 0 → 「高層打得到」變紅；`dist` 忽略高差 → 「異層 5.9 格」變紅。
- T15：把 `layer` 從 digest 拿掉 → 第二步變紅；把預設 `layer_alts` 改成兩層 → 第三步變紅。
- 每次改壞只跑 `-Scope sim`，確認 exit ≠ 0 後還原，再跑一次確認回綠。

## 5. 相容驗收（Z4 逐項做）

1. `pwsh -NoProfile -File dev/verify.ps1` 末行 `VERIFY OK`，T1–T12 的案例檔一個字不改（`git diff --stat game/tests` 只出現 `verify.gd` 與新檔）。
2. 基準軌跡：用同一支腳本再跑一次存 `zaxis-trace-after.txt`，與 Z0 的 before **逐位元相同**。不同就是單層行為變了，退回 Z1 查（先查 `Layers.dist` 等高差 0 的分支與迴圈過濾）。
3. `pwsh -NoProfile -File dev/snapshot.ps1 -Source sim` 的 7 張 PNG SHA256 與改動前相同。
4. 冒煙四次都印 `SMOKE OK`、無 `SCRIPT ERROR`／`ERROR:`：現行三種，加 `-- --smoke-frames=120 --scenario=space`（再各加 `--view=2d`、`--scenario=sea` 視時間）。
5. sim 硬規則 grep（[testing](../../testing.md)）無輸出；所有 `.gd` ≤ 300 行。
6. `grep -rn "\.submit(" game/view game/view3d` 只出現在 `view/commands.gd`。

## 6. 給細化員的注意

- 各 T 為何不改即綠：T3 只碰 `world.grid`（＝第 0 層，檔案未改）；T4、T5、T7 靠基準軌跡比對把關；T8 只比兩次相等；T9 的 `to_world`、`ground` 未改；T10 假單位只有 `alt`、語意仍是世界高度；T12 無新節點類型，直接塞的 `shot` 事件沒有高度鍵要容忍。
- Z1 完成前 Z2、Z3 無法實測升降；兩線先用手造 Dictionary 單位（帶 `alt`、`prev_alt`、`layer`）自查，實機行為留給 Z4 冒煙與使用者目視。
- 待使用者決定的 5 題在[主檔](2026-12-09-zaxis-architecture.md)末節；第 5 題（加不加 T13–T15）若答不加，Z0 的 `verify.gd` 改動與 `cases_layers.gd` 一併拿掉。
