> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型設計需求書（2026-12-08）

[research 索引](../research/2026-12-08-prototype-research.md)｜[decisions](../../decisions.md)｜[planning](../../planning.md)

彙總段產出，給架構設計者；**不做設計決定**。「假設」＝使用者未確認；「未驗證」＝照調查原樣。

## 1. 目標與本階段範圍

**目標**：規劃遊戲架構，並快速做出只有佔位符的可操作原型，讓使用者實際操作、判斷「玩法」與「呈現形式」對不對。

**做**：架構規劃（模組切分、模擬／呈現分離、測試入口）；可操作原型＝正方格斜俯視地圖＋佔格擺放的建築等物件＋多台機甲以連續座標移動與交戰＋即時可暫停；佔位圖全用程式生成；模擬層的 headless 自動測試。

**不做（排除法：下列以外的一律不做，要加先問）**：世界觀、劇情、文案；數值平衡（數字只求能跑）；內容填充（多關卡、多兵種、成長／改造）；定美術風格、外部素材、音效；C#／mono、第三方外掛或測試框架（需下載）；匯出發佈、多人連線。

## 2. 既定前提

### 2a. 使用者決定（權威）

- 類型：Godot 2D 即時戰略、可暫停，一堆機甲作戰；「類似超級機器人大戰，但是是即時的、類似英雄連、戰鎚40k靈魂風暴那樣」。來源：使用者原話（調度者轉述）、[AGENTS.md](../../../../AGENTS.md)。
- 視角：**正方格斜俯視**，不是等角菱形。來源：[decisions](../../decisions.md)。
- 方格只用於擺放建築等物件與判定位置；機甲移動**不受方格限制**（連續座標）。來源：[decisions](../../decisions.md)。
- 範圍：只確立玩法與呈現形式；美術不定風格，全用佔位符或程式生成（簡單 SVG／圖塊）。來源：[decisions](../../decisions.md)。
- 交付：先規劃架構，再做佔位符測試原型。來源：使用者原話（調度者轉述）。

### 2b. 使用者硬限制

測試只能 headless；盡量不用網路；不動 repo 以外的東西；注意 CPU／記憶體；git tracked 單檔 ≤ 1 MB；gpt 系模型少寫、少跑測試，只做必要的。來源：使用者指示（調度者轉述）。

### 2c. 工作假設（調度者提出、使用者未否決，**非決定**）

- 用專案根 Godot 4.7.2（非 mono）＋GDScript。
- `wf/`、`AGENTS.md` 進 git；Godot 執行檔以 `.gitignore` 排除。
- 單一 `main` 分支；commit 身分用 repo-local `justty32`（來源 WSL git 設定，見 [03-04](../research/03-04-git-and-machine.md)）。
- codex 模型：`gpt-6-astra`（≈opus）、`gpt-6-sol`（≈sonnet）。

## 3. 技術事實摘要（已驗證，細節看連結）

- Godot 4.7.2 非 mono，只有 GDScript；`--headless --script` 跑 `extends SceneTree` 腳本，`quit(n)` 的 n 即 exit code；`--check-only` 語法錯 exit 1；無 `--test`、無內建測試框架。→ [01](../research/01-godot-cli.md)
- 可用類別：TileMapLayer、TileSet、AStarGrid2D、AStar2D、NavigationRegion2D、Polygon2D、Image／ImageTexture；方格 TileSet 64x64 `map_to_local((1,0))`→(96,32)（回傳格中心）；TileMapLayer 可不進場景樹只做座標換算。→ [05](../research/05-godot-tech.md)
- AStarGrid2D 方格預設可走斜線、可設 solid 與權重，回傳**格座標**路徑；headless 實跑可用。→ [05](../research/05-godot-tech.md)
- 暫停相關：`SceneTree.paused`、`process_mode`、`Engine.time_scale`、`physics_ticks_per_second`（預設 60）存在。→ [05](../research/05-godot-tech.md)
- 程式產圖：`Image` 產圖與 `load_svg_from_string` 在 headless 可用。→ [05](../research/05-godot-tech.md)
- headless 驗不到繪圖結果、y-sort 效果、視窗輸入；NavigationRegion2D、Polygon2D 只驗存在。
- **不採用**：等角菱形相關（ISOMETRIC／DIAMOND 換算、AStarGrid2D ISOMETRIC_*）——使用者已選正方格斜俯視。
- 類型參考（SRW／CoH／DoW）全屬既有知識、未驗證。→ [06](../research/06-genre-reference.md)

## 4. 環境與流程約束

**headless 驗證範本**（PowerShell；Godot 專案目錄由架構決定）：

