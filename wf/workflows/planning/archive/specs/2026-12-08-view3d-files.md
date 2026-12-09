> 封存 2026-12-09，原因：3D 呈現層（V0–V3）已完工、目視已過；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-view3d-plan-contracts.md`

# 3D 呈現層：檔案清單與切線（第 7 節）

[主檔](2026-12-08-view3d-architecture.md)｜相關：[bridge](2026-12-08-view3d-bridge.md)、[verify](2026-12-08-view3d-verify.md)

約定照 [conventions](../../common/conventions.md)：每支 `.gd` ≤ 300 行、只用 `preload`、無 `class_name`、無 autoload、不放素材檔。新資料夾 `game/view3d/`，不覆蓋 `game/view/`。依賴方向：`view3d` 可 preload `data/` 與 `view/` 的共用檔；`view/` 不得 preload `view3d/`；`sim/` 兩者都不碰。

> 註（2026-12-09）：autoload 已解禁（app／view／`addons/` 可用，`game/sim/` 不取用）；`class_name` 仍禁（`addons/` 依輪子條件例外）。現行決定以 [decisions](../../decisions.md) 為準，本段保留原文。

切線順序：**V0 →（V1 ∥ V2）→ V3**。每條線只寫自己清單內的檔，清單互不重疊。

## V0 共用地基（單線先行；行為不變的抽出與加鍵）

| 路徑 | 職責 |
|------|------|
| `game/data/defs3d.gd`（新）| 3D 專用佔位數值：鏡頭預設與範圍、顏色、門檻像素、朝向平滑速率 |
| `game/data/mech_parts.gd`（新）| 三種機體的部件清單、掛點、武器外形 |
| `game/data/environments.gd`（新）| 環境定義（本輪只填 `ground`）|
| `game/view/commands.gd`（新）| 自 2D 輸入抽出的下令邏輯；唯一呼叫 `world.submit` 的地方 |
| `game/view/input_controller.gd`（改）| 改成呼叫 `commands.gd`，行為不變 |
| `game/view/keymap.gd`（改）| 加 F4、Q、E、Home、PageUp、PageDown 的動作名 |
| `game/view/hud.gd`、`game/view/projection.gd`（改）| 投影資訊行改走 `proj.hud_lines()`，2D 輸出文字不變 |
| `game/tests/verify.gd`、`dev/verify.ps1`（改）| T1 清單、T9–T12 的派發、`view3d` scope |

V0 驗收：`dev/verify.ps1` 綠燈、2D 快照 7 張與改動前相同。

## V1 純函式（鏡頭、座標、點選）

| 路徑 | 職責 |
|------|------|
| `game/view3d/coords3d.gd` | 模擬座標↔世界座標、朝向換算、取單位高度（無 `alt` 當 0）|
| `game/view3d/cam_rig.gd` | 鏡頭狀態與預設、射線／投影純函式、平移縮放旋轉、`hud_lines()` |
| `game/view3d/pick3d.gd` | 射線對地面、對包圍盒；點選、框選、建築命中 |
| `game/tests/cases_view3d.gd` | T9、T10 |

## V2 網格與材質

| 路徑 | 職責 |
|------|------|
| `game/view3d/materials3d.gd` | 依鍵值快取共用的基本形狀與純色材質 |
| `game/view3d/mech_builder.gd` | 部件清單 → 節點子樹；`summary()` 給測試 |
| `game/view3d/voxel_mesh.gd`（選配，可砍）| 體素資料 → 網格陣列 |
| `game/tests/cases_mesh3d.gd` | T11 |

## V3 場景、輸入、整合（V1、V2 完成後）

| 路徑 | 職責 |
|------|------|
| `game/view3d/world_view3d.gd` | 3D 根節點：對帳單位與建築節點、每幀套用鏡頭、收事件 |
| `game/view3d/env3d.gd` | 依環境定義建立地面有無、背景、光、霧 |
| `game/view3d/ground3d.gd` | 地面、格線、據點圓環與進度 |
| `game/view3d/markers3d.gd` | 選取圈、目的地、曳光、擺放預覽、高度垂線與落點圈 |
| `game/view3d/overlay3d.gd` | 2D 疊加層：血條、框選矩形 |
| `game/view3d/input3d.gd` | 讀輸入、操作鏡頭、經 `pick3d` 與 `commands` 下令 |
| `game/app/main.gd`（改）| `--view=2d\|3d` 與 F4 切換，建其中一套呈現節點 |
| `game/tests/cases_scene3d.gd` | T12 |
| `game/tools/snapshot3d.gd`、`dev/snapshot3d.ps1`（新）| 3D 截圖入口；出圖方式可替換，未授權的方法直接拒絕 |
| `dev/play2d.cmd`（新）| 使用者用 2D 視圖開遊戲 |
| `game/project.godot`（視需要改）| 只在細化段決定要指定繪製方式時動 |

V3 收尾另做文件對齊：`common/code-map.md` 加 view3d 一列、`testing.md` 驗證表、`wait-user/visual.md` 換成新的目視 8 項、契約檔補「3D 接縫」一節。

## 給細化段的提醒

- `game/sim/`、`game/app/sim_clock.gd` 不在任何一條線的清單內。唯一的模擬側數值調整是 `data/defs.gd` 的三個 `height`（見 [scale](2026-12-08-view3d-scale.md)），歸 V0，動之前先確認 sim 有沒有讀它。
- `world_view3d.gd` 最容易超過 300 行：對帳邏輯若膨脹，拆出 `game/view3d/unit_nodes.gd`（選配檔，歸 V3）。
- V1、V2 都不需要開視窗即可完成並自測；V3 的畫面部分依使用者選定的驗收方式（見 [verify](2026-12-08-view3d-verify.md)）寫驗收。
- 平行線各自一個工作目錄的做法、派工方式照上一輪的 dispatch 慣例。
