# 原型動工：跨線契約（plan 附錄）

[planning](../../planning.md)｜附錄：[defs](2026-12-08-prototype-plan-defs.md)、[快照](2026-12-08-prototype-plan-snapshot.md)

細化段補的洞。各線**照字面實作**；spec 與本檔衝突時以本檔為準。要偏離 → 寫進終局報告的 NOTES，由 L3 統一對齊，不自己改別線的檔。

超過 1 KB 的節內條列存在同名資料檔 [2026-12-08-prototype-plan-contracts.json](2026-12-08-prototype-plan-contracts.json)：欄位 `section`＝節號、`text`＝條目原文（巢狀子項與續行原樣併在同一列），依原順序；節號與節標題仍以本檔為準。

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

本節條列在 [2026-12-08-prototype-plan-contracts.json](2026-12-08-prototype-plan-contracts.json)（`section`＝`4`，5 列）。

## 5. 測試案例檔契約（verify.gd ↔ cases_*.gd）

- `extends RefCounted`；`func run(name: String, ctx: Dictionary) -> String`。回 `""`＝PASS；以 `"SKIP:"` 開頭＝略過；其他字串＝FAIL 原因。
- `ctx = {defs, switches, scenario, sabotage: bool}`。**案例一律用 ctx 裡的 defs 建世界，不得自己 preload `data/`**——否則破壞跑會失效。
- `cases_sim.gd` 處理 `"T3"`–`"T8"`；`cases_view.gd` 處理 `"T2"`，且**不得 preload `res://sim/`**（用 Dictionary 假單位，`u.pos` 寫法對 Dictionary 也成立）。
- 案例不印 PASS／FAIL 行、不 `quit`、不寫檔、不用亂數。

## 6. verify.gd／verify.ps1 行為（L0 建）

本節條列在 [2026-12-08-prototype-plan-contracts.json](2026-12-08-prototype-plan-contracts.json)（`section`＝`6`，6 列）。

## 7. view ↔ app 接縫（L2 實作、L3 的 main.gd 接上）

本節條列在 [2026-12-08-prototype-plan-contracts.json](2026-12-08-prototype-plan-contracts.json)（`section`＝`7`，4 列）。

## 8. 檔案大小與選配拆檔

- 每檔 ≤ 300 行。超過只准拆到**本線的選配檔**：L1 `game/sim/formation.gd`、L2 `game/view/placement.gd`；有拆就寫進報告，L3 把它補進 T1 清單。
- Godot 若自動產生 `*.gd.uid`（看 L0 結果檔第 2 節第 4 項），歸 `.gd` 所屬的線；不手寫、不刪，一起 commit。

## 9. 3D 接縫（2026-12-09 追加）

3D 呈現層與 app 的接縫見 [view3d 契約第 6、8 節](2026-12-08-view3d-plan-contracts.md)：`WorldView3D` 與第 7 節 `WorldView` 同名欄位＋`reset_world()`、`sync_now(alpha)`、`counts()`；main.gd 依 `--view`（預設 3d）建 `WorldView3D`／`Input3D`／`Overlay3D` 或第 7 節三件，HUD 共用，F4 由 main 切換。第 7 節「view 不得跨幀快取」在 3D 改為每幀依 id 對帳（3D bridge spec）。

## 10. z 軸（2026-12-09 追加）

z 軸分層（層欄位、`LAYER` 命令與帶 `layer` 的 `MOVE`、`shot` 的 `from_alt`／`to_alt`、`digest` 新欄、`--scenario=space|sea`）的跨線契約見 [z 軸契約](2026-12-09-zaxis-plan-contracts.md)，與本檔衝突時以它為準；單層（`layer_alts` 只有一層）時本檔各節逐字不變。
