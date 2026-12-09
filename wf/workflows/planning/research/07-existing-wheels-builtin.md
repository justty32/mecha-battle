# 題 7a：Godot 內建節點／伺服器盤點

[主檔](07-existing-wheels.md)

來源：docs.godotengine.org/en/stable（未逐頁確認 stable＝4.7），2026-12-09 查。**沒有在本機跑過任何一項**，「headless」欄除了 AStar 以外都是推論或不確定。決定性：官方文件對下列各項**都沒有承諾**，「未保證」＝文件沒寫。

## 總表

已抽到 [07-existing-wheels-builtin.json](07-existing-wheels-builtin.json)（15 列）。

欄位說明：

- `item`：項目。
- `use`：用途。
- `experimental`：是否標 experimental。
- `headless`：headless 下可否用。
- `no_scene_tree`：免場景樹（Server API）。
- `determinism`：決定性。
- `pitfalls`：主要坑。

## 判讀（調查領導）

1. **AStarGrid2D 已經在用**：`game/sim/pathfinder.gd` 本來就是「內建 AStarGrid2D＋自寫拉直與半徑檢查」，這就是「用輪子」的現況。z 軸機動要的自由飛行路徑，對應的內建輪子是 **AStar3D**（同樣是 RefCounted，不違反 sim 規矩）。
2. **Navigation 全家**對 sim 層有三個硬衝突：標 experimental、**改動要等 physics frame**（sim tick 內無法「改地圖後立刻查」）、預設多執行緒且無決定性承諾。另有一個領域限制：3D navmesh 是表面導航，**宇宙／海底的自由上下機動它本來就不涵蓋**。
3. CharacterBody3D、Area3D、PhysicsServer 查詢都綁 physics step 或場景樹，sim 層不採用；呈現層也不需要（鏡頭、點選已有純函式版）。
4. 值得在**呈現層**用的是 MultiMesh（單位多時）、程式建 Animation（機體動作），都不影響 sim。

## 網址

已抽到 [07-existing-wheels-builtin-urls.json](07-existing-wheels-builtin-urls.json)（16 列）。欄位：`text`＝條目原文（巢狀子項與續行原樣併在同一列），依原順序。
