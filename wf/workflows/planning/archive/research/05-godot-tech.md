> 封存 2026-12-09，原因：原型動工前的事實調查，2D 原型已完工；環境與指令的現行做法見 `wf/workflows/dev-env.md`、`wf/workflows/testing.md`

# 題 5：Godot 4 做這類遊戲的技術事實

[索引](2026-12-08-prototype-research.md)

本機驗證方式：`$G --headless --path <scratch>\proj --script res://api.gd`（exit 0），腳本內用 `ClassDB.class_exists／class_has_method／class_get_property_list` 與實際建立物件。

## 已驗證事實（Godot 4.7.2 本機）

- 類別存在：TileMapLayer、TileSet、**TileMap（仍在）**、AStarGrid2D、AStar2D、Polygon2D、ImageTexture、Image、Node2D、CanvasItem、SceneTree、Timer、NavigationRegion2D；**CSharpScript 不存在**（非 mono 版，見[題 1](01-godot-cli.md)）。
- TileSet：屬性 `tile_shape`、`tile_layout`、`tile_offset_axis`、`tile_size` 存在。
  - TileShape＝SQUARE, ISOMETRIC, HALF_OFFSET_SQUARE, HEXAGON
  - TileLayout＝STACKED, STACKED_OFFSET, STAIRS_RIGHT, STAIRS_DOWN, DIAMOND_RIGHT, DIAMOND_DOWN
  - TileOffsetAxis＝HORIZONTAL, VERTICAL
- TileMapLayer：`map_to_local`、`local_to_map`、`set_cell`、`get_cell_source_id`、`get_used_cells`、屬性 `tile_set`、`y_sort_origin` 存在；CanvasItem `y_sort_enabled` 存在。
- AStarGrid2D：屬性 `cell_shape`、`diagonal_mode`、`default_compute_heuristic`、`default_estimate_heuristic`、`region`、`cell_size`、`offset`；方法 `set_point_solid`、`set_point_weight_scale`、`get_id_path`、`get_point_path`、`update`、`is_dirty`。
  - CellShape＝SQUARE, ISOMETRIC_RIGHT, ISOMETRIC_DOWN
  - DiagonalMode＝ALWAYS, NEVER, AT_LEAST_ONE_WALKABLE, ONLY_IF_NO_OBSTACLES
  - Heuristic＝EUCLIDEAN, MANHATTAN, OCTILE, CHEBYSHEV
- 暫停／時間：`SceneTree.paused`、`Node.process_mode`（ProcessMode＝INHERIT, PAUSABLE, WHEN_PAUSED, ALWAYS, DISABLED）、`Engine.physics_ticks_per_second`（預設 60）、`Engine.time_scale`（預設 1.0）存在。
- 程式生成圖：`Image.create`、`create_empty`、`fill`、`set_pixel`、`save_png`、`load_svg_from_string`、`load_svg_from_buffer`、`ImageTexture.create_from_image`、CanvasItem `draw_polygon／draw_rect／draw_circle／draw_line／draw_colored_polygon` 存在。
- headless 下 `DisplayServer.get_name()` → `"headless"`。
- headless 實跑（都沒報錯）：
  - `Image.create(16,16,false,FORMAT_RGBA8)`＋`fill(RED)` → 像素 (1,0,0,1)；`ImageTexture.create_from_image` 成功，size (16,16)。
  - `Image.load_svg_from_string(<32x32 綠色圓 SVG>)` → err=0，中心像素為綠：**程式生成 SVG 佔位圖在 headless 可用**。
  - AStarGrid2D region 10x10、`cell_shape=ISOMETRIC_RIGHT`、`diagonal_mode=NEVER`、(3,0) 設 solid：`get_id_path((0,0),(6,0))` 繞過障礙；方格預設（ALWAYS）`(0,0)→(3,3)` 走斜線 4 格。回傳的是格座標。
  - TileSet `ISOMETRIC`＋`DIAMOND_DOWN`、tile_size 64x32：`map_to_local` (0,0)→(32,16)、(1,0)→(64,32)、(0,1)→(0,32)、(1,1)→(32,48)；`local_to_map((32,16))`→(0,0)。回傳格**中心**，x 軸往右下、y 軸往左下。
  - 方格 TileSet 64x64：`map_to_local((1,0))`→(96,32)。
  - TileMapLayer／TileSet 可在腳本內 new 出來只做座標換算，不必加入場景樹。
  - 未設 TileSet source 時 `set_cell` 不報錯，`get_cell_source_id` 回 0（沒有驗證 source 是否存在）。

## 未驗證／查不到

- TileMap 是否標 deprecated：doctool 輸出無說明文字，**查不到**（只知類別仍在）。
- 實際繪圖結果（draw_* 像素）、y-sort 排序效果、視窗輸入：headless 無渲染，未測。
- Polygon2D、NavigationRegion2D 行為；ImageTexture 指派給 Sprite2D 後在 headless 的行為：只驗存在。

## 憑既有知識、未在本機驗證

1. **等角菱形**（TileShape ISOMETRIC＋DIAMOND_DOWN，2:1 圖塊如 64x32）：座標換算交給 TileMapLayer（換算本機已驗證）；單位遮擋靠 `y_sort_enabled`／`y_sort_origin`；AStarGrid2D 可設 `cell_shape=ISOMETRIC_*` 使 `cell_size／offset` 與畫面對齊。邏輯軸是斜的、高度與遮擋要自行處理。
2. **正方格 3/4 斜俯視**：邏輯與尋路用方格（AStarGrid2D 預設），畫面不畫菱形、只把角色畫得帶側面；不是真 45 度。另一種折衷：邏輯用方格、只在呈現層把方格座標投影成菱形。
3. **可暫停即時**：(a) `get_tree().paused`＋`process_mode`（UI 設 ALWAYS／WHEN_PAUSED）；(b) 自管模擬時鐘：累積 delta、固定 tick 推進純資料模擬，暫停＝不推進、快轉＝多推、單步＝推一次；(c) `Engine.time_scale` 調速（影響全域）。
4. **headless 限制與分離**：headless 下沒有渲染結果、截圖、視窗與鍵鼠輸入；純 GDScript 邏輯、Image、AStarGrid2D、TileSet 座標換算、SceneTree 腳本與 exit code 可用（已驗證）。常見做法：模擬層是不依賴繪圖節點的資料與規則（RefCounted／Resource／純腳本），呈現層的 Node2D 讀模擬狀態來畫；測試只跑模擬層。
5. **佔位圖**：`_draw()` 直接畫幾何／Polygon2D 節點／`Image`＋`ImageTexture` 程式產圖／`Image.load_svg_from_string` 把 SVG 字串轉貼圖（可換陣營色）。

## 給架構設計者的選項（不下結論）

- 地圖投影：等角菱形 TileMapLayer／正方格 3/4／方格邏輯＋菱形呈現。
- 尋路：AStarGrid2D（cell_shape、diagonal_mode 四選一）／AStar2D 自建圖／NavigationRegion2D。
- 暫停：SceneTree.paused／自管固定 tick／兩者並用。
- 模擬層型別：Node 為主（好用但測試需場景樹）／RefCounted 純資料（headless 好測）。
- 佔位圖：_draw／Polygon2D／Image 產圖／SVG 字串。
- 語言：本機只有 GDScript 可用；C# 需另取 mono 版 exe（需下載，使用者決定）。
