# 任務：分層模擬（層、升降、跨層戰鬥、LAYER 命令）＋T13–T15

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。工人：codex `gpt-6-astra`（不可用依序換 `gpt-6.2-astra`、`gpt-6.1-astra`；codex 完全不能用才改 sonnet 子 agent）。**沙箱起不了 shell，所有 Godot 指令與 verify 由實作領導代跑**。前置：Z0 已 commit。與 Z2、Z3 同時跑。

## 背景與唯一目標

z 軸採離散層，所有跨層判斷集中在新檔 `sim/layers.gd`，其他 sim 檔只呼叫它；單層場景必須逐位元走舊路徑。唯一目標：**照契約實作 sim 分層與 T13–T15，`dev/verify.ps1 -Scope sim` 回 `VERIFY OK` 且 T13–T15 PASS，基準軌跡與 Z0 的 before 相同**。

必讀（只讀這些）：`AGENTS.md`、`wf/WORKFLOWS.md`、`wf/workflows/common/conventions.md`、`wf/workflows/common/code-map.md`、[handoffs/README](README.md)、本檔、[契約](../../planning/plans/2026-12-09-zaxis-plan-contracts.md) 第 1、3–7、10 節、spec [sim](../../planning/specs/2026-12-09-zaxis-sim.md) 全文、[rules](../../planning/specs/2026-12-09-zaxis-rules.md) 第 1–3 節、[lanes](../../planning/specs/2026-12-09-zaxis-lanes.md) 第 3 節；實檔：可寫清單的現行檔、唯讀 `game/sim/grid.gd`、`pathfinder.gd`、`game/data/defs.gd`、`game/tests/verify.gd`、`game/tests/cases_sim.gd`（案例寫法範本）。

## 寫死的取捨

1. 簽名、欄位、命令鍵、digest 照契約第 3–7 節，**可加私有函式，不可改名**；與 spec 衝突以契約為準。
2. **單層（`Layers.count(cfg) == 1`）必走舊路徑**：`shares` 恆真、`dist`＝`a.pos.distance_to(b.pos)`（高差 0 時不得換式）、`fire_layer`＝0、order 與事件字典逐鍵與現行相同；`shot` 的 `from_alt`／`to_alt` 只在多層帶。
3. W > L 的 MOVE：`orders.gd` 下令當下**不** `repath`，只設 `order` 與 `goal`；升完（`path_epoch = -1`）才尋路。
4. `grid.gd`、`pathfinder.gd` 不改（每層一個實例）；`world.grid`／`pathfinder` 與 `grids[0]`／`pathfinders[0]` 是同一物件。
5. 層一律 Array＋int 索引遞增迴圈；無亂數；單位依 id。sim 硬規則不變（不碰 Node、Input、Time、OS、`class_name`、`res://view/`）。
6. `cases_layers.gd` 只寫 T13–T15（範圍照 lanes 第 3 節、契約第 10 節），世界用 `ctx.defs.duplicate(true)` 建並寫死 `cross_fire=true`、`fire_while_shifting=false`、`layer_alts: [0.0, 3.0]`；三案合計 ≤ 10 秒。
7. `movement.gd` 超 280 行才把 `formation_slots`、`assign_slots` 搬到選配 `sim/formation.gd`（`orders.gd` 改 preload），用了在 NOTES 寫明。

## 工作

1. 依序寫 `layers.gd` → `unit.gd` → `sim_world.gd` → `orders.gd` → `movement.gd` → `combat.gd` → `objectives.gd` → `enemy_ai.gd` → `tests/cases_layers.gd`。逐檔自查（tab 縮排、型別、preload 常數名 `Layers`、契約名稱）。**少寫、只做必要的。**
2. 寫完即結束本次執行，報告寫「請求代跑 sim 驗證」。你起不了 shell、不跑任何指令；可用 node_repl 讀檔。
3. 領導每回合代跑：`pwsh -NoProfile -File dev/verify.ps1 -Scope sim` ＋ 錄 `.local/tmp/Z1/trace.txt`（指令照 plan「基準軌跡」節）與 `.local/tmp/Z0/trace-before.txt` 比，以 `codex exec resume` 交回；你修。軌跡不同先查 `dist` 高差 0 分支與 `shot` 鍵。
4. **變紅證明（領導做，不佔工人回合）**：工人全綠後，領導把檔備份到 `.local/tmp/Z1/bak/`，依序臨時改壞 R1、R2、R3（內容照 plan 步驟 3），每次只跑 `-Scope sim`、看到預期 FAIL 後從備份還原；三次後再跑一次確認回綠。

## 硬性限制

