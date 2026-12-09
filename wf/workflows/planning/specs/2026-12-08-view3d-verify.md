# 3D 呈現層：驗證、畫面驗收選項、待驗證 API（第 6、8 節）

[planning](../../planning.md)｜相關：[testing](../../testing.md)

**為何仍在活文件**：「畫面驗收方式的選項」一節是 [WAIT_USER](../../../WAIT_USER.md) 開視窗截圖那條待選項的出處；使用者選定後本檔照 planning 規矩封存。

**已知限制**：Godot 的 headless 用空的繪製後端，3D 畫面出不了圖。本設計把它當前提，不去繞。

## headless 自動測試：寫死 4 條（T9–T12）

接在現有 T1–T8 後面，入口仍是 `dev/verify.ps1`（新增 `-Scope view3d`）。要加第 5 條先問使用者。

T9–T12 的內容已抽到 [2026-12-08-view3d-verify-tests.json](2026-12-08-view3d-verify-tests.json)（4 列）。欄位：`text`＝條目原文（巢狀子項與續行原樣併在同一列），依原順序。

T1 的載入清單補上新增的 `.gd`。新檢查要證明會變紅：實作時各自改壞一個常數看到 FAIL，寫進終局報告即可，不另做破壞開關。

不測（刻意）：任何繪製結果、光影、材質、輸入事件、鏡頭手感。

## 只能靠目視的項目（3D 完成後取代 `wait-user/visual` 現有 8 項中的呈現部分）

1. F2 四個鏡頭預設：透視與正交哪個對；預設仰角、距離合不合意。
2. 機體相對建築的大小感（1 格＝10 公尺）對不對。
3. 能否一眼分出陣營、三種機體、朝向、被選取者；組件化的外形可不可接受。
4. 點哪裡選哪裡：點選、框選、右鍵落點有沒有偏。
5. 擺建築時預覽格與實際落點一致，紅綠分明。
6. 鏡頭平移、縮放、旋轉順不順；會不會轉到看不懂方向。
7. 血條、曳光、選取圈、目的地標記看不看得清楚。
8. F4 切回 2D 再切回來，選取與局勢是否連續；幀率與風扇聲可不可接受。

## 畫面驗收方式的選項（待使用者選，agent 不代決定）

| 選項 | 做法 | 代價 |
|------|------|------|
| A 只由使用者目視 | 現行規則不變 | 每個畫面問題都要等使用者；來回慢 |
| B agent 開視窗截圖（**使用者傾向，尚未正式授權**）| `dev/snapshot3d.ps1` 不加 `--headless` 跑、存 PNG 後自動結束 | 會出現視窗、可能搶焦點；要改 `resources` 的螢幕規則；需約定時機（例如只在使用者不在電腦前時）|
| C 2D 快照驗邏輯、3D 只目視 | 現有 `dev/snapshot.ps1` 繼續當 agent 的眼睛 | 3D 專屬問題（材質、遮擋、鏡頭）agent 完全看不到 |
| D 不搶畫面的出圖方式 | 見下表，皆未實測 | 各有待驗證點 |

**D 群候選（只列，不實測、不下載、不上網）**

已抽到 [2026-12-08-view3d-verify-d-options.json](2026-12-08-view3d-verify-d-options.json)（4 列：D1–D4）。

欄位說明：

- `candidate`：候選（代號與做法）。
- `window_focus`：視窗／焦點。
- `network_install`：網路／安裝。
- `writes_outside`：寫 repo 外。
- `to_verify`：待驗證。

**建議**（供參考）：現在先走 C（零新授權），3D 專屬項由使用者目視；使用者確認 B 的時機後，先用一次機會驗 D1（若可行，B 的干擾降到最低）；D2、D3 要動網路與 repo 外，排最後；D4 便宜（估 150 行內），若希望 agent 在不開視窗下也能自查鏡頭與版面，可加做。

**截圖入口的設計（不論選哪個都不改 view3d）**：`dev/snapshot3d.ps1 [-Method window|movie|wsl|wire]` 與 `dev/snapshot.ps1` 對等，一律經 `dev/godot.ps1`、輸出到 `.local/snapshots3d/`。它啟動 `game/tools/snapshot3d.gd`：建世界到指定狀態（與 2D 快照同一組情境）、建 `WorldView3D`、套鏡頭預設、等幾幀、存圖、結束。「怎麼出圖」只存在於 ps1 的 `-Method` 與 `snapshot3d.gd` 的存圖那一步。未獲授權前，`window`／`movie`／`wsl` 三種方法只印 `NOT AUTHORIZED` 並 exit 2。

## 待驗證的 Godot 4.7 API

**已確認存在**（4.7.2 headless、ClassDB 查詢一次；只證明存在，不證明行為）：Node3D、Camera3D、MeshInstance3D、MultiMesh、Box／Cylinder／Capsule／Sphere／Plane／Prism／Torus／QuadMesh、ArrayMesh、ImmediateMesh、SurfaceTool、StandardMaterial3D、DirectionalLight3D、WorldEnvironment、Environment、Label3D、SubViewport；Camera3D 的 `project_ray_origin`、`project_ray_normal`、`unproject_position`、`is_position_behind`、`set_orthogonal`、`set_perspective`、`set_keep_aspect_mode`；`ArrayMesh.add_surface_from_arrays`；`Mesh.get_faces`；`Viewport.get_camera_3d`、`get_texture`。另實跑確認：headless 下可 `new()` BoxMesh、ArrayMesh、Camera3D，`Plane.intersects_ray` 可用，BoxMesh 陣列為 24 頂點。

**待驗證（行為，沒把握，不可當事實）**：

1. 自寫的 `cam_rig.ray／project` 與 Camera3D 實際投影一致（寬高比的保持方式、正交 `size` 是否＝可視高度）。
2. 繪製方式的專案設定鍵（相容繪製方式）與 `--rendering-method` 旗標；不設時的預設在本機能否啟動。
3. 材質：關閉深度測試、不受光、半透明、頂點色當底色、繪製優先序的屬性名與效果。
4. headless 下把 3D 節點加進場景樹並跑 `_process`（`--quit-after`）不報錯——T12 與冒煙測試的前提。
5. 視窗模式下 `get_viewport().get_texture().get_image().save_png()` 能存出 3D 畫面，以及要等幾幀。
6. 平行光陰影、霧的 Environment 屬性名；陰影對幀率的影響。
7. 執行中釋放一套呈現節點再建另一套（F4）不留殘影、不漏記憶體。
8. D 群表格「待驗證」欄的全部旗標與設定鍵。
