> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型架構：格、建築佔格、尋路、避讓

[主檔](2026-12-08-prototype-architecture.md)｜相關：[sim](2026-12-08-prototype-architecture-sim.md)

依使用者決定：方格只管「擺放物件與判定位置」，單位在連續座標上移動。

## 座標與格（`sim/grid.gd`）

- 模擬座標單位＝格。格 (i,j) 佔 x∈[i,i+1)、y∈[j,j+1)；x 向東（螢幕右）、y 向南（螢幕下）。`cell_of(pos)`＝各分量取 floor；格中心＝`(i+0.5, j+0.5)`。
- 測試地圖 48×32 格（佔位值）。地圖外一律視為實心。
- 每格三個旗標：`solid`（擋移動）、`blocks_fire`（擋火線）、`cover`（提供掩護）；另記 `occupant`（建築 id，0＝空）。
- 查詢（純函式，戰鬥、尋路、擺放共用）：
  - `circle_hits_solid(pos, r)`：圓是否壓到實心格。
  - `segment_cells(a, b)`：線段經過的格（逐格走訪）。
  - `segment_clear(a, b, r)`：半徑 r 的圓沿線段掃過是否不碰實心格（每 0.25 格取樣）。
  - `can_place(kind, cell, units)`：矩形內的格都在界內、無 occupant、沒有單位的圓壓到。

## 建築佔格

- 建築＝整數矩形 `cell`（左上格）＋`size`（幾格×幾格），種類決定寫入哪些旗標（見 [scope](2026-12-08-prototype-architecture-scope.md)）。
- 增刪建築：改格旗標 → 通知 pathfinder 同步該格 → `world.path_epoch += 1`；單位發現自己路徑的 epoch 過期就在下個 tick 重算。原型不做增量更新（地圖小，全部重算即可）。
- 建築不可破壞、不移動。

## 尋路（`sim/pathfinder.gd`）

對外只有 `find_path(from_pos, to_pos, radius) -> PackedVector2Array`（連續座標的轉折點，不含起點）與 `set_solid(cell, bool)`。

1. 內部持有一個 AStarGrid2D：region＝地圖、cell_size＝1、SQUARE；`diagonal_mode = ONLY_IF_NO_OBSTACLES`（不許切過實心格的角）。
2. 終點若在實心格，改成最近的非實心格（由內往外一圈圈找）。
3. `get_id_path` 得格路徑 → 轉成格中心 → **拉直**：從目前點往後找最遠的、`segment_clear` 成立的路徑點，直接連過去，重複到終點；最後一點換成實際目標座標（若 `segment_clear` 成立）。
4. 找不到路回傳空陣列，單位維持原地並轉為待命。

**待細化段驗證**：`ONLY_IF_NO_OBSTACLES` 的實際行為（調查只驗證過列舉值存在與預設斜走）。**退路**：改 `NEVER`（只走四向，靠拉直補回斜線）；再不行就在本檔內自寫 A*（八向、禁止切角，約 80 行），對外介面不變。

限制（寫死）：單位半徑 ≤ 0.45 格，所以一格寬的通道一定走得過，不需要「依體型膨脹障礙」。之後要大型機體，再加 clearance 圖。

## 移動與避讓（`sim/movement.gd`）

每 tick 對每台存活單位依 id 順序：

1. **目標點**：有路徑就朝 `path[path_i]`；距離 < 0.2 格就前進到下一點。ATTACK 指令時目標＝敵人位置，每 15 tick 或目標移動超過 1 格才重算路徑；進入射程且火線通暢就停下。
2. **期望速度**：朝目標方向 × `speed`；接近最後一點時線性減速（arrive）。
3. **分離**：對距離小於「兩半徑和＋0.15」的其他單位，加上遠離對方的速度修正（越近越強）；上限不超過 `speed`。
4. **積分**：`prev_pos = pos; pos += vel * dt`；`facing` 朝速度方向轉（有開火目標時朝目標）。
積分之後再做修正與收尾：

5. **硬修正**（兩輪）：圓對實心格推出（取格矩形上的最近點，推到距離＝半徑）；圓對圓重疊時沿連心線推開，移動中 vs 待命中的友軍按 0.7／0.3 分攤（開關 `friendly_push` 關掉時待命者不被推），敵對雙方各半。
6. **卡住處理**：連續 45 tick 位移總和 < 0.1 格 → 重算路徑；再 45 tick 仍卡 → 視為抵達、轉待命。
7. **抵達**：距最終點 < 0.15 格，或該點被別台佔住且自己已在 0.6 格內。

**多台同時移動的落點**：`formation_slots(center, n, spacing)` 以點擊處為中心、由內往外的方陣格點（間距 1.0 格），跳過實心處；依「單位目前位置離各落點的距離」貪婪配對。避免全員搶同一點。

鄰居查找用 O(n²) 雙迴圈（原型單位 ≤ 40 台）。之後要上百台再加空間雜湊，只動本檔。

不使用：Godot 物理（CharacterBody2D、Area2D）、NavigationServer／NavigationAgent2D 的避讓。這些未在本機驗證，且會把模擬綁到場景樹。
