# 題 7：現成輪子（內建節點與社群 addon）調查

細節：[內建盤點](07-existing-wheels-builtin.md)、[社群盤點](07-existing-wheels-community.md)。2026-12-09 查，只讀，沒有執行 Godot，也沒有下載。

## 結論

1. **sim 層其實已經在用輪子**：`pathfinder.gd` 就是內建 AStarGrid2D 加上自寫的路徑拉直與半徑檢查。z 軸自由機動對應的內建輪子是 **AStar3D**（RefCounted，不違反 sim 規矩），值得先試。
2. **內建導航（NavigationServer、NavigationAgent、RVO 避讓）不適合直接進 sim**，原因有三：官方標 experimental；改動要等下一個 physics frame 才生效；預設多執行緒，且沒有決定性承諾。另外，3D navmesh 只描述地面，**宇宙／海底的上下機動本來就不在它的範圍內**。
3. 開源 3D RTS 參考專案（godot-open-rts）用的正是 NavigationAgent3D 加 RVO，但它**自己補了防卡死**。換句話說，內建避讓不會讓 `movement.gd` 那套靠右繞行、卡住重算的邏輯消失。
4. 社群輪子能直接用的少。鏡頭與點選我們已有無節點版本（`view3d/cam_rig.gd`、`pick3d.gd`），比社群那些節點式 addon 更合規矩。編隊、3D 戰爭迷霧、RTS 全圖小地圖、GDScript 決定性庫都**沒找到**，確定要自己寫。
5. 呈現層可以放心用的內建項目：MultiMesh（大量單位）、程式建立的 Animation（機體動作）、SubViewport 小地圖（headless 下取不到圖，驗收只能交目視）。

## 逐項適配建議

| 輪子 | 對應的本專案檔案 | 建議 | 理由 |
|---|---|---|---|
| AStarGrid2D | `sim/pathfinder.gd` | 已採用 | 現況 |
| AStar3D | 未來的 z 軸機動（`movement.gd` 擴充）| **先試** | 純資料、headless 可跑、決定性只要自己測一次 |
| NavigationServer2D 尋路（純 Server API）| `pathfinder.gd` | 先試，**只作比較** | 想知道它能否在不掛場景樹、同機兩次結果一致的條件下跑；採用判準見下方「已定案」 |
| NavigationServer 的 RVO 避讓 | `movement.gd` 的推擠與避讓 | 先試，**只作比較** | 跟現有避讓比卡住率與決定性；參考專案證明它仍要自己補防卡 |
| NavigationAgent3D、CharacterBody3D、Area3D | sim | 不採用 | 綁場景樹與 physics step |
| NavigationServer3D navmesh | 宇宙／海底 | 不採用 | 只做地面導航，不涵蓋體積移動 |
| MultiMesh | `view3d` 的單位與網格 | **先試**（單位多於約 50 再做）| 只影響呈現；headless 能斷言實例數與 transform 資料 |
| 程式建立的 Animation、AnimationPlayer | `view3d/mech_builder.gd` | 之後再看 | 機體動作還沒排進 roadmap |
| GDQuest steering framework | `movement.gd` | 讀碼參考，不引入 | Godot 4 支援不確定，2024-09 後沒更新 |
| RTS 鏡頭與框選 addon | `cam_rig.gd`、`pick3d.gd`、`view/selection.gd` | 不採用 | 已有、合規矩；addon 是節點式，還用了 `class_name` |
| Beehave、godot-statecharts | `sim/enemy_ai.gd`（56 行）| 不採用 | 節點式，跟純資料 sim 不合；AI 規模還小 |
| LimboAI、Debug Draw 3D、Klotho | — | 不採用（使用者定案）| 需要 GDExtension 或 C#；使用者定純 GDScript |
| godot-debug-draw（純 GDScript）| 呈現層除錯 | 符合 `addons/` 條件才採用 | 只放呈現層；autoload 已解禁 |
| godot-open-rts | — | 讀碼參考 | 戰爭迷霧、小地圖的做法可以拿來參考 |

## 跟「sim 純資料、決定性、headless 可測」的衝突與折衷

