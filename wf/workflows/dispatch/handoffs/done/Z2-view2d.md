# 任務：分層 2D 除錯視圖、HUD 與共用下令（shift_layer）

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。工人：codex `gpt-6-astra`（不可用依序換 `gpt-6.2-astra`、`gpt-6.1-astra`；codex 完全不能用才改 sonnet 子 agent）。**沙箱起不了 shell，verify 與快照由實作領導代跑**。前置：Z0 已 commit。與 Z1、Z3 同時跑。

## 背景與唯一目標

2D 視圖要分得出層、HUD 要顯示層，PageUp／PageDown 要經共用下令送出換層；單層時畫面與 HUD 必須逐位元不變。唯一目標：**照契約改完 `game/view/` 的 7 檔，`dev/verify.ps1 -Scope view` 回 `VERIFY OK (view)`，且 7 張 2D 快照 hash 與 Z0 的 `snap-before` 全同**。

必讀（只讀這些）：`AGENTS.md`、`wf/WORKFLOWS.md`、`wf/workflows/common/conventions.md`、`wf/workflows/common/code-map.md`、[handoffs/README](README.md)、本檔、[契約](../../planning/plans/2026-12-09-zaxis-plan-contracts.md) 第 1、5、8 節、spec [view](../../planning/specs/2026-12-09-zaxis-view.md) 第 1、2、4、5 節；實檔：可寫清單的現行檔、唯讀 `game/view/keymap.gd`、`draw_ground.gd`、`draw_order.gd`、`game/view3d/coords3d.gd` 的 `unit_alt`（缺鍵寫法範本，只讀不 preload）、`game/tests/cases_view.gd`。

## 寫死的取捨

1. 簽名寫死：`Cmds.shift_layer(world, main, clock, ids: Array, delta: int) -> void`（行為照契約第 8 節：依 id 遞增、`clampi(layer_to + delta, 0, n - 1)`、同層略過、現命令是 MOVE 送同 `pos` 帶 `layer` 的 MOVE 否則送 `LAYER`、一台一筆、n＝1 不送）；`projection.gd` 加 `static func unit_alt(u, alpha: float) -> float`＝`lerpf(prev_alt, alt, alpha)`。Z3 照此簽名呼叫，不可改。
2. `submit` 暫停把關清單加 `"LAYER"`；`order_right` 不改。
3. **缺鍵容忍**：Unit 是 Object，`get()` 只收一個參數——照 `coords3d.unit_alt` 寫法用單參數 `u.get("alt")` 再判 `null`（缺 `alt`→0.0、缺 `prev_alt`→`alt`、缺 `layer`／`layer_to`→0）；層數一律 `world.cfg.get("layer_alts", [0.0]).size()`。
4. `alt == 0` 時 `shapes.unit()` 輸出的圖元逐項與現行相同（不多不少）；HUD 只在多層才加 ` L<layer>`／` L<layer>>L<layer_to>` 與末行 `PGUP/PGDN LAYER`，單層逐字相同。
5. `game/view/` 不 preload `res://sim/`、`res://view3d/`；`.submit(` 只在 `commands.gd`。
6. Z1 未完成前無法實測升降：用手造 Dictionary 單位自查邏輯，實機留給 Z4 冒煙與目視。

## 工作

1. 寫 `commands.gd` → `projection.gd` → `shapes.gd` → `selection.gd` → `draw_overlay.gd` → `hud.gd` → `input_controller.gd`（`_key` 加 `alt_up`／`alt_down` 兩分支呼叫 `shift_layer(…, 1)`／`(…, -1)`）。逐檔自查。**少寫、只做必要的。**
2. 寫完即結束，報告寫「請求代跑 view 驗證」。你起不了 shell、不跑任何指令；可用 node_repl 讀檔。
3. 領導代跑 `pwsh -NoProfile -File dev/verify.ps1 -Scope view`；待 Z1 的 sim 檔可載入（Z1 某回合 `-Scope sim` 的 T1 PASS）後再跑 `pwsh -NoProfile -File dev/snapshot.ps1 -Source sim`，7 張 PNG 與 `.local/tmp/Z0/snap-before/` 逐張比 SHA256。以 `codex exec resume` 交回；你修。快照不同而原因在 Z1 檔，不算本線回合。
4. 本線無新檢查，無變紅步驟。

## 硬性限制

- **可寫檔案（列舉，共 7）**：`/game/view/commands.gd`、`/game/view/hud.gd`、`/game/view/projection.gd`、`/game/view/shapes.gd`、`/game/view/selection.gd`、`/game/view/draw_overlay.gd`、`/game/view/input_controller.gd`；上列檔的 `.gd.uid`；`.local/tmp/Z2/`；`.local/codex/Z2-report.md`。
- **禁區（排除法）**：上列以外所有 `game/`、`dev/` 檔，特別是 `game/view/` 的 `keymap.gd`、`draw_ground.gd`、`draw_order.gd`、`draw_list.gd`、`world_view.gd`、`svg_backend.gd`，`game/view3d/`（Z3 的）、`game/sim/`（Z1 的）、`game/data/`、`game/app/`、`game/tests/`、`game/tools/`、`game/project.godot`、`game/main.tscn`、`dev/godot.ps1`、`dev/verify.ps1`、`dev/snapshot.ps1`、`wf/`、`AGENTS.md`、`.gitignore`。不開視窗、不執行 `play*.cmd`。
- **測試上限**：新 T 0 個。不另加測試、不寫臨時測試腳本、不寫自我檢查腳本。
- **件數 gate**：要寫清單外任何檔（例如需要改 `keymap.gd` 或 `draw_ground.gd`）。**容量 gate**：任一 `.gd` > 300 行。任一觸發停下回報 BLOCKED。
- **回合上限**：總回合（含首跑）估 2、≤ 4；平行期 T1 紅燈出自他線檔不算本線回合；用盡仍紅 → BLOCKED。

