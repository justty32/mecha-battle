> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型架構：模擬層、時間、指令、資料

[主檔](2026-12-08-prototype-architecture.md)｜相關：[move](2026-12-08-prototype-architecture-move.md)、[scope](2026-12-08-prototype-architecture-scope.md)

## 分層

```
data/（常數字典：數值、開關、測試地圖）
  └→ sim/（RefCounted 純資料＋規則；不知道像素、Node、輸入）
        ↑ submit(order)          ↓ 讀公開欄位、take_events()
app/main.gd（組裝、每幀問時鐘要跑幾個 tick）
        ↑                         ↓
view/（Node2D：投影、_draw、輸入→order、HUD）
```

硬規則：

1. `sim/`、`data/`、`app/sim_clock.gd` 不得引用 Node、Input、DisplayServer、Time、任何 `view/` 檔；只用基本型別、Vector2／Vector2i、Array、Dictionary、PackedVector2Array、RefCounted，以及 `pathfinder.gd` 內的 AStarGrid2D。
2. `view/` 只**讀**模擬狀態；改狀態唯一途徑是 `SimWorld.submit(order)`。敵方 AI 也走 `submit`。
3. 模擬不用亂數、不用牆上時間、不用 `delta`：每個 tick 固定 `dt = 1/30` 秒。同樣的初始資料＋同樣的指令序列＝同樣的結果（測試 T8 驗）。
4. 迭代順序固定（依 id 遞增），不依賴 Dictionary 走訪順序以外的不確定來源。

## 時間與暫停

`app/sim_clock.gd`（RefCounted）：欄位 `paused`、`speed`（0.5／1／2）、`accum`、`step_requests`。方法 `advance(frame_delta) -> int` 回傳本幀該跑幾個 tick：

- 暫停中：回傳 `step_requests`（按一次單步鍵＝1）後清零，`accum` 不動。
- 執行中：`accum += frame_delta * speed`，每滿 `dt` 出一個 tick；單幀上限 5 個（超過就丟掉餘量，避免卡頓後暴衝）。
- `alpha()`＝`accum/dt`，呈現層用它在 `prev_pos` 與 `pos` 間內插（可關）。

`main.gd` 的 `_process(delta)`：`for i in clock.advance(delta): world.step()`，然後請 view 重畫。不用 `SceneTree.paused`、不用 `_physics_process`、不改 `Engine.time_scale`，所以暫停時鏡頭、選取、HUD、下令照常運作。

暫停中下令：`submit` 只做資料寫入（含算路徑），不推進時間，所以暫停中下的指令會立刻顯示目的地標記與路徑線，解除暫停後才開始動。開關 `orders_while_paused=false` 時，由**輸入層**在暫停中拒收會改變單位行為的指令（選取、鏡頭仍可用）。冷卻、佔點進度、壓制值都只在 `step()` 裡變，暫停自然全凍結。

「接敵自動暫停」（開關，預設關）：`step()` 產生 `contact` 事件，`main.gd` 收到後把時鐘設為暫停。模擬本身不知道暫停。

## 指令（order）資料流

輸入（或 AI）→ 建 order（Dictionary）→ `world.submit(order)` → `sim/orders.gd` 驗證並寫入單位／地圖 → 記進 `world.order_log`（`{tick, order}`，日後做重播用）→ 之後的 `step()` 依單位身上的 order 行動。

原型的 order 種類（`sim/orders.gd` 的常數與建構函式）：

- `MOVE {unit_ids, pos}`：多台時由 `movement.gd` 分配各自的落點。
- `ATTACK {unit_ids, target_id}`：追到射程內後開火，目標死亡即回待命。
- `STOP {unit_ids}`。
- `PLACE {kind, cell, team}`、`REMOVE {building_id}`：建築增刪。

每台單位只有一個現行 order（沒有佇列；`Unit.order` 留成 Dictionary，之後要佇列改成陣列）。`submit` 回傳 bool（不合法就 false，不改狀態）。

## 每個 tick 的固定順序

`SimWorld.step()`：① 敵方 AI（每 15 tick 才思考一次）→ ② 移動（`movement.gd`）→ ③ 戰鬥（`combat.gd`）→ ④ 據點與勝負（`objectives.gd`）→ ⑤ 清掉陣亡單位 → ⑥ `tick += 1`。

## 對外介面（切線的共同契約，細化段可補欄位、不可改名）

`SimWorld`（`sim/sim_world.gd`）：

- `static create(defs, switches, scenario) -> SimWorld`
- `cfg`（Dictionary，defs 與開關合併；規則每 tick 現讀，所以執行中切開關立即生效）
- `tick`、`dt`、`grid`、`units`（Array，依 id 排序）、`units_by_id`、`buildings`、`points`、`winner`（-1＝未分勝負）、`order_log`、`path_epoch`
- `submit(order) -> bool`、`step()`、`take_events() -> Array`（取走並清空）、`digest() -> int`（狀態摘要，測試比對用）

`Unit`（`sim/unit.gd`）：`id`、`team`、`kind`、`pos`、`prev_pos`、`facing`（弧度）、`radius`、`height`、`hp`、`max_hp`、`speed`、`weapons`（每項 `{kind, cd_left}`）、`order`、`path`、`path_i`、`target_id`、`suppression`、`alive`、`stuck_ticks`。

建築 `{id, kind, cell, size, team}`；據點 `{id, pos, radius, owner, progress}`；事件 `{type, ...}`，type＝`shot`（from、to、weapon）、`death`、`contact`、`capture`、`win`。

## 資料定義放哪

- `game/data/defs.gd`：tick 頻率、地圖格數、機體表、武器表、建築表、移動與戰鬥係數。**所有佔位數值只在這一檔**。
- `game/data/switches.gd`：玩法實驗開關的預設值、顯示名、熱鍵。
- `game/data/scenario.gd`：測試地圖（建築、雙方出生位置與機種、據點）。

都是回傳 Dictionary 的純腳本，不用 `.tres`。之後換 Resource／JSON 只改這三檔與 `SimWorld.create`。
