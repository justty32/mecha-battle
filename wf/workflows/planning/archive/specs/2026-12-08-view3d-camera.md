> 封存 2026-12-09，原因：3D 呈現層（V0–V3）已完工、目視已過；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-view3d-plan-contracts.md`

# 3D 呈現層：鏡頭與輸入（第 2、4 節）

[主檔](2026-12-08-view3d-architecture.md)｜相關：[bridge](2026-12-08-view3d-bridge.md)、[verify](2026-12-08-view3d-verify.md)

## 2. 鏡頭（`view3d/cam_rig.gd`，RefCounted，不碰節點）

狀態（數值都放 `data/defs3d.gd`，以下是佔位預設）：

| 欄位 | 意義 | 預設 | 範圍／步進 |
|------|------|------|-----------|
| `focus` | 鏡頭注視的地面點（模擬座標，格）| 地圖中心 | 限制在地圖範圍內 |
| `yaw` | 偏航（度）；0＝從南往北看 | 0 | 任意；Q／E 每秒 90° |
| `pitch` | 仰角（度）＝視線與地面夾角；90＝正俯視 | 55 | 30–89（以俯視為主）；`[`／`]` 每次 5 |
| `distance` | 鏡頭到 `focus` 的距離（格）| 28 | 8–60；滾輪每格 ×1.1 |
| `mode` | `persp` 或 `ortho` | `persp` | F2 輪替預設 |
| `fov` | 透視的垂直視角（度）| 35 | 固定 |

- 鏡頭位置＝`focus` 沿視線反方向退 `distance`；視線方向由 `yaw`、`pitch` 決定，上方向＝世界 +Y（`pitch`＝89 上限避免退化）。
- **正交與透視等比例**：正交的可視高度 `size = 2 × distance × tan(fov/2)`。因此切換模式時，`focus` 所在平面上的物體大小不變，使用者比較的只有「有沒有透視收斂」。
- **預設組**（F2 輪替，HUD 顯示名稱）：`persp55`（預設）、`ortho55`、`ortho-iso`（正交、偏航 45°、仰角 35°，傳統等角樣貌）、`top`（正交、仰角 89°，除錯用）。使用者試完選定後把預設寫回 defs3d。
- **純函式**（headless 可測，不需 Camera3D）：
  - `ray(screen: Vector2, viewport: Vector2) -> Dictionary`（`origin`、`dir`）：透視＝從鏡頭位置穿過該像素；正交＝起點在近平面上平移、方向固定。垂直方向固定視角（保持高度），水平依寬高比。
  - `project(point: Vector3, viewport: Vector2) -> Dictionary`（`pos: Vector2`、`visible: bool`）：`visible`＝在鏡頭前方。
  - `transform() -> Transform3D`、`ortho_size() -> float`、`hud_lines() -> PackedStringArray`。
- `WorldView3D` 每幀把 `cam_rig` 的 transform、模式、`fov`／`size` 寫到 Camera3D 節點；Camera3D 只負責畫，不拿來算滑鼠。
- **一致性保險**：除錯顯示（F1）開啟時，對螢幕四角與中心比較 `cam_rig.ray()` 與 `Camera3D.project_ray_origin／project_ray_normal`，把最大角度誤差印在 HUD 除錯行。這是視窗內才有的檢查，headless 不跑。

鏡頭操作：

- 平移：WASD／方向鍵沿「螢幕的右／前」在地面上移動 `focus`（速度與 `distance` 成正比，維持同樣的螢幕速度）；按住中鍵拖曳＝抓住地面（讓按下時滑鼠下的地面點保持在滑鼠下）。
- 縮放：滾輪改 `distance`，並修正 `focus` 使滑鼠下的地面點不動。
- 旋轉：Q／E 繞 `focus` 轉偏航；`[`／`]` 調仰角；Home 回到目前預設的初值。
- 不做螢幕邊緣捲動、不做鏡頭跟隨。

## 4. 輸入（`view3d/input3d.gd`＋`view3d/pick3d.gd`）

單一路徑不變：輸入節點 → `view/commands.gd` → `world.submit(order)`。鍵位沿用 `view/keymap.gd`（空白暫停、`.` 單步、`-`／`=` 調速、`B` 建造、Esc 取消、`X` 停止、`R` 重開、F1 除錯、F2 鏡頭預設、F3、`1`–`9` 九個實驗開關），新增 Q／E／Home／F4。F3 在 3D 的意義改為「建築半透明」（預設關），用來看被擋住的單位。

`pick3d.gd` 全是純函式（輸入射線與資料，回傳值；不讀 Input、不碰節點）：

- **地面點**：`ground(ray) -> Dictionary`（`hit: bool`、`pos: Vector2`）。射線與平面 y=0 求交；射線平行或背向地面時 `hit=false`，呼叫端略過這次操作。
- **點選單位**：`unit_at(ray, units, alpha) -> int`。每個存活單位取軸對齊包圍盒（中心＝插值位置，半寬＝`radius`，高＝`height`），做射線對盒求交，取最近者；全都沒中時，若地面點落在某單位 `radius × 1.5` 內就取最近的那台；仍無則 -1。同距離取 id 小者。
- **框選**：`units_in_rect(rect, units, rig, viewport, alpha) -> Array`。單位的「腰部點」（插值位置、高 `height/2`）投影到螢幕，`visible` 且落在矩形內（矩形先向外擴該單位半徑的螢幕投影長度）就算選到。拖曳距離小於門檻（defs3d，佔位 6 像素）視為點選。
- **右鍵下令**：先 `unit_at`；點到敵方 → ATTACK，否則取地面點 → MOVE。分組與暫停把關在 `commands.gd`。
- **建築擺放的格吸附**：地面點 → `world.grid.cell_of(pos)` 得左上角格；預覽佔 `cfg.buildings[kind].size` 的格；可否擺放＝`world.grid.can_place(kind, cell, world.units)`；左鍵送 PLACE。
- **移除建築**：`building_at(ray, buildings, cfg) -> int`，射線對各建築方塊求交取最近；沒中再退回「地面點所在格屬於哪棟」。右鍵（擺放模式中）送 REMOVE。
- **HUD 面板區**：滑鼠在 `Hud.layout(...).panel` 內時不處理地圖操作（與 2D 相同）。
- 可控判定（只能選己方；開關 `enemy_mode` 為 `player` 時可選敵方）與 2D 相同，來源是 `commands.gd`。

`input3d.gd` 只做三件事：讀事件與按住的鍵、改 `cam_rig`、把滑鼠位置交給 `pick3d` 後呼叫 `commands`。它不直接寫 `world`。