- **可寫檔案（列舉，共 9＋1 選配）**：`/game/sim/layers.gd`（新）、`/game/sim/unit.gd`、`/game/sim/sim_world.gd`、`/game/sim/orders.gd`、`/game/sim/movement.gd`、`/game/sim/combat.gd`、`/game/sim/objectives.gd`、`/game/sim/enemy_ai.gd`、`/game/tests/cases_layers.gd`（新）；選配 `/game/sim/formation.gd`；上列檔的 `.gd.uid`；`.local/tmp/Z1/`；`.local/codex/Z1-report.md`。
- **禁區（排除法）**：上列以外所有 `game/`、`dev/` 檔，特別是 `game/sim/grid.gd`、`pathfinder.gd`、`game/data/`、`game/view/`、`game/view3d/`（Z2、Z3 的）、`game/app/`、`game/tests/verify.gd`、其他 `cases_*.gd`、`game/tools/`（含 `trace.gd`）、`game/project.godot`、`game/main.tscn`、`dev/godot.ps1`、`dev/verify.ps1`、`wf/`、`AGENTS.md`、`.gitignore`。不開視窗、不執行 `play*.cmd`。
- **測試上限**：新 T 恰 3 個（T13–T15）。不另加測試、不寫臨時測試腳本、不寫自我檢查腳本。
- **件數 gate**：要寫清單外任何檔。**容量 gate**：任一 `.gd` > 300 行（`movement.gd` 搬出 formation 後仍超）。任一觸發停下回報 BLOCKED。
- **回合上限**：總回合（含首跑）估 3、≤ 5；用盡仍紅 → BLOCKED 附現況。

## 驗收（就這 8 條）

1. 9 檔都在（選配有無寫明），每檔 ≤ 300 行（`(Get-Content f).Count`）。
2. `Get-ChildItem game/sim/*.gd, game/app/sim_clock.gd | Select-String -CaseSensitive -Pattern '\b(Node|Input|DisplayServer|get_tree|randf|randi|class_name)\b|Time\.|OS\.|res://view/'` 無輸出。
3. 最後一次 `dev/verify.ps1 -Scope sim` 末行 `VERIFY OK`，log 有 `PASS T1`、`PASS T3`–`PASS T8`、`PASS T13`–`PASS T15`。
4. `.local/tmp/verify-sabotage.log` 含 `FAIL T13` 與 `FAIL T14`。
5. `.local/tmp/Z1/trace.txt` 與 `.local/tmp/Z0/trace-before.txt` 的 hash 比較印 `True`。
6. R1（`shares` 恆真＋`fire_layer` 恆 0＋digest 拿掉 `layer`）、R2（建築寫進所有層＋`dist` 忽略高差＋缺省 `layer_alts` 改兩層）各自的 `-Scope sim` log 含 `FAIL T13`、`FAIL T14`、`FAIL T15`。
7. **R3（`orders.gd` 對帶層 MOVE 也當下 `repath`，拿掉 W > L 跳過）的 log 含 `FAIL T13`**；三次還原後再跑 `-Scope sim` 末行 `VERIFY OK`。
8. `git status --short -- game/data game/app game/tools game/tests/verify.gd game/sim/grid.gd game/sim/pathfinder.gd dev wf AGENTS.md` 只有領導改的 `wf/` 登記檔（Z2、Z3 同時段改的 `game/view*` 不計）。

**就這 8 條**，不做其他驗證。工人報告只報 1–5、8；6、7 由領導填。**FAIL 只用於實際失敗**；未代跑的寫「待代跑」。收線 commit `Z1: 分層模擬`。

## codex 啟動（實作領導用）

- `Start-Process codex exec -m gpt-6-astra -s workspace-write -C <repo> --json -o .local/codex/Z1-last.md -`，`-RedirectStandardInput` 指向 `.local/codex/Z1-prompt.md`。**不加 `--ephemeral`**；不加 bypass 旗標、不關沙箱、不改 codex 設定。
- prompt 開頭：**先以 `create_goal` 設目標（＝本檔唯一目標）、未達成不結束**；第一步讀必讀清單；**不禁用 node_repl**；寫明「少寫、少跑測試，只做必要的」「FAIL 只用於實際失敗，未代跑寫待代跑」；**把契約第 3–6 節的欄位與簽名原文貼進 prompt**（介面先寫死）。
- 續跑 `codex exec resume <thread id>` 貼回輸出。Z1–Z3 三個 codex 行程可同時在；Godot 一次一個，領導排隊代跑。
- **compact 間隙**：一線一 thread、不 compact；回合用完即收線，不在同 thread 接下一段。

