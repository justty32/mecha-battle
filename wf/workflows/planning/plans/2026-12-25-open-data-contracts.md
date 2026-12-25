# 開放資料契約（2026-12-25 起）

[planning](../../planning.md)｜使用者要求：戰役規模、國家、城市、道途、每台的能力數都不寫死（原話在 [world](../../../world/README.md)）。只加不改；舊契約照舊有效。

## 資料表

- `game/data/` 的 `factions`、`elements`、`statuses`、`skills`、`mechs`、`scales`、`bodies`：`data()` 回 `{表名: {id: 列}}`，**加一列就多一種，不改程式**。數字是佔位。目前只有 T18 讀。
- 檢查器 `game/tests/data_check.gd`：加新欄在 `SPEC`（巢狀在 `ROWS`、`OPS`）補一格；sim 做好一個動詞、形狀、數值或條件，就加進 `SUPPORTED`。
- 能帶多少只看兩個加總：武器 `load` ≤ 機體 `load`；技能 `draw` ≤ 核心 `output`。**不得有「最多幾招」的欄位或常數。**
- 舊武器沒寫 `load` 當 1；舊機體沒寫 `load` 不檢查。新表與 `defs.gd` 的 id 不可重複。

## 不動單位

- 場景單位選填 `anchored`（bool，預設 false）：不走路、不升降、不被推，照常開火挨打並擋住別人；`ATTACK` 保留、等目標進射程；`MOVE`、`LAYER` 混選時略過它，全是不動單位就回 false。
- `host_id`（int，預設 0＝獨立）：所屬巨體 id，目前只記錄。
- 推不推得動只在 `game/sim/separation.gd` 判斷。

## 多方陣營

- 場景選填：`sides: [{control: "player"|"ai"|"none", …}]`（team＝第幾項，缺＝玩家對 AI 兩方）、`hostile: [[a, b], …]`（缺＝各方互為敵）、`map_size: Vector2i`（缺＝defs 的值）。不合法時 `SimWorld.create()` 報錯並回 `null`。
- 敵我一律問 `world.hostile(a, b)`，不得比 team 是否相同；誰下令一律問 `world.controls(team)`。
- 共同勝利讀 `world.winners`（升序）；`winner`＝第一個，`win` 事件格式不變。
- 盟友同站不算爭奪、不搶對方的點；`control: "none"` 不下令，但射程內仍開火。
- 還沒有：戰鬥中改變敵我（倒戈）。

## 陣營色與場景名單

- 陣營色唯一來源是 `game/data/defs3d.gd` 的 `team_color(team)`，2D 與 3D 共用；場景 `sides[i].color` 可省，沒填用預設色序。
- `--scenario` 的名單在 `game/data/scenarios.gd`，加一列就多一個場景。
- 畫面判斷玩家方與敵我，只經 `game/view/commands.gd` 的 `is_player`、`is_hostile`。