| 方案 | 做法 | 代價 |
|---|---|---|
| A 維持現狀 | 內建導航只在呈現層用，或乾脆不用；sim 繼續 AStar 加自寫避讓 | 避讓與群體移動繼續自己維護 |
| B 包一層 adapter | sim 只透過一支 `sim/nav_adapter.gd` 呼叫 NavigationServer2D 的 Server API；lint 白名單只放這一支 | sim tick 跟 physics frame 綁在一起（改地圖後要延遲一個 tick 才查得到）；測試只能保證「同機可重現」；verify 要在主迴圈裡跑 physics frame；experimental API 改版的風險 |
| C 放寬規矩 | sim 改成 Node 式，用 NavigationAgent 加 RVO（open-rts 的做法）| 失去純資料的 headless 決定性測試（T3–T8 要重寫）；暫停、快轉、單步都要改成靠 SceneTree |

現行：**走 A**（試作 3 預設設定下決定性沒過，見 [08 試作結果](08-wheel-trials.md)）。C 不採用。

## 已定案（2026-12-09，見 [decisions](../../decisions.md)）

| 題 | 定案 |
|---|---|
| sim 經 adapter 用 NavigationServer（方案 B）| 試作 2、3 **全部**達到才採用：同場景跑兩次 tick 摘要 100% 相同；固定 200 組起終點路徑長度 ≤ 自寫版 105%；20 單位對穿卡住次數 ≤ 自寫版；單 tick 耗時 ≤ 自寫版 3 倍。有一項沒過就維持 A |
| 決定性要求 | 單機單人 → 同機可重現即可 |
| `addons/` 豁免 `class_name`、autoload 禁令 | 省 300 行以上自寫、純 GDScript、MIT 或相容授權、單檔 ≤ 1 MB 才豁免；sim 永不豁免 |
| GDExtension 或 C# | 不採用（使用者定案：純 GDScript、跨平台）|

## 試作順序（最多五項；都在 `.local/` 的暫存專案做，不碰 `game/`；一次只跑一個 Godot）

| 序 | 試作 | 最小範圍 | headless 怎麼算「能用」|
|---|---|---|---|
| 1 | AStar3D 體積尋路 | 10×10×5 的點格、挖幾個實心柱，算 50 組路徑 | exit 0；路徑繞過實心點；同一輸入跑兩次，結果逐點相同 |
| 2 | NavigationServer2D 純 Server 尋路 | 用與 `grid.gd` 相同的障礙產 navmesh（`NavigationMeshSourceGeometryData2D` 純陣列）；`map_create`、`region_create`，等一個 physics frame 後 `map_get_path` | 不掛任何節點就拿到非空路徑；200 組起終點跟 `pathfinder.gd` 比長度；跑兩次 hash 相同 |
| 3 | NavigationServer2D RVO 避讓 | 只開 avoidance agent（不用 navmesh），20 單位兩側對穿，固定 60 tick/s 跑 600 tick | 卡住數（10 tick 位移小於 0.1 格）跟 `movement.gd` 比較；兩次最終位置 hash 是否相同 |
| 4 | MultiMesh 畫單位 | 一個 MultiMeshInstance3D、100 個實例、per-instance 顏色 | headless 下 `instance_count`、`get_instance_transform` 與輸入一致；畫面交使用者目視 |
| 5 | 程式建 Animation | 一個 Animation，兩條軌（手臂旋轉），AnimationPlayer 播放到 0.5 秒 | `seek(0.5, true)` 之後節點 rotation 等於內插值（誤差在 1e-4 以內）|

## 查不到／不確定

- stable 文件是否等於 4.7；4.6、4.7 的發行說明裡導航有沒有新改動（沒讀到）。
- NavigationServer 與 PhysicsServer 在 headless 下的實際行為，要靠試作 2、3 才能確定。
- 導航多執行緒的 ProjectSettings 名稱（頁面被截斷）。
- 社群 addon 在 4.7.2 能不能跑、有沒有用 autoload 或 `class_name`，要逐個讀碼才知道。
- LimboAI 的 GDExtension 版能不能在 4.7.2 跑；Debug Draw 3D 的授權與二進位檔大小。
