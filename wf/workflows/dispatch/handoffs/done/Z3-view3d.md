# 任務：分層 3D 顯示（高度內插、高度提示、曳光高度、PageUp／PageDown 換層）

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。工人：codex `gpt-6-astra`（不可用依序換 `gpt-6.2-astra`、`gpt-6.1-astra`；codex 完全不能用才改 sonnet 子 agent）。**沙箱起不了 shell，verify 與冒煙由實作領導代跑**。前置：Z0 已 commit。與 Z1、Z2 同時跑。

## 背景與唯一目標

3D 呈現要讀 sim 的 `alt` 畫出層高與升降過程，PageUp／PageDown 經 Z2 的共用下令換層；單層時畫面行為不變。唯一目標：**照契約改完 `game/view3d/` 的 6 檔，`dev/verify.ps1 -Scope view3d` 回 `VERIFY OK (view3d)` 且 T9–T12 PASS，3D 冒煙 `SMOKE OK`**。

必讀（只讀這些）：`AGENTS.md`、`wf/WORKFLOWS.md`、`wf/workflows/common/conventions.md`、`wf/workflows/common/code-map.md`、[handoffs/README](README.md)、本檔、[契約](../../planning/plans/2026-12-09-zaxis-plan-contracts.md) 第 1、6、8 節、spec [view](../../planning/specs/2026-12-09-zaxis-view.md) 第 2、3 節；實檔：可寫清單的現行檔、唯讀 `game/view/commands.gd`、`game/view/keymap.gd`、`game/data/defs3d.gd`、`game/tests/cases_view3d.gd`、`cases_scene3d.gd`。

## 寫死的取捨

1. 簽名寫死：`coords3d.gd` 加 `static func unit_alt_at(u, alpha: float) -> float`＝`lerpf(prev_alt, alt, alpha)`，**`unit_alt(u)` 不改**；`markers3d._height_cue(unit, point, radius, color, alpha)` 加末參 `alpha`；呼叫 Z2 的 `Cmds.shift_layer(world, main, clock, ids: Array, delta: int) -> void`（照簽名寫，不自己實作）。
2. 把 `unit_alt(unit)` 換成 `unit_alt_at(unit, alpha)` 的位置只限 view spec 第 3 節列的：`world_view3d._sync_units` 節點位置、`_height_cue`、`overlay3d` 血條、`pick3d.unit_at` 與 `units_in_rect`。`Pick3.ground`、`cell_at`、`building_at` 不改。
3. **缺鍵容忍**：Unit 是 Object，`get()` 只收一個參數——照 `coords3d.unit_alt` 寫法單參數 `u.get("prev_alt")` 再判 `null`（缺 `prev_alt`→`alt`、缺 `alt`→0.0）。T10 假單位只有 `alt`，結果須不變。
4. 曳光：`world_view3d.push_events` 遇 `shot` 有 `from_alt`／`to_alt` 時端點高度用該值加機身比例高，沒有就走現行 `_shot_point`。
5. `input3d._key` 的 `alt_up`／`alt_down` 改呼叫 `Cmds.shift_layer(…, 1)`／`(…, -1)`，`view_toggle` 維持 `pass`。不新增節點類型（T12 節點清單不動）；`world_view3d.gd` 超 300 行 → BLOCKED，不拆檔。
6. `game/view3d/` 不 preload `res://sim/`、無 `class_name`、不直接 `submit`。

## 工作

1. 寫 `coords3d.gd` → `pick3d.gd` → `markers3d.gd` → `overlay3d.gd` → `world_view3d.gd` → `input3d.gd`。逐檔自查。**少寫、只做必要的。**
2. 寫完即結束，報告寫「請求代跑 view3d 驗證」。你起不了 shell、不跑任何指令；可用 node_repl 讀檔。
3. 領導代跑（**須等 Z2 的 `commands.gd` 已有 `shift_layer`**，否則 `input3d.gd` 載入失敗，不算本線回合）：`pwsh -NoProfile -File dev/verify.ps1 -Scope view3d`；冒煙需 Z1、Z2 檔可載入後才跑：`pwsh -NoProfile -File dev/godot.ps1 --headless --path game -- --smoke-frames=120`（自加逾時）。以 `codex exec resume` 交回；你修。
4. 本線無新檢查，無變紅步驟。

## 硬性限制

- **可寫檔案（列舉，共 6）**：`/game/view3d/coords3d.gd`、`/game/view3d/pick3d.gd`、`/game/view3d/markers3d.gd`、`/game/view3d/overlay3d.gd`、`/game/view3d/world_view3d.gd`、`/game/view3d/input3d.gd`；上列檔的 `.gd.uid`；`.local/tmp/Z3/`；`.local/codex/Z3-report.md`。
- **禁區（排除法）**：上列以外所有 `game/`、`dev/` 檔，特別是 `game/view3d/` 的 `cam_rig.gd`、`env3d.gd`、`ground3d.gd`、`materials3d.gd`、`mech_builder.gd`，`game/view/`（Z2 的）、`game/sim/`（Z1 的）、`game/data/`、`game/app/`、`game/tests/`、`game/tools/`、`game/project.godot`、`game/main.tscn`、`dev/godot.ps1`、`dev/verify.ps1`、`wf/`、`AGENTS.md`、`.gitignore`。不開視窗、不執行 `play*.cmd`、不跑 `dev/snapshot3d.ps1`。
- **測試上限**：新 T 0 個。不另加測試、不寫臨時測試腳本、不寫自我檢查腳本。
- **件數 gate**：要寫清單外任何檔。**容量 gate**：任一 `.gd` > 300 行（`world_view3d.gd` 現 243、`input3d.gd` 219）。任一觸發停下回報 BLOCKED。
- **回合上限**：總回合（含首跑）估 2、≤ 4；平行期 T1 紅燈或冒煙錯誤出自他線檔不算本線回合；用盡仍紅 → BLOCKED。

