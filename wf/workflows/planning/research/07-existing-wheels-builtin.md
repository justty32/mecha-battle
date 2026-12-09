# 題 7a：Godot 內建節點／伺服器盤點

[主檔](07-existing-wheels.md)

來源：docs.godotengine.org/en/stable（未逐頁確認 stable＝4.7），2026-12-09 查。**沒有在本機跑過任何一項**，「headless」欄除了 AStar 以外都是推論或不確定。決定性：官方文件對下列各項**都沒有承諾**，「未保證」＝文件沒寫。

## 總表

| 項目 | 用途 | experimental | headless | 免場景樹（Server API）| 決定性 | 主要坑 |
|---|---|---|---|---|---|---|
| AStarGrid2D／AStar2D／AStar3D | 格／圖尋路 | 否 | **可（題 5 已驗）** | 可，RefCounted | 同機可重現（純演算法）；平手路徑規則文件沒寫 | `update()` 會清空點資料；`jumping_enabled` 開啟後權重失效；不可達目標加 partial path 可能很慢 |
| NavigationServer2D/3D | navmesh 尋路、避讓的底層 | **是** | 不確定 | 可：`map_create`、`region_create`、`agent_create` | 未保證；預設用 threadpool | 改動要等**下一個 physics frame** 同步才生效；`map_force_update` 已 deprecated |
| NavigationRegion＋NavigationMesh 烘焙 | 從幾何產 navmesh | 烘焙 API 沒標 | 不確定 | 可：`NavigationMeshSourceGeometryData*` 純陣列填入，再 `bake_from_source_geometry_data` | 未保證 | parse 場景樹那一步必須在主執行緒；3D navmesh 只描述**可走的表面**，不涵蓋自由飛行的體積 |
| NavigationAgent＋RVO 避讓 | 群體避讓 | **是** | 不確定 | 節點要掛樹；Server 有 `agent_*` | 不宜假設決定性 | 沒設 target 時 safe_velocity 恆為 0；避讓不看 navmesh，會把單位推出可走區；對頭相撞分不開邊；路徑太常重算會抖 |
| NavigationObstacle | 動態／靜態障礙 | 不確定 | 不確定 | Server 有 `obstacle_*` | 未保證 | 靜態（頂點）障礙只對 2D 避讓有效；carve 不考慮 agent 半徑 |
| NavigationLink | 跨區連接點 | **是** | 不確定 | Server 有 `link_*` | 未保證 | 端點會吸附到最近的多邊形 |
| CharacterBody3D | 物理移動 | 否 | 不確定 | 否 | 未保證 | 只能在 `_physics_process` 內用；4.6 起新專案預設 Jolt（我們是從 4.7 建的，引擎沒驗）|
| PhysicsDirectSpaceState3D | 射線、形狀查詢（點選）| 否 | 不確定 | 文件說可自建 space，細節頁被截斷，不確定 | 未保證 | 要先有碰撞形狀；我們的 `view3d/pick3d.gd` 已用純幾何求交 |
| Camera3D | 射線、投影 | 否 | 不確定 | 否（要 Viewport）| 純數學 | **沒有官方 RTS 鏡頭**；我們的 `view3d/cam_rig.gd` 已是無節點鏡頭 |
| MultiMesh／MultiMeshInstance3D | 大量同型網格 | 不確定 | 資料可設，**畫不出來**（dummy 渲染器）| 可（RenderingServer）| 只影響呈現 | `use_colors`、`use_custom_data` 必須在 `instance_count` 為 0 時設；顏色要材質開 vertex color |
| AnimationPlayer／AnimationTree | 動畫 | 否 | 不確定 | 否 | 只影響呈現 | `Animation` 可純程式建（add_track、insert_key）|
| GridMap | 3D 方格擺件 | 否 | 不確定 | 否 | 靜態 | 必須有 MeshLibrary；程式產 MeshLibrary 可不可行文件沒寫 |
| Area3D | 範圍偵測 | 否 | 不確定 | 否 | 未保證 | 重疊清單在 physics step 才更新，移動後立刻查會拿到舊值 |
| SubViewport | 小地圖、子畫面 | 否 | **取不到圖** | 否 | 只影響呈現 | headless 不渲染；驗收只能改用資料斷言 |
| 3D physics interpolation | 固定步長畫面平滑 | 預設關 | 不確定 | 不確定 | 只影響呈現 | 1–2 tick 延遲；我們已用 `prev_pos→pos` 插值 |

## 判讀（調查領導）

1. **AStarGrid2D 已經在用**：`game/sim/pathfinder.gd` 本來就是「內建 AStarGrid2D＋自寫拉直與半徑檢查」，這就是「用輪子」的現況。z 軸機動要的自由飛行路徑，對應的內建輪子是 **AStar3D**（同樣是 RefCounted，不違反 sim 規矩）。
2. **Navigation 全家**對 sim 層有三個硬衝突：標 experimental、**改動要等 physics frame**（sim tick 內無法「改地圖後立刻查」）、預設多執行緒且無決定性承諾。另有一個領域限制：3D navmesh 是表面導航，**宇宙／海底的自由上下機動它本來就不涵蓋**。
3. CharacterBody3D、Area3D、PhysicsServer 查詢都綁 physics step 或場景樹，sim 層不採用；呈現層也不需要（鏡頭、點選已有純函式版）。
4. 值得在**呈現層**用的是 MultiMesh（單位多時）、程式建 Animation（機體動作），都不影響 sim。

## 網址

- NavigationServer3D：https://docs.godotengine.org/en/stable/classes/class_navigationserver3d.html
- 用 Server API 導航：https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationservers.html
- navmesh 烘焙：https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationmeshes.html
- NavigationAgent 與避讓：https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationagents.html
- NavigationObstacle：https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationobstacles.html
- 論壇「NavigationServer2D 是否決定性」（非官方）：https://forum.godotengine.org/t/is-navigationserver2d-pathfinding-deterministic/142677
- AStarGrid2D／AStar3D：https://docs.godotengine.org/en/stable/classes/class_astargrid2d.html 、https://docs.godotengine.org/en/stable/classes/class_astar3d.html
- Jolt：https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html 、https://godotengine.org/releases/4.6/
- PhysicsDirectSpaceState3D：https://docs.godotengine.org/en/stable/classes/class_physicsdirectspacestate3d.html
- Camera3D：https://docs.godotengine.org/en/stable/classes/class_camera3d.html
- MultiMesh：https://docs.godotengine.org/en/stable/classes/class_multimesh.html
- Animation：https://docs.godotengine.org/en/stable/classes/class_animation.html
- GridMap：https://docs.godotengine.org/en/stable/classes/class_gridmap.html
- Area3D：https://docs.godotengine.org/en/stable/classes/class_area3d.html
- SubViewport：https://docs.godotengine.org/en/stable/classes/class_subviewport.html
- physics interpolation：https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/physics_interpolation_introduction.html
