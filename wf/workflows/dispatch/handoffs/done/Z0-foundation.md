# 任務：z 軸地基（資料鍵、分層場景、verify 清單、基準軌跡工具）

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。**做的人：實作領導親自**（要在動 sim 前錄基準並逐位元比對，不外派）。〔2026-12-09 分工更正：使用者要求程式碼改由 codex 寫；本線 5 檔在更正送達前已由 opus 實作領導寫完並驗證，不重做。〕前置：`git status --short -- game dev` 無輸出；HEAD 含 z 軸 spec 與 plan。Z1–Z3 依賴本線。

## 背景與唯一目標

z 軸分層會改 sim，單層行為必須逐位元不變，所以先錄基準。唯一目標：**行為不變下加好 z 軸資料鍵、分層場景與 verify 的 T13–T15 清單，並用入庫工具 `game/tools/trace.gd` 錄下全案基準 `.local/tmp/Z0/trace-before.txt`**。

必讀：`AGENTS.md` → `wf/WORKFLOWS.md` → `wf/STRUCTURE.md` → [handoffs/README](README.md) → 本檔 → [plan](../../planning/plans/2026-12-09-zaxis-plan.md) 全文 → [契約](../../planning/plans/2026-12-09-zaxis-plan-contracts.md) 第 1、2、7、10 節 → spec [rules](../../planning/specs/2026-12-09-zaxis-rules.md) 第 4–5 節、[lanes](../../planning/specs/2026-12-09-zaxis-lanes.md) 第 2 節 → `wf/workflows/resources.md` → `wf/workflows/common/gotchas.md`。實檔唯讀參考：`game/tools/snapshot.gd`（`--out` 判法）、`game/sim/sim_world.gd` 的 `digest()`（25 欄、`cells` 四旗標）、`game/data/scenario.gd`。

## 寫死的取捨

1. **先只寫 `trace.gd`**，錄 before 並做工具變紅證明，**之後**才動其餘 4 檔。
2. trace 不呼叫 `digest()`、不含 cfg 與任何新欄位，固定命令與輸出格式照契約第 7 節；Z1–Z4 不得改它。
3. `defs.gd` 只加 `layers` 區塊；`environments.gd` 三筆都加 `layer_alts`（ground `[0.0]`）並新增 `space`、`sea`（值照 rules 第 4 節），ground 既有鍵值一字不改。
4. `scenario_layers.gd` 簽名照契約第 2 節、內容照 rules 第 5 節；本線不接進任何現行程式（Z4 才接）。
5. `verify.gd` 只做契約第 10 節列的加法；`sim/layers.gd`、`tests/cases_layers.gd` 未建時照現行判法：T1 計「缺」不算失敗、T13–T15 印 `SKIP … 案例檔不存在`。判法不改。
6. 待使用者 5 題未答照 plan 末節預設。

## 工作

1. `git rev-parse HEAD` 記為 `<Z0 前 HEAD>`（Z4 驗收用），寫進 SESSION-LOG open 行；dispatch 現役表 Z0 上線時間改實際時間。
2. 寫 `trace.gd`。錄 before：`pwsh -NoProfile -File dev/godot.ps1 --headless --path game --script res://tools/trace.gd -- --out <repo 絕對路徑>/.local/tmp/Z0/trace-before.txt`；同指令錄 `trace-again.txt`；加 `--perturb` 錄 `trace-perturb.txt`。比較一律 `(Get-FileHash A).Hash -eq (Get-FileHash B).Hash`。
3. `pwsh -NoProfile -File dev/snapshot.ps1 -Source sim`，7 張 PNG 複製到 `.local/tmp/Z0/snap-before/`。
4. 改 `defs.gd`、`environments.gd`、`scenario_layers.gd`（新）、`verify.gd`。
5. 跑 `pwsh -NoProfile -File dev/verify.ps1`（all）；錄 `trace-z0.txt` 與 before 比；再跑快照，逐張比 SHA256。
6. commit 前檢查（無 > 1MB tracked 檔、無 email／Windows 使用者名稱／使用者目錄路徑、`.local/` 未 track），commit `Z0: z 軸地基與基準軌跡`。commit 後 `git push origin main`（使用者已授權，見 `wf/workflows/common/user.md`；不 force，被拒就停下回報；調度者當輪另有指示以調度者為準）。
7. **compact 間隙**：commit 後 compact；續行點寫 SESSION-LOG（Z0 commit hash、`<Z0 前 HEAD>`、`.local/tmp/Z0/trace-before.txt`、`snap-before/`）。

## 硬性限制

