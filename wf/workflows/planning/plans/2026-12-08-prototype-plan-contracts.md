# 原型動工：跨線契約（plan 附錄）

[plan](2026-12-08-prototype-plan.md)｜[sim spec](../specs/2026-12-08-prototype-architecture-sim.md)｜[verify spec](../specs/2026-12-08-prototype-architecture-verify.md)

細化段補的洞。各線**照字面實作**；spec 與本檔衝突時以本檔為準。要偏離 → 寫進終局報告的 NOTES，由 L3 統一對齊，不自己改別線的檔。

## 1. data/ 三檔的介面（L0 建、其他線只讀）

- `game/data/defs.gd`、`switches.gd`、`scenario.gd`：`extends RefCounted`，各有 `static func data() -> Dictionary`；`switches.gd` 另有 `static func defaults() -> Dictionary`（鍵 → 預設值）。
- 鍵名與佔位值見 [defs 附錄](2026-12-08-prototype-plan-defs.md)。缺鍵寫進回報，不自己在別處補常數。
- 建世界：`SimWorld.create(Defs.data(), Switches.defaults(), Scenario.data())`；`cfg` ＝ defs 深拷貝再合併開關值（兩者鍵不重疊）。

## 2. 識別字與單位

- `team`：0＝玩家、1＝敵方；建築的 `team` 可為 -1（中立）。據點 `owner`：-1＝無。`winner`：-1＝未分勝負。
- 種類字串：機體 `light`／`medium`／`heavy`；武器 `rifle`／`cannon`／`melee`；建築 `block`／`cover`／`wall`。
- 座標單位＝格（`Vector2`）；格＝`Vector2i`。`facing` 弧度。`weapons[i].cd_left` 單位＝**tick（int）**。據點 `progress` 0.0–1.0。
- id 由 `SimWorld.create` 依 scenario 列出順序從 1 起編（單位、建築、據點各自一組）；之後新增的建築接著編。

## 3. order（Dictionary）——view 與 enemy_ai 直接組，sim 照收

| type | 其他鍵 |
|------|--------|
| `"MOVE"` | `unit_ids: Array`（int）、`pos: Vector2` |
| `"ATTACK"` | `unit_ids: Array`、`target_id: int` |
| `"STOP"` | `unit_ids: Array` |
| `"PLACE"` | `kind: String`、`cell: Vector2i`、`team: int` |
| `"REMOVE"` | `building_id: int` |

`submit(order) -> bool`：不合法回 false 且不改狀態。`sim/orders.gd` 可提供建構函式，但 view **不 preload 它**（平行開發時它可能還不存在）。

## 4. sim 對外介面（spec 原文＋補欄位；可加欄位、不可改名）

- `SimWorld`：`static create(defs, switches, scenario) -> SimWorld`；`cfg`、`tick`、`dt`、`grid`、`units`（Array，依 id 排序）、`units_by_id`、`buildings`、`points`、`winner`、`order_log`、`path_epoch`；`submit(order) -> bool`、`step()`、`take_events() -> Array`、`digest() -> int`。
- `Unit`：`id`、`team`、`kind`、`pos`、`prev_pos`、`facing`、`radius`、`height`、`hp`、`max_hp`、`speed`、`weapons`（`{kind, cd_left}`）、`order`（Dictionary，空＝待命）、`path`（PackedVector2Array）、`path_i`、`target_id`、`suppression`、`alive`、`stuck_ticks`。
- 建築 `{id, kind, cell, size, team}`；據點 `{id, pos, radius, owner, progress}`；事件 `{type, ...}`：`shot`（from、to、weapon）、`death`（id）、`contact`（id）、`capture`（point_id、team）、`win`（team）。
- **補**：`grid.w`、`grid.h`（int）；`grid.can_place(kind: String, cell: Vector2i, units: Array) -> bool`；`grid.cell_of(pos) -> Vector2i`。
- **補**：`app/sim_clock.gd`：`paused: bool`、`speed: float`、`step_requests: int`、`advance(frame_delta: float) -> int`、`alpha() -> float`；`static create(defs) -> SimClock` 或 `new()` 後讀 defs 皆可，L1 定案後寫在檔頭註解。

## 5. 測試案例檔契約（verify.gd ↔ cases_*.gd）

- `extends RefCounted`；`func run(name: String, ctx: Dictionary) -> String`。回 `""`＝PASS；以 `"SKIP:"` 開頭＝略過；其他字串＝FAIL 原因。
- `ctx = {defs, switches, scenario, sabotage: bool}`。**案例一律用 ctx 裡的 defs 建世界，不得自己 preload `data/`**——否則破壞跑會失效。
- `cases_sim.gd` 處理 `"T3"`–`"T8"`；`cases_view.gd` 處理 `"T2"`，且**不得 preload `res://sim/`**（用 Dictionary 假單位，`u.pos` 寫法對 Dictionary 也成立）。
- 案例不印 PASS／FAIL 行、不 `quit`、不寫檔、不用亂數。

## 6. verify.gd／verify.ps1 行為（L0 建）

