> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型架構設計（2026-12-08）— 主檔／索引

[需求書](2026-12-08-prototype-brief.md)｜[decisions](../../decisions.md)｜[planning](../../planning.md)

架構段產出：遊戲架構＋「佔位符測試原型」的設計，給細化段寫動工計畫。重心＝讓使用者盡快實際操作，判斷**玩法**與**呈現形式**，且規則之後好改。不含世界觀、平衡、內容量、美術風格；數值全是佔位值，集中在 `game/data/`。

## 細檔

<!-- wf-nav -->
| 檔 | 內容 |
|----|------|
| [sim](2026-12-08-prototype-architecture-sim.md) | 模擬層、時間與暫停、指令流、資料定義、對外介面 |
| [move](2026-12-08-prototype-architecture-move.md) | 格與連續座標、建築佔格、尋路、避讓 |
| [view](2026-12-08-prototype-architecture-view.md) | 投影定義、高度畫法、遮擋排序、輸入與鏡頭 |
| [scope](2026-12-08-prototype-architecture-scope.md) | 原型包含／不包含、戰鬥規則、玩法實驗開關 |
| [files](2026-12-08-prototype-architecture-files.md) | 目錄佈局、檔案清單、寫碼約定 |
| [verify](2026-12-08-prototype-architecture-verify.md) | headless 驗證入口、8 條測試、使用者目視項 |
| [env](2026-12-08-prototype-architecture-env.md) | 不汙染 repo 外：Godot／codex／暫存目錄 |
| [lanes](2026-12-08-prototype-architecture-lanes.md) | 切線建議、待驗證清單、待使用者決定 |

## Q1–Q9 決策摘要

### Q1 投影與座標

**選定**：軸對齊的斜俯視。格線在螢幕上保持水平／垂直；由單一參數「仰角 θ」決定地面縱向壓縮 `sin θ` 與高度抬升 `cos θ`，預設 θ=45°；另附「方格不壓縮＋物件畫正面」模式，執行中按鍵切換。**理由**：使用者要用原型判斷呈現形式，所以做成可調。**放棄**：等角菱形（已被使用者排除）、TileMapLayer 繪圖。**換法**：只改 `view/projection.gd`。

### Q2 尋路、避讓、碰撞

**選定**：AStarGrid2D 出格路徑（包在 `sim/pathfinder.gd` 後面）→ 自寫拉直成連續路徑 → 自寫轉向＋分離＋圓形碰撞修正。**理由**：AStarGrid2D 已在本機 headless 驗證；其餘是純 GDScript，可控可測。**放棄**：NavigationRegion2D／避讓 agent（未驗證）、Godot 物理。**換法**：pathfinder 內改自寫 A*（退路已列）。

### Q3 格與連續座標、建築佔格

**選定**：模擬座標以「格」為單位（1 格＝1.0），格 (i,j) 佔 [i,i+1)×[j,j+1)；建築佔整數矩形格；增刪建築時更新格旗標並令所有路徑重算。**放棄**：像素當模擬單位、可破壞建築。**換法**：`sim/grid.gd`。

### Q4 模擬／呈現分離

**選定**：模擬層全是 RefCounted 純資料＋規則，不碰 Node、輸入、繪圖；呈現層 Node2D 每幀讀狀態用 `_draw` 畫。**放棄**：Node 為主的單位場景、autoload、`class_name` 跨檔引用。**換法**：邊界是 `SimWorld` 的公開欄位，呈現層可整個重寫。

### Q5 暫停與暫停中下令

**選定**：自管固定 tick（30 Hz）；暫停＝時鐘不產生 tick，不用 `SceneTree.paused`；支援單步與 0.5×／1×／2×。暫停中可下令（預設開，開關可關），指令立即寫入單位、下一個 tick 才生效；冷卻等一律隨 tick 凍結。**放棄**：`Engine.time_scale`。**換法**：`app/sim_clock.gd`。

### Q6 遮擋與排序

**選定**：單一 `WorldView` 自己做畫家演算法：依「地面南緣 y」排序後逐一畫；排序鍵是純函式、headless 可測。**放棄**：`y_sort_enabled`（headless 驗不到）。**換法**：`view/draw_order.gd`。

### Q7 最小玩法迴圈

**選定**：選取／框選 → 右鍵移動或攻擊 → 自動交戰 → 可暫停下令 → 擺放建築改變地形 → 殲滅或佔點分勝負。進原型：機體 3 種、武器 3 種、掩體、擋火線、據點；壓制做成預設關的開關。**放棄**：小隊、資源生產、精神／氣力、迷霧等，見 [scope](2026-12-08-prototype-architecture-scope.md)。

### Q8 對手

**選定**：簡單敵方 AI（推進／固守），與玩家走同一條下令路徑；開關可改成雙方皆由玩家操控。**放棄**：有戰術的 AI、靶子專用模式（固守即靶子）。**換法**：`sim/enemy_ai.gd`。

### Q9 專案佈局與測試入口

**選定**：Godot 專案放子資料夾 `game/`；啟動一律經 `dev/` 的包裝腳本；測試入口＝`--headless --script res://tests/verify.gd`，以 exit code 回報；佔位圖全用 `_draw`，不放任何圖檔（無匯入、無 `.import`）。**放棄**：專案放 repo 根、`--main-loop`、第三方測試框架、Image／SVG 產圖。**換法**：見 [files](2026-12-08-prototype-architecture-files.md)。

## 方案 / 取捨

1. **自己寫 vs 用引擎內建**：移動、碰撞、排序、暫停都自己寫。代價是多幾百行 GDScript 且效能普通（單位數十台足夠）；換到的是 headless 全可測、不依賴未驗證 API、規則好改。
2. **純資料模擬 vs Node 單位**：放棄編輯器裡拖拉擺單位的便利，換來模擬可在無視窗下固定 tick 重現（同輸入同結果）。
3. **程式內資料表 vs Resource／JSON**：`game/data/*.gd` 的常數字典最快能跑；內容變多時只需改載入端。
4. **原型範圍**：寧可少機制、多開關。每個借來的機制要嘛很便宜且可關，要嘛只留欄位。
5. **不汙染 repo 外**是高優先設計目標（使用者原話「盡量不要汙染到repo外的東西」），因此多一層 `dev/` 包裝腳本，見 [env](2026-12-08-prototype-architecture-env.md)。