- **可寫檔案（列舉，共 5）**：`/game/data/defs.gd`、`/game/data/environments.gd`、`/game/data/scenario_layers.gd`（新）、`/game/tests/verify.gd`、`/game/tools/trace.gd`（新）；上列檔的 `.gd.uid`；`.local/tmp/Z0/`。收線登記（dispatch 現役／歷史表、handoffs/README 表、SESSION-LOG）是領導固定職責，不列入。
- **禁區（排除法）**：上列以外所有 `game/`、`dev/` 檔，特別是 `game/sim/`、`game/view/`、`game/view3d/`、`game/app/`、`game/tests/cases_*.gd`、`game/tools/snapshot*.gd`、`game/project.godot`、`game/main.tscn`、`dev/godot.ps1`、`dev/verify.ps1`、`dev/snapshot*.ps1`、`dev/*.cmd`、`AGENTS.md`、`.gitignore`。
- 只准 headless：不開視窗、不執行 `dev/play*.cmd`、`dev/editor.cmd`；不取任何鎖。
- **測試上限**：新 T 0 個（T13–T15 只登記清單，案例由 Z1 寫）。不另加測試、不寫臨時測試腳本（trace 是入庫工具）。verify ≤ 3 次、trace 錄製 ≤ 6 次、快照 ≤ 2 次。
- **件數 gate**：要寫清單外任何檔。**容量 gate**：任一 `.gd` > 300 行（`verify.gd` 現 202 行），或上列次數用盡仍紅。任一觸發停下，記 SESSION-LOG 並報調度者。

## 驗收（就這 6 條）

1. 5 檔都在、每檔 ≤ 300 行；commit 前 `git status --short -- game dev` 只列這 5 檔。
2. 工具變紅證明（第 2 步、其餘 4 檔未改時）：before 與 again 比印 `True`；before 與 perturb 比印 `False`；三檔末行皆 `TRACE OK ticks=1800`。
3. 第 5 步 `dev/verify.ps1` 末行 `VERIFY OK`；log 有 `PASS T1`–`PASS T12`，T1 行尾 `缺 2`，`SKIP T13`、`SKIP T14`、`SKIP T15` 皆含「案例檔不存在」。
4. `trace-z0.txt` 與 `trace-before.txt` 比印 `True`。
5. 快照 7 張 SHA256 與 `snap-before/` 全同（不同就修到同，不得以說明帶過）。
6. `git log -1 --format=%s` 為 `Z0: z 軸地基與基準軌跡`；`git status --short -- game dev` 無輸出。

**就這 6 條。** 終局報告照 handoffs/README 格式，寫到收線證據段（本線無 codex）。

> 自查：「唯一目標」只錄基準與加法，「工作」第 1–2 步先錄後改，兩者一致；衝突時以 plan 步驟 2 為準。

## 完成證據（2026-12-09 收線，實作領導；上線 10:14）

```
=== FINAL REPORT Z0 ===
STATUS: DONE
SUMMARY: 先入庫 tools/trace.gd 錄下單層基準軌跡並證明工具會變紅，再以純加法加好 layers 資料鍵、space／sea 環境、分層場景與 verify 的 T13–T15 清單；軌跡與 7 張快照皆與改動前逐位元相同。
FILES CHANGED:
- game/tools/trace.gd（新增，121 行）
- game/data/defs.gd（修改，加 layers 區塊）
- game/data/environments.gd（修改，三筆 layer_alts＋space、sea）
- game/data/scenario_layers.gd（新增，50 行）
- game/tests/verify.gd（修改，211 行）
ACCEPTANCE:
1. PASS — 5 檔都在，行數 71／47／50／211／121；commit 前 `git status --short -- game dev` 只列這 5 檔（無 .gd.uid 產生）。
2. PASS — 其餘 4 檔未改時：before 與 again 比 `True`、before 與 perturb 比 `False`；三檔末行皆 `TRACE OK ticks=1800`（`.local/tmp/Z0/proof.txt`）。
3. PASS — `dev/verify.ps1` 末行 `VERIFY OK`；PASS T1–T12，T1 行 `(載入 47／缺 2／未建 0)`；`SKIP T13`／`T14`／`T15 …: 案例檔不存在 res://tests/cases_layers.gd`；破壞跑 exit=5、FAIL 5 條（`.local/tmp/Z0/verify-1.txt`、`verify-normal.log`）。
4. PASS — `trace-z0.txt` 與 `trace-before.txt` 比 `True`（`proof.txt`）。
5. PASS — 改後快照 7 張 SHA256 與 `snap-before/` 全同（`snap-before.sha256` 對 `snap-z0.sha256` diff 無輸出）。
6. PASS — commit `Z0: z 軸地基與基準軌跡`；commit 後 `git status --short -- game dev` 無輸出。
NOTES: 基準檔 `.local/tmp/Z0/trace-before.txt`（SHA256 13D127DCAFCD48BC5A85BDAC6E5356FF8EBE7A3B19D67FBF1ADBD45E906F2203），`<Z0 前 HEAD>`＝a0babe9331ccd07cbc0968f34521a4cb312f38bb。固定命令中 t300 ATTACK（7 號已陣亡）與 t900 MOVE（4 號已陣亡）在預設場景回 false，照契約保留、不改命令。verify.gd 另順手更新 T1 清單註解（加 z 軸 4 支）。environments 的 space／sea 的 ref_plane、height_cue 字串為佔位（本輪無讀者）。次數：verify 1／3、trace 4／6、快照 2／2。
=== END ===
```