- 使用者參數（`--` 之後）：`--sabotage`、`--scope=sim|view|all`（預設 all）。
- 輸出每條一行：`PASS Tn 名稱`／`FAIL Tn 名稱: 原因`／`SKIP Tn 名稱: 原因`；`quit(FAIL 條數)`。
- T1：常數陣列列出 files.json 的 27 支 `.gd`＋[快照附錄](2026-12-08-prototype-plan-snapshot.md)追加的 `view/draw_list.gd`、`view/svg_backend.gd`、`tools/snapshot.gd`，共 30 支（scope=sim 只取 data 3、sim 9、`app/sim_clock.gd`、`tests/verify.gd`、`tests/cases_sim.gd`；scope=view 只取 data 3、view 12、`tests/verify.gd`、`tests/cases_view.gd`、`tools/snapshot.gd`）。檔不存在＝記「缺」不算失敗；存在但 `load()` 為 null＝FAIL。行尾印 `(載入 n／缺 k)`。
- T2–T8：案例檔不存在 → SKIP；scope=sim 時 T2 一律 SKIP；scope=view 時 T3–T8 一律 SKIP。
- 破壞：defs 深拷貝後，所有機體 `speed=0`、所有武器 `damage=0`、`combat.cover_mult=1.0`。
- `dev/verify.ps1 [-Scope all|sim|view]`：經 `dev/godot.ps1` 跑正常與破壞各一次（scope=view 只跑正常跑，末行印 `VERIFY OK (view)`——破壞只影響 sim 案例）；godot.ps1 回 75（`GODOT BUSY`）時 verify.ps1 原樣回 75；log 寫 `.local/tmp/verify-normal.log`、`.local/tmp/verify-sabotage.log`。失敗條件：正常跑 exit≠0、或輸出含 `SCRIPT ERROR`／`Parse Error`；破壞跑 exit＝0、或輸出沒有任何 `FAIL T` 行。最後一行印 `VERIFY OK` 或 `VERIFY FAIL: <原因>`，exit 0／1。

## 7. view ↔ app 接縫（L2 實作、L3 的 main.gd 接上）

- main.gd 建三個節點：`WorldView`（Node2D，`view/world_view.gd`）、`InputController`（Node，`view/input_controller.gd`）、`HUD`（CanvasLayer，`view/hud.gd`）。三者都有欄位 `world`、`clock`、`main`；`InputController` 與 `HUD` 另有 `world_view`。main 在建立後與每次重開後重設這些欄位；view 不得跨幀快取由 `world` 推導的東西。
- `WorldView` 自己持有 `proj`（`projection.gd` 實例）與 `selection`（`selection.gd` 實例），欄位 `show_debug`、`show_occluded`；`_process` 內 `queue_redraw()`；`_draw()` 只消費 `draw_list.build(...)` 的圖元（快照附錄第 1 節）；`push_events(events: Array)`。`HUD` 也有 `push_events(events: Array)`。
- main 每幀：`for i in clock.advance(delta): world.step()` → `var ev = world.take_events()` → 兩個 `push_events(ev)`；`contact` 且開關 `auto_pause_on_contact` 開 → `clock.paused = true`。
- InputController 可做：改 `clock.paused`／`clock.speed`／`clock.step_requests += 1`；`world.submit(order)`；改 `world_view.proj` 與兩個顯示旗標；呼叫 `main.toggle_switch(key: String)`、`main.restart()`（這兩個由 L3 實作：布林翻轉、列舉值輪替）。其餘一律不寫 `world`。

## 8. 檔案大小與選配拆檔

- 每檔 ≤ 300 行。超過只准拆到**本線的選配檔**：L1 `game/sim/formation.gd`、L2 `game/view/placement.gd`；有拆就寫進報告，L3 把它補進 T1 清單。
- Godot 若自動產生 `*.gd.uid`（看 L0 結果檔第 2 節第 4 項），歸 `.gd` 所屬的線；不手寫、不刪，一起 commit。

## 9. 3D 接縫（2026-12-09 追加）

3D 呈現層與 app 的接縫見 [view3d 契約第 6、8 節](2026-12-08-view3d-plan-contracts.md)：`WorldView3D` 與第 7 節 `WorldView` 同名欄位＋`reset_world()`、`sync_now(alpha)`、`counts()`；main.gd 依 `--view`（預設 3d）建 `WorldView3D`／`Input3D`／`Overlay3D` 或第 7 節三件，HUD 共用，F4 由 main 切換。第 7 節「view 不得跨幀快取」在 3D 改為每幀依 id 對帳（[bridge spec](../specs/2026-12-08-view3d-bridge.md)）。

## 10. z 軸（2026-12-09 追加）

z 軸分層（層欄位、`LAYER` 命令與帶 `layer` 的 `MOVE`、`shot` 的 `from_alt`／`to_alt`、`digest` 新欄、`--scenario=space|sea`）的跨線契約見 [z 軸契約](2026-12-09-zaxis-plan-contracts.md)，與本檔衝突時以它為準；單層（`layer_alts` 只有一層）時本檔各節逐字不變。