```powershell
& "C:\code\mine\mecha-battle\Godot_v4.7.2-stable_win64_console.exe" --headless --path "<Godot 專案目錄>" --script res://<測試腳本>.gd
```

語法 gate：同指令加 `--check-only`。目視驗收（畫面、手感）只能交使用者。

**codex**：非互動範本見 [02](../research/02-codex-cli.md)；exec 無 `-a`／`--full-auto`；未 git init 前要 `--skip-git-repo-check`。**未驗證**：exec 下怎麼設 goal、`gpt-6-sol` 在此帳號是否可用、PowerShell 下避免卡 stdin 的寫法。gpt 線少寫少跑測試。

**資源上限**：8 核／31.5 GB（當下可用 9.5 GB）；建議 agent ≤ 4、Godot headless ≤ 2、可用 < 4 GB 不加開（估計值）；本輪使用者另限「≤ 2 子 agent、不平行跑多個 Godot」，以此為準。重運算 `nice`、CPU 用量 80% 是上限（[resources](../../resources.md)）。→ [03-04](../research/03-04-git-and-machine.md)

**1 MB 限制**：Godot exe 必排除；`.godot/` 匯入快取、產生的圖檔怎麼處理留給架構。

**%APPDATA%\Godot 寫入**：headless 會寫 `app_userdata\<專案名>\logs\`、改 `editor_settings-4.7.tres`（與在跑的 mecha-srpg 編輯器共用）；`--doctool` 會刪 `%LOCALAPPDATA%` 的 doc cache。緩解方向（不決定）：接受；`--log-file` 導走（未驗證能否全避免）；self-contained 模式（未驗證，會在 repo 根產檔）；禁用 `--doctool`。

## 5. 留給架構設計者的問題

### Q1 正方格斜俯視的投影與座標

選項：俯視方格＋物件畫成帶側面（3/4）／方格在畫面上縱向壓縮模擬傾斜。事實：方格換算已驗證；「45 度」的確切意思未定（見第 6 節）。

### Q2 連續座標下的尋路、避讓與碰撞

選項：AStarGrid2D 格路徑＋平滑成連續路徑／AStar2D 自建圖／NavigationRegion2D 導航網格；單位間避讓另議。事實：AStarGrid2D 已驗證；導航網格只驗存在；單位避讓**未調查**。

### Q3 格與連續座標的互轉、建築佔格判定

格大小、建築佔多格、建築變動時尋路資料怎麼更新（AStarGrid2D `set_point_solid`／`update` 存在）。

### Q4 模擬與呈現分離（為了 headless 測試）

選項：Node 為主（需場景樹）／RefCounted 純資料模擬＋Node2D 呈現層讀狀態。事實：純腳本邏輯在 headless 可跑。

### Q5 暫停與暫停中下令

選項：`SceneTree.paused`＋`process_mode`／自管固定 tick（暫停＝不推進，可單步、快轉）／兩者並用；暫停中是否能下令、冷卻與指令佇列是否凍結。事實：API 存在；CoH／DoW 能否暫停中下令**不確定**。

### Q6 遮擋與繪製排序

`y_sort_enabled`／`y_sort_origin` 存在但效果 headless 驗不到；建築高於單位時怎麼排序。

### Q7 原型的最小玩法迴圈

候選元件（選哪些由架構定）：選取與框選、右鍵移動、攻擊與自動交戰、建築擋路／作掩體、暫停下令、勝負條件；SRW 元素（武器選擇、氣力、精神）；CoH／DoW 元素（小隊、掩體、壓制、據點資源、撤退）。取捨清單見 [06](../research/06-genre-reference.md)。

### Q8 對手

AI 對手／雙方皆玩家操控／靶子。

### Q9 專案佈局與測試入口

Godot 專案放根或子目錄；`.gitignore`；測試入口 `--script`／`--main-loop`；佔位圖 `_draw`／Polygon2D／Image／SVG。

## 6. 仍需使用者決定、但不擋進度

- 第 2c 節的工作假設要不要正式定案（GDScript、git 佈局、分支、身分、codex 模型代別）。
- Godot headless 寫 `%APPDATA%\Godot` 是否可接受（與「不動 repo 以外」衝突）；是否禁用 `--doctool`。
- codex goal：先用極小任務實測，或改用互動 TUI＋`/goal`。
- 「45 度角俯視」與「正方格斜俯視」在畫面上的確切樣貌——可由原型提供 1–2 種投影讓使用者看了再定。
- 玩法偏 SRW 還是 CoH／DoW 多少、暫停中能否下令：原型試玩後再定。