## 驗收（就這 6 條）

1. 7 檔都在，每檔 ≤ 300 行。
2. `Select-String -Path game/view/*.gd,game/view3d/*.gd -Pattern '\.submit\('` 只出現在 `view/commands.gd`；`Select-String -Path game/view/*.gd -CaseSensitive -Pattern 'res://sim/|res://view3d/|class_name'` 無輸出。
3. `Select-String -Path game/view/commands.gd,game/view/projection.gd -Pattern 'static func shift_layer\(world, main, clock, ids: Array, delta: int\) -> void|static func unit_alt\(u, alpha: float\) -> float'` 恰 2 筆。
4. 最後一次 `dev/verify.ps1 -Scope view` 末行 `VERIFY OK (view)`，log 有 `PASS T1`、`PASS T2`。
5. 快照 7 張 SHA256 與 `.local/tmp/Z0/snap-before/` 全同（不同就修到同，不得以說明帶過）。
6. `git status --short -- game/data game/app game/tests game/tools game/view/keymap.gd game/view/draw_ground.gd game/view/world_view.gd dev wf AGENTS.md` 只有領導改的 `wf/` 登記檔與 Z1 的 `game/tests/cases_layers.gd`（Z1、Z3 同時段改的 `game/sim`、`game/view3d` 不計）。

**就這 6 條**，不做其他驗證。**FAIL 只用於實際失敗**；未代跑的寫「待代跑」。收線 commit `Z2: 分層 2D 與下令`。

## codex 啟動（實作領導用）

- 同 [Z1](Z1-sim.md) 末段，線名換 `Z2`（prompt `.local/codex/Z2-prompt.md`、輸出 `.local/codex/Z2-last.md`）；prompt 先 `create_goal`、未達成不結束；不禁 node_repl；寫明少寫少跑、FAIL 只用於實際失敗；**把取捨 1 的兩個簽名與契約第 8 節原文貼進 prompt**。
- 總回合（含首跑）≤ 4。一線一 thread、不 compact；回合用完即收線。

> 自查：「唯一目標」要快照全同，取捨 4 要求 `alt == 0` 與單層逐項不變，兩者一致；衝突以契約第 8 節為準。

## 完成證據（2026-12-09 收線，實作領導核；上線 10:20）

```
=== FINAL REPORT Z2 ===
STATUS: DONE
SUMMARY: 2D 除錯視圖依 alt 抬高機身並畫落點垂線、HUD 多層才顯示層別與 PGUP/PGDN 行、PageUp／PageDown 經新增的共用下令 Cmds.shift_layer 換層；單層與 alt == 0 逐位元不變，7 張快照 hash 與 Z0 全同。
FILES CHANGED:
- game/view/commands.gd、projection.gd、shapes.gd、selection.gd、draw_overlay.gd、hud.gd、input_controller.gd（修改）
ACCEPTANCE:
1. PASS — 7 檔都在：commands 79／projection 79／shapes 117／selection 80／draw_overlay 63／hud 93／input_controller 172 行。
2. PASS — `.submit(` 只命中 `view/commands.gd:23`；`game/view/*.gd` 的 `res://sim/|res://view3d/|class_name`（大小寫敏感）無輸出。
3. PASS — 簽名 Select-String 恰 2 筆（commands.gd `shift_layer`、projection.gd `unit_alt`）。
4. PASS — `dev/verify.ps1 -Scope view`：`PASS T1 (載入 19／缺 0／未建 0)`、`PASS T2 投影與排序`、末行 `VERIFY OK (view)`、0 個 SCRIPT ERROR（`.local/tmp/Z2/verify-r1.log`）。收線前完整 verify 末行 `VERIFY OK`（PASS T1–T15）。
5. PASS — Z1 檔可載入後 `dev/snapshot.ps1 -Source sim`：`SNAPSHOT OK source=sim failures=0`，7 張 SHA256 與 `.local/tmp/Z0/snap-before/` 全同（`.local/tmp/Z2/snap-r1.sha256` 對 `snap-before-recheck.sha256` diff 無輸出）。
6. PASS — `git status --short -- game/data game/app game/tests game/tools game/view/keymap.gd game/view/draw_ground.gd game/view/world_view.gd dev wf AGENTS.md` 只有 Z1 的 `?? game/tests/cases_layers.gd`（Z1 commit 前）。
NOTES: 契約無偏離。順帶處理已知問題：`hud.lines()` 以鴨子型別 `proj.get("yaw") != null` 判斷 3D，3D 下把「F2 VIEW F3 OUTLINE [/] ANGLE」換成「F2 PRESET F3 FADE [/] TILT」並多一行「HOME CAMERA RESET」；2D 輸出逐字不變（快照 hash 相同為證）。3D 的 Q/E 旋轉未列入說明行。
=== END ===
```

- 工人：codex `gpt-6-astra`，thread `01a25899-cfd7-78d2-99c0-8061cb3e9ca3`；首跑約 2 分鐘寫完 7 檔，回合 2／4（首跑＋1 次 `exec resume` 只改終局報告）；goal 有效、未空轉、未越界；報告 `.local/codex/Z2-report.md`。
- 領導親手改的程式行：無。
- 新癖好：無新觀察（照 prompt 把 `alt == 0` 走原算式、`alt != 0` 才覆寫，未改既有浮點式）。
