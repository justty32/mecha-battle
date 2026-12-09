> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型架構：呈現層（投影、高度、排序、輸入）

[主檔](2026-12-08-prototype-architecture.md)｜相關：[sim](2026-12-08-prototype-architecture-sim.md)、[scope](2026-12-08-prototype-architecture-scope.md)

## 投影定義（`view/projection.gd`，純函式）

世界點 (x, y, z)：x、y 是格座標，z 是離地高度（格）。螢幕點：

```
sx = (x * CELL_PX            - cam.x) * zoom
sy = (y * CELL_PX * ky - z * CELL_PX * kz - cam.y) * zoom
```

- 軸對齊：沒有旋轉。地面格線在螢幕上是水平線與垂直線；一格在螢幕上寬 `CELL_PX`、高 `CELL_PX*ky`。
- `CELL_PX = 64`（佔位）。
- 反算（滑鼠 → 地面，取 z=0）：`x = (sx/zoom + cam.x)/CELL_PX`，`y = (sy/zoom + cam.y)/(CELL_PX*ky)`。

兩種模式、四個預設，執行中按 F2 輪替，HUD 顯示目前值：

- **傾斜模式**（預設）：給仰角 θ（鏡頭與地面的夾角），`ky = sin θ`、`kz = cos θ`。預設 θ=45°（格寬高比 1 : 0.707）；另有 θ=60°（1 : 0.866，較平）、θ=30°（1 : 0.5，較斜）。
- **方格模式**：`ky = 1`（格在螢幕上是正方形）、`kz = 0.5`，物件只靠畫出正面來表現高度（傳統 2D RPG 的 3/4 畫法）。

`[`／`]` 微調 θ（每次 5°，限 20°–90°）。θ=90° 即正俯視，除錯用。使用者試完選定後，把預設值寫回 `data/defs.gd`。

## 高度感怎麼畫（`view/shapes.gd`，全用 `_draw` 幾何）

- **建築**（佔格矩形，高 h）：只會看到頂面與南面。先畫南面（地面南緣往上 `h*kz*CELL_PX` 的矩形，較暗），再畫頂面（整個佔格矩形上移同樣高度，較亮），加描邊。掩體類較矮（h=0.4），阻擋類較高（h=1.5）。
- **機甲**（圓形底、半徑 r、高 h）：地面陰影橢圓（半軸 r 與 r*ky）→ 機身正面矩形（寬 2r、高 `h*kz`）→ 頂面橢圓 → 頂面上一個指向 `facing` 的三角形。機種用外形區分（輕型窄而矮、重型寬而高），陣營用顏色區分。
- **據點**：地面上的圓環（橢圓），顏色＝擁有方，弧長＝佔領進度。
- 地面層另畫：格線、選取圈（地面橢圓）、移動目的地標記與路徑線、建築放置預覽（可放綠／不可放紅）。
- 疊加層：血條、開火曳光線（收到 `shot` 事件後顯示約 0.1 秒）、框選矩形。

不使用任何圖檔、TileMapLayer、Sprite2D、Polygon2D。日後換真素材時，只換 `shapes.gd` 的函式內容，排序與投影不動。

## 遮擋排序（`view/draw_order.gd`，純函式）

1. 畫的順序：地面層 → **排序後的物件層** → 疊加層。
2. 物件層每個物件的排序鍵＝它的**地面南緣 y**：建築取 `cell.y + size.y`，單位取 `pos.y`（比建築南緣多 0.001 的偏移讓貼牆單位畫在前面）。鍵小的先畫；同鍵依 x、再依 id。
3. 依據：軸對齊投影下，物件只會被「更南邊」且 x 範圍有重疊的物件擋住；佔地互不重疊時，南緣 y 的大小順序就是正確的前後順序。

站在建築北側的單位會被建築擋住：被擋的友軍／已選單位，在疊加層補畫一個半透明輪廓（開關 `F3`，預設開），避免單位「消失」。

## 節點結構（全部由 `app/main.gd` 用程式建立）

```
Main (Node2D, app/main.gd)
├─ WorldView (Node2D, view/world_view.gd)   每幀 queue_redraw，_draw 畫三層
├─ InputController (Node, view/input_controller.gd)
└─ HUD (CanvasLayer, view/hud.gd)            內含數個 Label
```

`main.tscn` 只有一個掛著 `main.gd` 的根節點。不用 Camera2D：鏡頭＝`projection` 裡的 `cam`（位移）與 `zoom`，因此滑鼠換算完全是自己的純函式。

**待細化段驗證**（低風險，只需 ClassDB 查存在）：CanvasLayer、Label、`Node2D.queue_redraw`、`CanvasItem.draw_arc`／`draw_polyline`（調查已驗證的只有 draw_polygon／rect／circle／line／colored_polygon；橢圓可用 `draw_colored_polygon` 自己取點，不必依賴未驗證函式）。

## 輸入與鏡頭（`view/input_controller.gd`＋`view/selection.gd`）

按鍵集中在 `view/keymap.gd`（直接比對按鍵碼，不在 `project.godot` 設 InputMap）：

- 左鍵點選；左鍵拖曳框選；Shift 加選。點選判定在螢幕空間：先看機身矩形與頂面，再看地面橢圓，重疊時取排序較前面（較南）的。
- 右鍵：點到敵方單位＝ATTACK，否則＝MOVE 到地面點。
- 空白鍵暫停／繼續；`.` 單步一個 tick；`-`／`=` 調速。
- WASD／方向鍵移動鏡頭；按住中鍵拖曳平移；滾輪縮放（以滑鼠位置為中心）。不做螢幕邊緣捲動。
- `B` 進入放置模式並輪替建築種類；左鍵放置、右鍵點建築移除、Esc 離開。
- `1`–`9` 切換玩法實驗開關；F1 除錯疊圖（路徑、半徑、格座標、射程圈）；F2 投影預設；F3 被擋輪廓；`R` 以目前開關重開一局。

`selection.gd` 存已選單位 id，並提供點選／框選的命中判定（只依賴 projection，可在 headless 測）。

## HUD（`view/hud.gd`）

文字即可：暫停狀態、速度、tick、投影參數；開關清單與其熱鍵、目前值；已選單位的機種、HP、武器冷卻；勝負橫幅；一行操作說明。
