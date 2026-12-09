> 封存 2026-12-09，原因：z 軸分層（Z0–Z5）已完工、目視已過；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-09-zaxis-plan-contracts.md`，升降規則以 `wf/workflows/decisions.md` 的「邊走邊升降」為準

# 題 9：z 軸分層機動——給架構師的 brief

[研究 README](README.md)｜決定：[decisions](../../decisions.md)｜舊設想：[scale spec](../specs/2026-12-08-view3d-scale.md)｜契約：[原型](../plans/2026-12-08-prototype-plan-contracts.md)、[3D](../plans/2026-12-08-view3d-plan-contracts.md)

2026-12-09 唯讀盤點 `game/`，行號以當日程式碼為準。

## 1. 目標與已定前提

設計 z 軸**最小可玩版**：單位在少數離散層間移動、作戰，畫面讀得出高度。已定：分層（xy 沿用 AStarGrid2D，≤ 4 層＋層間垂直連線，不做體素）；主玩法 xy 俯視、多數單位貼層、不需斜飛；1 格＝10 m、機體高 1.5–2.2 格；單機單人（同機可重現）；純 GDScript、跨平台、效能可犧牲；尋路避讓自寫；sim 禁 Node／autoload／亂數／`class_name`，單檔 ≤ 300 行；不做世界觀、平衡、內容、美術。

## 2. sim 現況與必改點

座標全 `Vector2`（格），格 `Vector2i`，sim 內**沒有任何 alt／層**。

- **grid.gd**：`solid/blocks_fire/cover/occupant` 以 `Vector2i` 為鍵（:7-10）；`can_place`、`segment_cells`（2D DDA :86）、`segment_clear`、`push_out`（:175,199）。
- **pathfinder.gd**：單一 `AStarGrid2D`（:5,10-17）；`find_path(from,to,radius)->PackedVector2Array` 無層資訊；`set_solid`。
- **movement.gd**：避讓對所有存活單位（`_velocity` :119）、配對推擠 i<j（step :79-81）、到達判定 xy 距離（:200-203）、`_can_attack` 2D 距離＋`segment_cells`（:142,151）、`segment_clear`（:70）、`push_out`（:78）。這幾處要決定同層／跨層規則。
- **combat.gd**：距離全 2D（:25,56,81）；`fire_clear`／`_cover_multiplier` 走 2D 格線（:65,88）；`visible_enemies` 不看層（:46）；shot 事件 `{from:Vector2,to:Vector2,weapon}`（:37）。
- **sim_world.gd**：單一 grid／pathfinder（:16-17,45-46）；`_sync_building` 只寫一個 pathfinder（:107-113）；step 順序 EnemyAI→Movement→Combat→Objectives→清死者→tick+1。
- **enemy_ai.gd** 2D 距離（:28-49）、MOVE 帶 objective.pos（:53）；**objectives.gd** 據點只看 xy（:28）。
- 決定性：無亂數；`unit_ids` 排序；同距取先者（嚴格 <）；重疊以 id 破對稱（movement:127）。

## 3. 欄位與契約（可加欄位不可改名）

- **命令**（orders.gd）：`MOVE{unit_ids,pos}`（:53-55 驗界內）、`ATTACK{unit_ids,target_id[,auto_chase]}`、`STOP{unit_ids}`、`PLACE{kind,cell,team}`、`REMOVE{building_id}`；`unit.order` 重建為 `{type:MOVE,pos}`（:74）。加選填鍵或新 type 屬「加」。`.submit(` 在 view 層只准在 `view/commands.gd`；其暫停把關只擋 MOVE/ATTACK/STOP（:19），新 type 要補。
- **Unit**（unit.gd）：`id,team,kind,pos,prev_pos,facing,radius,height,hp,max_hp,speed,weapons,order,path,path_i,target_id,suppression,alive,stuck_*,path_epoch,goal,last_target_pos,last_repath_tick`。**`height` 是機體身高**，新欄位不可重名；`stop()` 要重置新欄位。
- **digest**（sim_world.gd:116-133）：unit_state 手列 25 欄、cells 只掃單層、`cfg` 整份入 hash。新欄位不手加就不受 T8 保護；無寫死 golden 值，加入安全。
- **事件**：shot 的 from/to 為 Vector2，3D 曳光要精確需加選填高度鍵。
- **data**：defs 無層數值；scenario 只有 `units[{team,kind,pos}]`、`buildings[{kind,cell,team}]`、`points[{pos,radius}]`；字面量須放 `game/data/`。

## 4. 呈現與輸入現況、已預留鉤子

- `coords3d.unit_alt(u)`（:17-19，`u.get("alt")` 缺省 0）是呈現唯一入口，markers3d:100、overlay3d:46、pick3d:25,58、world_view3d:155,228 已用。`to_world(p,h)` 已有高度參；`unit_pos(u,alpha)`（:22）只插值 pos，alt 無插值（需 prev 值）。
- `markers3d._height_cue`（:99）：alt ≤ 0 不畫，否則落點圈＋垂線＋每 `defs3d.alt_tick`（:42＝1.0）一刻度。選取圈、MOVE 目的地、debug 路徑貼地。
- `view/keymap.gd:12` PageUp/PageDown→`alt_up/alt_down`；`input3d.gd:109` 收到後什麼都不做（佔位）；2D `input_controller._key`（:70-94）無此分支。
- `environments.gd:15-17` 只有 ground：`ref_plane`、`height_cue`、`free_height:false`，無人讀；宇宙、海底只在 scale spec 描述。
- pick3d：`ground(ray)`、`cell_at`、`building_at` 固定 y=0；`unit_at` 落空備援走 y=0（高處單位會被落點誤選）；focus 恆在 y=0。
- 2D 除錯視圖：`projection.project(pos,height)` 已有高度參；`shapes.unit()`（:80-100）、`selection`（:22,36,43,58）、`draw_overlay:20`、`draw_order` 排序鍵皆無 alt。
- `view/hud.gd:13 lines()` 2D／3D 共用，每單位一行（:30），操作說明（:33-38）無 PgUp/PgDn。

## 5. 測試相容（verify.gd T1–T12）

- T1 全 .gd 可載入：新檔要加進 verify.gd 清單。
- T2 2D 投影／排序／點選：測試 dict 無 alt，加 alt 要 `get` 容錯。
- T3 格與 PLACE：直呼 `is_solid(Vector2i)`、`occupant.get`、`can_place`、`circle_hits_solid`；層參數須選填預設 0，鍵格式不改。
- T4 繞牆、T5 六台避讓對換：**有風險**，改同層判定後單層行為須不變。
- T6 時鐘：安全。T7 掩體／擋火線：**有風險**；加 T7 類案例先問使用者。
- T8 digest 兩次相等：安全，新欄位要手加進 digest。
- T9 `to_world` 往返、ground 求交：改簽名或基準平面會破。
- T10：**`cases_view3d.gd:99` `behind["alt"]=behind_point.y` 把 alt 當世界高度**，alt 改層索引會破。
- T11 無關。T12：新節點類要進 `cases_scene3d.gd:143 _remember_nodes` 與 reset_world。
- **2D 快照**：7 張 PNG 以 SHA256 對基準，HUD 文字畫進像素，固定新行會讓 7 張全變；新行只在分層啟用時出現，或逐張說明後重建基準。
- **verify.ps1 破壞跑**：defs 改 speed=0、damage=0、cover_mult=1.0，預期 T4/T5/T7 FAIL；新 sim 案例要讀 `ctx.defs` 才被涵蓋；加測試條先問使用者；新檢查須證明會變紅。
- 行數：movement 221、world_view3d 243、grid 199，擴充要預先規劃拆檔。

## 6. 要在 spec 明確取代的舊結論

- scale spec 的「連續 `alt`＋步進 1 格、否決離散 0/1/2 層」、`alt_target`、`climb_speed/alt_max`、連續高度擋火線（射線處高度 < 建築高才擋）、「掩護只對 alt<0.5」：都以分層取代或改寫。可沿用的：1 格＝10 m、世界 +Y、`ALT` 命令雛形、PgUp/PgDn 升降、落點圈＋垂線、focus 在基準面。
- `alt` 的語意要定死（世界高度或層索引），T10:99 與 `unit_alt` 跟著走。
- 08 的 AStar3D 數字是稠密 3D，分層不適用；可沿用：障礙停用點＋`path_epoch`、拉直限頻、避讓自寫不用 RVO。
- environments 宇宙／海底的 `ref_plane/height_cue` 字串值、機體能進哪些層／環境：尚無任何文件定義。

## 7. 架構師必須回答

1. **層表示**：層數與層高放哪（defs／scenario／environment）；unit 欄位名（避開 `height`）；alt 是層索引或世界高度；插值用的 prev 值。
2. **每層尋路**：每層一個 AStarGrid2D 或共用；建築存在於哪些層、能否飛越；`_sync_building` 多層同步。
3. **層間轉換**：垂直連線在哪、耗時、轉換中狀態與能否被打；跨層路徑怎麼組。
4. **同層避讓**：異層是否互不推擠；轉換中算哪層；據點是否限同層。
5. **跨層戰鬥**：距離計不計高差；跨層火線與掩體；高低差修正（最小版可不做）。
6. **命令**：MOVE 加選填層鍵或新 type；缺省沿用當前層；驗證；PgUp/PgDn 在 3D、2D 的行為。
7. **敵 AI**：會不會換層、找敵是否計高差。
8. **呈現**：高度插值、選取／目的地圈位置、pick 高處單位、2D 視圖顯示層、HUD 新行條件。
9. **環境**：最小版只做 ground 加層，或同時開宇宙／海底與 `free_height`。
10. **相容與決定性**：單層場景下 T1–T12 與快照 hash 是否不變；digest 加哪些欄位；層迴圈固定序；拆檔方案；哪些新測試要先問使用者。
