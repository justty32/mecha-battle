# 小隊單位：跨線契約（計畫附檔）

[planning](../../planning.md)｜前輪：[原型契約](2026-12-08-prototype-plan-contracts.md)、[3D 契約](2026-12-08-view3d-plan-contracts.md)、[z 軸契約](2026-12-09-zaxis-plan-contracts.md)

本檔是小隊單位（SQ，2026-12-10）的現行契約；**可加欄位不可改名**。設計、工作單與驗收證據在 `.local/tmp/SQ/`（不進 git）。

## 1. sim

- `Unit.squad_id: int`：`SimWorld.create` 建完單位後由 `Squads.enroll` 填；0＝未編隊。
- `SimWorld.squads: Dictionary`（squad_id → 存活成員 id 升序，只查表、不決定迭代順序）、`SimWorld.next_squad_id: int`（從 1 起、不重用）；陣亡時 `Squads.bury` 移出，隊空即刪。
- `digest()`：unit_state 每列尾加 `squad_id`，hash 陣列尾加 `squads, next_squad_id`；`tools/trace.gd` 不呼叫 `digest()`，基準不受影響。
- `Squads.assign(world, selected, center, layer)` 取代 `orders.gd` 的 `Movement.assign_slots` 呼叫：只有「≥2 隊且有一隊 ≥2 台」才走小隊方塊陣形（隊間多 `move.squad_gap` 格），否則第一個 return 原樣呼叫 `Movement.assign_slots`；擠不下也退回平鋪。
- 本輪未加任何指令型別、事件型別、order 鍵；戰鬥、敵 AI、勝負仍逐機甲。

## 2. data 與場景

- scenario 選填鍵 `units[].squad`：int 或非空 String；同陣營同標籤＝同隊；缺鍵或無效＝自成一隊（預設場景即每台一隊，trace 逐位元不變）。
- `defs.move.squad_gap`；`defs3d.colors.squad`、`defs3d.squad_pad`。
- `data/scenario_squads.gd`：`--scenario=squads`（18 台，含多台隊與單台隊，單層）；使用者入口 `dev\play-squads.cmd`。

## 3. view／view3d

- `SquadsView.expand(world, ids)`：把點選／框選結果展開成整隊存活成員（升序）；`SquadsView.groups(world, ids)`：分組不展開。view 讀 `squad_id` 一律 `u.get()`，null 或 ≤0 視為不屬小隊。
- 選取仍存機甲 id；3D 仍一機一 `Unit_<id>` 節點（冒煙 `nodes==units` 不變）；隊環在 `markers3d`，HUD 在隊首成員處印 `SQ` 行（全部單台隊時輸出與舊版逐字相同）。
- 暫停中下令沿用 `view/commands.gd` 的把關（開關 `orders_while_paused`）；**日後新增單位類指令型別，必須同步加進該把關清單**。
