> 封存 2026-12-09，原因：z 軸分層（Z0–Z5）已完工、目視已過；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-09-zaxis-plan-contracts.md`，升降規則以 `wf/workflows/decisions.md` 的「邊走邊升降」為準

# z 軸分層：呈現與輸入（3D、2D 除錯視圖、HUD）

[主檔](2026-12-09-zaxis-architecture.md)｜相關：[sim](2026-12-09-zaxis-sim.md)、[lanes](2026-12-09-zaxis-lanes.md)

原則：呈現端只讀 `alt`（世界高度，格）畫位置、讀 `layer`／`layer_to` 顯示文字；一律用 `u.get(...)` 並容忍缺鍵（測試與快照的假單位是沒有這些鍵的 Dictionary）。缺 `alt` 當 0、缺 `prev_alt` 當 `alt`、缺 `cfg.layer_alts` 當單層。

## 1. 共用：`view/commands.gd`

`submit` 的暫停把關清單由 `["MOVE", "ATTACK", "STOP"]` 加上 `"LAYER"`。

新增 `shift_layer(world, main, clock, ids: Array, delta: int) -> void`：對可控單位依 id 由小到大逐台處理，目標層＝`clampi(unit.layer_to + delta, 0, 層數 - 1)`；與 `layer_to` 相同就略過。單位目前命令是 MOVE 時，改送同 `pos`、帶新 `layer` 的 MOVE（不打斷移動）；否則送 `LAYER`。一台一筆命令（某台被拒不連累其他台）。單層場景層數為 1，所以按鍵不送任何命令，與現在相同。

`order_right` 不改：右鍵 MOVE 不帶 `layer`，各單位留在自己的層。

## 2. 輸入

`keymap.gd` 已有 PageUp→`alt_up`、PageDown→`alt_down`，不改。`input3d._key` 把這兩個分支從 `pass` 改成呼叫 `Cmds.shift_layer(..., 1)`／`(..., -1)`（`view_toggle` 維持 `pass`）；2D 的 `input_controller._key` 加同樣兩個分支。

右鍵目標點、建築擺放、鏡頭平移縮放：全部照舊取基準面 y=0。**`Pick3.ground`、`cell_at`、`building_at` 不改**，T9 不受影響。代價：透視鏡頭下，高層單位的機身與它的落點在螢幕上不重合，玩家要看落點圈下令——這正是落點圈＋垂線的用途。

點選：`Pick3.unit_at` 的包圍盒已含高度；落空時的備援圈改在**單位自身高度**的水平面上判定（2026-12-09 Z5，使用者要直接點單位本體、點地面投影不再選到高處單位；高度 0 時與舊地面備援等價）。框選照腰部投影，已含高度。

## 3. 3D 顯示

`coords3d.gd` 新增 `unit_alt_at(u, alpha) -> float`＝`lerpf(prev_alt, alt, alpha)`（缺鍵規則見檔頭）；`unit_alt(u)` 不改。以下位置把 `unit_alt(unit)` 換成 `unit_alt_at(unit, alpha)`：`world_view3d._sync_units` 的節點位置、`markers3d._height_cue`（多傳 `alpha`）、`overlay3d` 血條、`pick3d.unit_at` 與 `units_in_rect`。T10 的假單位只有 `alt`，結果不變。

高度提示沿用 `_height_cue`：`alt > 0` 時畫落點圈、垂線、每 `defs3d.alt_tick` 一刻度。層高 3 格即三個刻度，升降中刻度數隨高度變化，讀得出正在升或降。選取圈、MOVE 目的地圓盤、除錯路徑維持貼基準面。

曳光：`world_view3d.push_events` 遇 `shot` 有 `from_alt`／`to_alt` 時，端點高度用該值加機身比例高；沒有這兩鍵（T12 直接塞的事件）走現行 `_shot_point`。

環境：`space` 無地面只剩格線、`sea` 有霧，都由現有 `env3d.apply` 與 `ground3d.setup` 依資料套用。預估 `world_view3d.gd` 約 +10 行（243→約 253）、`input3d.gd` +3 行、`markers3d.gd` +3 行，都不需要拆檔。不新增節點類型，T12 的節點清單不動。

## 4. 2D 除錯視圖

目標是除錯時分得出層，不求好看。`projection.gd` 加 static `unit_alt(u, alpha) -> float`（規則同 3D，2D 不 preload `view3d/`）。

- `shapes.unit()`：腳下橢圓維持畫在 `project(pos)`（即落點）；機身矩形、頂面、箭頭改以 `alt` 為底、`alt + height` 為頂；`alt > 0` 時多畫一條落點到機身底的線。`alt = 0` 時輸出的圖元必須與現在逐項相同（不多不少）。
- `selection.gd` 的機身矩形與命中（`body_rect`、`body_hit`、`hit`、框選）四處、`draw_overlay.gd` 血條：高度參數加 `alt`。
- `draw_order.gd` 排序不改（仍只看平面 y）；高低單位重疊時的先後不保證，除錯視圖可接受。
- `draw_ground.gd` 的選取圈、射程圈、路徑、目的地貼基準面，不改；它讀 `u.order.pos` 前已判斷 `type == "MOVE"`，`LAYER` 命令不會出錯。

## 5. HUD（`view/hud.gd` 的 `lines()`，2D／3D 共用）

**只在多層場景**（`current_world.cfg.get("layer_alts", []).size() > 1`）才有以下變化；否則輸出與現在逐字相同，7 張 2D 快照的 PNG hash 不變。

- 每台已選單位那行尾端加 ` L<layer>`；升降中顯示 ` L<layer>>L<layer_to>`。
- 操作說明多一行 `PGUP/PGDN LAYER`，加在現有最後一行之後。

HUD 版面寬度與行高不動。多層場景已選多台時行數變多屬既有行為。

## 6. 目視項（交使用者，登記到 wait-user/visual）

1. `dev\play-space.cmd` 開啟後看得到第 1 層單位懸在格線上方，有落點圈與垂線。
2. 選一台按 PageUp／PageDown，機身平滑升降、刻度數跟著變。
3. 命令第 0 層單位越過牆：它先升、越牆、（PageDown 後）降下。
4. 高層單位打得到牆後的低層敵人，低層對低層隔牆打不到。
5. F4 切 2D，高層單位機身抬高並有垂線；HUD 該單位行尾有 `L1`。
6. `dev\play-sea.cmd`：有海床與霧，其餘同上。
7. 不帶旗標的 `dev\play.cmd` 畫面與操作和之前一樣，PageUp／PageDown 無作用。
