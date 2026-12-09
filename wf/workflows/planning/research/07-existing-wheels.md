# 題 7：現成輪子（內建節點與社群 addon）調查

細節：[內建盤點](07-existing-wheels-builtin.md)、[社群盤點](07-existing-wheels-community.md)。2026-12-09 查，只讀，沒有執行 Godot，也沒有下載。

## 結論

已抽到 [07-existing-wheels-conclusions.json](07-existing-wheels-conclusions.json)（5 列）。欄位：`n`＝原編號、`text`＝條目原文（巢狀子項與續行原樣併在同一列），依原順序。

## 逐項適配建議

已抽到 [07-existing-wheels-fit.json](07-existing-wheels-fit.json)（14 列）。

欄位說明：

- `wheel`：輪子。
- `project_file`：對應的本專案檔案。
- `advice`：建議（已採用／先試／不採用…）。
- `reason`：理由。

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

已抽到 [07-existing-wheels-trials.json](07-existing-wheels-trials.json)（5 列：試作 1–5）。

欄位說明：

- `no`：序。
- `trial`：試作。
- `scope`：最小範圍。
- `headless_ok`：headless 怎麼算「能用」。

## 查不到／不確定

- stable 文件是否等於 4.7；4.6、4.7 的發行說明裡導航有沒有新改動（沒讀到）。
- NavigationServer 與 PhysicsServer 在 headless 下的實際行為，要靠試作 2、3 才能確定。
- 導航多執行緒的 ProjectSettings 名稱（頁面被截斷）。
- 社群 addon 在 4.7.2 能不能跑、有沒有用 autoload 或 `class_name`，要逐個讀碼才知道。
- LimboAI 的 GDExtension 版能不能在 4.7.2 跑；Debug Draw 3D 的授權與二進位檔大小。
