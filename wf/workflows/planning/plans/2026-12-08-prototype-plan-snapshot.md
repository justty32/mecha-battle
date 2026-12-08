# 原型動工：圖元清單與 headless 快照（plan 附錄）

[plan](2026-12-08-prototype-plan.md)｜[契約](2026-12-08-prototype-plan-contracts.md)｜[view spec](../specs/2026-12-08-prototype-architecture-view.md)

使用者追加（原話）：「只能headless，看看要不要先畫圖看圖，畫完再拿去headless測試」。做法：呈現層先產「繪圖指令清單」，遊戲內 `_draw` 與 headless SVG 兩個後端吃**同一份清單**，所以圖檔看到的就是遊戲會畫的東西。本檔是對 view spec 的補充；與 view spec 衝突時以本檔為準。

## 1. 圖元清單（`game/view/draw_list.gd`，純函式、不碰 Node）

- `static func build(world, clock, proj, selection, ui: Dictionary) -> Array`：回傳**已排好畫的順序**的圖元陣列，座標一律是螢幕像素。順序＝地面層 → 依 `draw_order.gd` 排序的物件層 → 疊加層 → HUD 文字。`ui` 帶 view 自己的狀態：`show_debug`、`show_occluded`、`box_rect`、`placement`（`{kind, cell, ok}` 或空）、`tracers`（未過期的 shot 事件）、`hud_lines`（`hud.gd` 的純函式產出）。
- 圖元（Dictionary，`t` 為種類）：
  - `{t: "poly", pts: PackedVector2Array, fill: Color, stroke: Color, width: float}`（`fill` 或 `stroke` 的 alpha 為 0＝不畫該部分）
  - `{t: "line", a: Vector2, b: Vector2, color: Color, width: float}`
  - `{t: "circle", c: Vector2, r: float, fill: Color, stroke: Color, width: float}`
  - `{t: "text", pos: Vector2, text: String, size: int, color: Color}`
- 橢圓、弧、血條一律在建清單時展成 `poly`／`line`（取點數放 defs）。`shapes.gd`、`draw_ground.gd`、`draw_overlay.gd` 改為**產生圖元**的純函式，不再呼叫 `draw_*`。
- `hud.gd` 提供 `static func lines(world, clock, proj, selection) -> PackedStringArray`；遊戲內 HUD 的 Label 顯示同樣的字。
- 後端 (a)：`world_view.gd` 的 `_draw()` 逐項把圖元轉成 `draw_colored_polygon`／`draw_polyline`（或 `draw_line`）／`draw_circle`／`draw_string`（字型用 `ThemeDB.fallback_font`）。HUD 文字在遊戲內由 Label 顯示，`_draw` 後端跳過 `text` 圖元以免畫兩次。
- 後端 (b)：`game/view/svg_backend.gd`：`static func to_svg(prims: Array, size: Vector2i) -> String`，`text` 輸出為 `<text>`；若 L0 驗證 SVG→PNG 不畫 `<text>`，改輸出簡單線段字（每字 ≤ 7 段，放同檔）——或只在 SVG 保留文字，二擇一由 L2 依 L0 結果定。

## 2. 快照工具

- `game/tools/snapshot.gd`（`extends SceneTree`）：建情境 → `draw_list.build` → `svg_backend.to_svg` → 寫 `<repo>/.local/snapshots/<名稱>.svg` → `Image.load_svg_from_string` → `save_png` 同名 `.png`；`quit(失敗數)`。輸出目錄由使用者參數 `--out <絕對路徑>`（兩個引數；L0 實測 `--x=C:\…` 會被 Godot 在冒號處切開）給，不寫 `user://`、不寫 `res://`。
- 情境來源兩種：`--source=fixture`（預設；用 Dictionary 假世界，照 scenario 的位置擺單位與建築，不依賴 `game/sim/`，L2 用這個）、`--source=sim`（用 `SimWorld` 跑固定 tick 數，L3 用；L2 依契約第 4 節寫好但不必能跑通）。
- `dev/snapshot.ps1 [-Source fixture|sim]`：經 `dev/godot.ps1` 跑 `--headless --path game --script res://tools/snapshot.gd -- --out <repo>\.local\snapshots --source=…`；Godot exit≠0 或輸出含 `SCRIPT ERROR`／`Parse Error` → exit 1。
- 固定 7 張（1280×720，尺寸放 defs `view.snapshot_size`）：

| 名稱 | 內容 |
|------|------|
| `start-tilt45` | 開局全景，投影 tilt45 |
| `start-tilt60` | 同上，tilt60 |
| `start-tilt30` | 同上，tilt30 |
| `start-square` | 同上，square |
| `combat` | 交戰中：曳光線、血條、兩台被選取（選取圈＋路徑線＋目的地）、HUD |
| `occluded` | 單位站在 block 北側被遮、被擋輪廓開著 |
| `placement` | 放置模式：一處可放（綠）、一處不可放（紅） |

## 3. Godot 同時只跑一個：行程鎖

- `dev/godot.ps1`（L0）啟動前以 `New-Item -ItemType Directory .local/locks/godot.lock` 取鎖（已存在＝被佔），寫 `owner`（PID、呼叫者、時間）；最多等 120 秒，仍被佔就印 `GODOT BUSY` 並 exit 75；結束時（含錯誤）只刪自己的鎖。
- 工人遇到 exit 75：等一下再跑，**不算進重跑上限**；連續 3 次 BUSY → 回 BLOCKED。殘鎖（owner 的 PID 已不在）由實作領導清，工人不碰。
- 實作領導排程：L1 驗證與 L2 快照錯開；鎖是安全網，不是排程。

## 4. 看圖

- 工人用 codex 的看圖能力打開 `.local/snapshots/*.png` 逐張檢視（L0 結果檔第 3 節會寫可不可行）。不可行 → 工人只出圖，由實作領導用自己的讀圖工具看，把意見交回下一輪。
- 自查項（對照 view spec）：格線水平／垂直、地面縱向壓縮（tilt 各預設不同、square 為正方）、建築只見頂面＋南面、機甲陰影／機身／頂面／朝向三角、遮擋順序與被擋輪廓、選取圈、HUD 文字可讀。
- 上限：**出圖＋看圖最多 3 輪**（一輪＝跑一次 `dev/snapshot.ps1` 再看全部 7 張）；3 輪後仍有問題寫進報告，不再微調。
- `.local/` 不進 git。要留給使用者當參考的只留 SVG（單檔 < 1 MB），位置見 L3 交接書。