> 自查：「唯一目標」要求軌跡相同，取捨 2 要求單層走舊路徑，工作 3 每回合比軌跡，三者一致；衝突以契約為準。

## 完成證據（2026-12-09 收線，實作領導核；上線 10:20）

```
=== FINAL REPORT Z1 ===
STATUS: DONE
SUMMARY: 跨層判斷集中在新檔 sim/layers.gd，七支 sim 檔只呼叫它，單層場景逐位元走舊路徑；T13–T15 首跑即綠、三次變紅證明皆紅，基準軌跡與 Z0 before 相同。
FILES CHANGED:
- game/sim/layers.gd（新增，90 行）
- game/sim/unit.gd、sim_world.gd、orders.gd、movement.gd、combat.gd、objectives.gd、enemy_ai.gd（修改）
- game/tests/cases_layers.gd（新增，168 行，只含 T13–T15）
ACCEPTANCE:
1. PASS — 9 檔都在，行數 layers 90／unit 67／sim_world 149／orders 104／movement 258／combat 115／objectives 74／enemy_ai 61／cases_layers 168；未用選配 formation.gd；無 .gd.uid 產生。
2. PASS — sim 硬規則 Select-String（含 sim_clock.gd）無輸出。
3. PASS — 最後一次 `dev/verify.ps1 -Scope sim`：`PASS T1 (載入 19／缺 0／未建 0)`、PASS T3–T8、PASS T13–T15、末行 `VERIFY OK`（`.local/tmp/Z1/verify-final-normal.log`）。收線前完整 `dev/verify.ps1`：PASS T1–T15、T1 `(載入 49／缺 0／未建 0)`、破壞跑 exit=7 FAIL 7 條、末行 `VERIFY OK`（`.local/tmp/Z1/verify-full-*.log`）。
4. PASS — `.local/tmp/verify-sabotage.log` 含 `FAIL T13 分層移動: 上升 MOVE 未越牆抵達高層`、`FAIL T14 跨層戰鬥: 高層射手未越過 block 傷害地面目標`（副本 `.local/tmp/Z1/verify-final-sabotage.log`）。
5. PASS — `.local/tmp/Z1/trace.txt` 末行 `TRACE OK ticks=1800`，與 `.local/tmp/Z0/trace-before.txt` hash 比較印 `True`（回合 1 即相同，未重錄 before）。
6. PASS — R1（`shares` 恆真＋`fire_layer` 恆 0＋digest 拿掉 `unit.layer`）：`FAIL T13 分層移動: 異層單位互相推擠`、`FAIL T14 …高層射手未越過 block…`、`FAIL T15 分層決定性: digest 未包含 layer 欄位`（`.local/tmp/Z1/redproof-R1.log`）。R2（`reaches` 恆真＋`dist` 高差當 0＋`valid_alts` 缺省回 `[0.0, 3.0]`）：`FAIL T13 …上升 MOVE 未越牆抵達高層`、`FAIL T14 …`、`FAIL T15 …預設場景非單層或舊別名不指向第 0 層`（`redproof-R2.log`）。
7. PASS — R3（`orders.gd` 的 W > L 跳過條件改 `if false:`，一律當下 repath）：`FAIL T13 分層移動: 上升 MOVE 下令時就尋路或清掉命令`，T14、T15 PASS（`redproof-R3.log`）；三檔從 `.local/tmp/Z1/bak/` 還原（cmp 相同）後 `-Scope sim` 末行 `VERIFY OK`。
8. PASS — `git status --short -- game/data game/app game/tools game/tests/verify.gd game/sim/grid.gd game/sim/pathfinder.gd dev wf AGENTS.md` 無輸出（收線登記前）。
NOTES: 契約無偏離。R2 的 T14 先在「越 block」那步紅（建築寫進所有層），`dist` 那步未單獨跑到；驗收只要求三案各紅，未另拆跑。三案耗時未單獨量（sim 整跑正常＋破壞約 1 分內）。
=== END ===
```

- 工人：codex `gpt-6-astra`，thread `01a25899-ce1a-7563-98a8-c35f6d9e2d01`；首跑約 4 分鐘寫完 9 檔，回合 2／5（首跑＋1 次 `exec resume` 只改終局報告）；goal 有效、未空轉、未越界、未加碼測試；報告 `.local/codex/Z1-report.md`。
- 領導親手改的程式行：無（R1–R3 的臨時改壞已全數還原）。
- 新癖好：首跑就預先在 T13 加「上升 MOVE 下令後未尋路」的斷言，好讓 R3 有東西抓——會依交接書的變紅要求反推測試寫法。
