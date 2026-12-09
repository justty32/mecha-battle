> 封存 2026-12-09，原因：3D 呈現層（V0–V3）已完工、目視已過；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-view3d-plan-contracts.md`

# 3D 呈現層：接上模擬層、座標、共存（第 1、5 節）

[主檔](2026-12-08-view3d-architecture.md)｜相關：[camera](2026-12-08-view3d-camera.md)、[files](2026-12-08-view3d-files.md)

## 1. 模擬層需要的增補：本輪無（程式不改）

尺度帶來的佔位數值調整與 z 軸機動的後續增補清單見 [scale](2026-12-08-view3d-scale.md)；本輪 3D 呈現層不依賴它們。

- 呈現層只讀契約第 4 節已有的公開欄位：`units`（`pos`、`prev_pos`、`facing`、`radius`、`height`、`kind`、`team`、`hp`、`weapons`、`order`、`path`）、`buildings`、`points`、`grid`、`cfg`、`path_epoch`、`take_events()`。
- 高度：單位用 `unit.height`、建築用 `cfg.buildings[kind].height`，單位都是格。地面是平的（y=0），沒有地形高度；之後要做高低差再加欄位，本輪不做。
- 3D 專用數值（鏡頭預設、顏色、線寬、拖曳門檻像素等）放新檔 `game/data/defs3d.gd`（`static func data() -> Dictionary`），由 view3d 直接 preload，**不合併進 `world.cfg`**，所以 `digest` 與 T8 不受影響。`conventions` 的「字面量放 `data/defs.gd`」細化段改成「放 `game/data/`」。
- 不動 `game/sim/` 與 `app/sim_clock.gd` 任何一行。

## 座標對應（`view3d/coords3d.gd`，純函式）

- 1 格＝1.0 世界單位。模擬 (x, y)、離地高 h → `Vector3(x, h, y)`；反向取 `Vector2(v.x, v.z)`。
- 軸向：世界 +X＝模擬 +x（東）、世界 +Z＝模擬 +y（南）、世界 +Y＝上。偏航 0° 時鏡頭在南方往北看，與 2D 畫面的上北下南一致。
- 朝向：模擬 `facing` 是 xy 平面弧度。部件模型的「前方」定為本地 +X，節點 `rotation.y = -facing`。
- 格 (i, j) 的中心＝`Vector3(i + 0.5, 0, j + 0.5)`；建築佔格矩形 `cell`／`size` 的方塊中心＝`(cell.x + size.x/2, height/2, cell.y + size.y/2)`。
- 地圖範圍＝x∈[0, grid.w]、z∈[0, grid.h]。

## 固定 tick 與畫面插值

- 時鐘不變：`main.gd` 每幀 `clock.advance(delta)` 次 `world.step()`，再把 `take_events()` 轉給呈現層。
- 位置：每幀取 `alpha`（沿用 `view/draw_list.gd` 的 `interpolation(world, clock)`，暫停與單步時的處理與 2D 一致），`prev_pos.lerp(pos, alpha)`。
- 朝向：模擬沒有 `prev_facing`。呈現層對每個單位節點保存自己的顯示朝向，每幀以 `lerp_angle` 朝 `unit.facing` 逼近（速率放 defs3d）。這是純呈現狀態，不回寫模擬。
- 事件：`shot` → 產生曳光（存活 `cfg.view.tracer_s` 秒，隨真實時間消失，與 2D 相同）；`death` → 該 id 的節點在下一次對帳時移除。

## 節點結構（全部由程式建立，不新增 .tscn）

```
Main (Node, app/main.gd)
├─ WorldView3D (Node3D, view3d/world_view3d.gd)
│  ├─ Camera3D、DirectionalLight3D、WorldEnvironment
│  ├─ Ground（ground3d.gd：地面、格線、據點）
│  ├─ Buildings／Units（依 id 對帳的節點）
│  └─ Markers（markers3d.gd：選取圈、目的地、曳光、擺放預覽）
├─ Input3D (Node, view3d/input3d.gd)
├─ Overlay3D (CanvasLayer, view3d/overlay3d.gd：血條、框選矩形)
└─ HUD (CanvasLayer, view/hud.gd，與 2D 共用)
```

**對帳規則**（取代契約第 7 節「view 不得跨幀快取」在 3D 的寫法）：3D 必須留節點，所以改成「每幀對帳」——`WorldView3D._process` 比對 `world.units` 的 id 集合與自己的 `id → 節點` 表，多的建、少的刪；建築在 `world.path_epoch` 變動時整批重對；`world` 被重設（重開一局）時清空所有表與節點。節點上除了顯示朝向不存任何模擬狀態。

`WorldView3D` 對外接縫與 2D 的 `WorldView` 同名同義：欄位 `world`、`clock`、`main`、`proj`（＝`cam_rig` 實例）、`selection`（`view/selection.gd` 實例）、`show_debug`、`show_occluded`、`box_rect`、`placement`；方法 `push_events(events)`。因此 `main.gd` 與 HUD 不必分辨是哪一套。

## 5. 2D 呈現的去留：保留並共存

- **角色**：2D 是除錯視圖（路徑、半徑、格座標看得最清楚）與 headless 快照來源（`dev/snapshot.ps1` 不變）；3D 是預設畫面。
- **切換**：
  - 啟動參數：`-- --view=2d` 或 `-- --view=3d`（`OS.get_cmdline_user_args()`，預設 3d）。`dev\play.cmd` 不變即開 3D；另加 `dev\play2d.cmd` 帶 `--view=2d`。
  - 執行中按 **F4**：`main.gd` 釋放目前那套呈現節點、建另一套，重設 `world`／`clock`／`main` 欄位；把已選 id 帶過去；模擬世界與時鐘不動（不重開一局）。
  - 同時只存在一套呈現節點，不同時畫兩套（省 CPU／記憶體）。
- **共用的檔**（都留在 `game/view/`，3D 用 preload 引用）：
  - `hud.gd`：整支共用。投影資訊那一行改成呼叫 `proj.hud_lines()`（2D 的 `projection.gd` 與 3D 的 `cam_rig.gd` 各自實作；2D 輸出文字不變，所以現有快照不變），說明行由 keymap 提供的文字決定。
  - `keymap.gd`：共用，新增動作 `view_toggle`（F4）、`rot_left`（Q）、`rot_right`（E）、`cam_reset`（Home）。2D 輸入遇到不認得的動作本來就略過。
  - `selection.gd`：實例部分（`ids`、`choose`、`prune`）共用；它的靜態命中函式是 2D 投影專用，3D 改用 `view3d/pick3d.gd`。
  - `commands.gd`（新，自 `input_controller.gd` 抽出，行為不變）：可控判定、已選可控 id、右鍵下令的 MOVE／ATTACK 分組、暫停中下令的把關、建築種類輪替、依格找建築移除。2D、3D 輸入都呼叫它，`world.submit(order)` 只在這裡出現。
  - `draw_list.gd` 的 `interpolation()`：共用。
- **不共用**：`projection.gd`、`draw_order.gd`、`shapes.gd`、`draw_ground.gd`、`draw_overlay.gd`、`svg_backend.gd`、`world_view.gd`、`input_controller.gd` 的滑鼠換算部分——留給 2D。
- **抽出 `commands.gd` 的驗收**：`pwsh -NoProfile -File dev/verify.ps1` 綠燈、`dev/snapshot.ps1 -Source sim` 的 7 張圖與抽出前相同。