## 驗收（就這 5 條）

1. 6 檔都在，每檔 ≤ 300 行。
2. `Select-String -Path game/view3d/*.gd -CaseSensitive -Pattern 'res://sim/|class_name|\.submit\('` 無輸出；`Select-String -Path game/view3d/coords3d.gd -Pattern 'static func unit_alt_at\(u, alpha: float\) -> float|static func unit_alt\(u: Variant\) -> float'` 恰 2 筆。
3. 最後一次 `dev/verify.ps1 -Scope view3d` 末行 `VERIFY OK (view3d)`，log 有 `PASS T1`、`PASS T9`–`PASS T12`。
4. 3D 冒煙印 `SMOKE OK view=3d`，log 無 `SCRIPT ERROR`／`ERROR:`。
5. `git status --short -- game/data game/app game/tools game/view3d/cam_rig.gd game/view3d/env3d.gd game/view3d/ground3d.gd dev wf AGENTS.md` 只有領導改的 `wf/` 登記檔（Z1、Z2 同時段改的 `game/sim`、`game/view`、`game/tests` 不計）。

**就這 5 條**，不做其他驗證。**FAIL 只用於實際失敗**；未代跑的寫「待代跑」。收線 commit `Z3: 分層 3D`。

## codex 啟動（實作領導用）

- 同 [Z1](Z1-sim.md) 末段，線名換 `Z3`（prompt `.local/codex/Z3-prompt.md`、輸出 `.local/codex/Z3-last.md`）；prompt 先 `create_goal`、未達成不結束；不禁 node_repl；寫明少寫少跑、FAIL 只用於實際失敗；**把取捨 1 的三個簽名貼進 prompt**。
- 總回合（含首跑）≤ 4。一線一 thread、不 compact；回合用完即收線。

> 自查：「唯一目標」要 T9–T12 綠，取捨 2、3 保證 T9、T10 的假單位結果不變，兩者一致；衝突以契約第 8 節為準。

## 完成證據（2026-12-09 收線，實作領導核；上線 10:22）

```
=== FINAL REPORT Z3 ===
STATUS: DONE
SUMMARY: 3D 呈現改用 unit_alt_at 依 prev_alt→alt 內插高度（節點、高度提示、血條、點選），曳光有 from_alt／to_alt 時用事件高度，PageUp／PageDown 呼叫 Z2 的 Cmds.shift_layer；T9–T12 與 3D 冒煙皆綠。
FILES CHANGED:
- game/view3d/coords3d.gd、pick3d.gd、markers3d.gd、overlay3d.gd、world_view3d.gd、input3d.gd（修改）
ACCEPTANCE:
1. PASS — 6 檔都在：coords3d 43／pick3d 121／markers3d 121／overlay3d 65／world_view3d 247／input3d 221 行。
2. PASS — `game/view3d/*.gd` 的 `res://sim/|class_name|\.submit\(`（大小寫敏感）無輸出；coords3d 簽名 Select-String 恰 2 筆。
3. PASS — `dev/verify.ps1 -Scope view3d`：`PASS T1 (載入 20／缺 0／未建 0)`、PASS T9–T12、末行 `VERIFY OK (view3d)`（`.local/tmp/Z3/verify-r1.log`）。收線前完整 verify 末行 `VERIFY OK`（PASS T1–T15）。
4. PASS — `dev/godot.ps1 --headless --path game -- --smoke-frames=120`（自加逾時）：exit 0、`SMOKE OK view=3d units=12 nodes=12 buildings=12 building_nodes=12 tick=28`，log 無 `SCRIPT ERROR`／`ERROR:`（`.local/tmp/Z3/smoke3d-r1.log`）。
5. PASS — `git status --short -- game/data game/app game/tools game/view3d/cam_rig.gd game/view3d/env3d.gd game/view3d/ground3d.gd dev wf AGENTS.md` 無輸出（收線登記前）。
NOTES: 契約無偏離。`_shot_point` 加選填末參 `event_alt`（私有函式，契約範圍內）。多層場景的實機升降與曳光高度留給 Z4 冒煙與使用者目視。
=== END ===
```

- 工人：codex `gpt-6-astra`，thread `01a2589b-c572-7ce2-9b5d-50a848f85ff8`；首跑約 2.5 分鐘寫完 6 檔（Z2 首跑結束後才起，`shift_layer` 已在），回合 2／4（首跑＋1 次 `exec resume` 只改終局報告）；goal 有效、未空轉、未越界；報告 `.local/codex/Z3-report.md`。
- 領導親手改的程式行：無。
- 新癖好：無新觀察。
