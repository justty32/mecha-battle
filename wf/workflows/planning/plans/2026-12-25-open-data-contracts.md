# 開放資料契約（2026-12-25 起）

[planning](../../planning.md)｜使用者要求：戰役規模、國家、城市、道途、每台的能力數都不寫死（原話在 [world](../../../world/README.md)）。只加不改；舊契約照舊有效。

## 資料表

- `game/data/` 的 `factions`、`elements`、`statuses`、`skills`、`mechs`、`scales`、`bodies`：`data()` 回 `{表名: {id: 列}}`，**加一列就多一種，不改程式**。數字是佔位。`skills`、`statuses`、`mechs` 遊戲已在讀，其餘只有 T18 讀。
- 檢查器 `game/tests/data_check.gd`：加新欄在 `SPEC`（巢狀在 `ROWS`、`OPS`）補一格；sim 做好一個動詞、形狀、數值或條件，就加進 `game/sim/effects.gd` 的 `WORDS`（全專案只有這一份），欄位加進 `KEYS`。
- 能帶多少只看兩個加總：武器 `load` ≤ 機體 `load`；技能 `draw` ≤ 核心 `output`。**不得有「最多幾招」的欄位或常數。**
- 舊武器沒寫 `load` 當 1；舊機體沒寫 `load` 不檢查。新表與 `defs.gd` 的 id 不可重複。

## 靈能與技能

- 場景單位選填：`loadout`（查 `mechs.gd` 的 `loadouts`），或直接寫 `weapons`、`core`、`skills`，直接寫的優先。超過負載或輸出、名字查不到，`create()` 報錯回 `null`。
- 場景選填 `zones: [{pos, r, dur_s, every_s, do, team, layer, who}]`：開場就在地上的區域；`team` 缺＝−1 無主，`who` 缺＝`all`。

命令與事件：

- 命令 `{type:"SKILL", unit_ids:[一台], skill, target_id 或 pos}`：不清掉現有命令。當下扣靈能、掛冷卻，下一個 tick 生效。不合法回 false、什麼都不改。
- 能不能放只問 `world.can_cast(unit_id, skill_id, target_id, pos)`：`""`＝可以，否則是原因碼 `no_skill unplayable cooldown energy blocked aim target range sight`（照這個順序查）。
- 事件：`{type:"skill", id, skill, from, to, target_id, hits, points}`（打到的 id 與當時位置，連鎖照跳的順序）、`{type:"fizzle", id, skill}`（目標已死，靈能不退）。
- 扣血一律走 `Combat.hurt`。沒有單位帶核心、場景也沒有 `zones` 時，技能、狀態、區域整段不跑，舊場景逐位元不變。
- 數字鍵 1–9 選招（第十招起用滑鼠點圖示）；實驗開關改 Ctrl+1–9，`switches.gd` 的 `hotkey` 字串不變。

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
