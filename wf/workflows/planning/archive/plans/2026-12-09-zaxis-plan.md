> 封存 2026-12-09，原因：z 軸分層（Z0–Z5）已完工、目視已過；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-09-zaxis-plan-contracts.md`，升降規則以 `wf/workflows/decisions.md` 的「邊走邊升降」為準

# z 軸分層動工計畫（2026-12-09）

[planning](../../planning.md)｜輸入：[spec 主檔](../specs/2026-12-09-zaxis-architecture.md)、[lanes](../specs/2026-12-09-zaxis-lanes.md)｜附檔：[跨線契約](2026-12-09-zaxis-plan-contracts.md)｜交接書：[handoffs](../../dispatch/handoffs/README.md)

共同規矩沿用 handoffs/README；codex 沿用 [done/V1](../../dispatch/handoffs/done/V1-camera.md) 末段（prompt 先 `create_goal`、不加 `--ephemeral`、不禁 node_repl；沙箱起不了 shell，Godot 指令全由領導代跑、`exec resume` 交回）。與 spec 衝突以本檔與附檔為準。

## 線與派工

順序 **Z0 →（Z1 ∥ Z2 ∥ Z3）→ Z4**，照 spec：Z0 須在動 sim 前錄基準；Z1–Z3 只靠附檔的鍵名與簽名對接、呈現端容忍缺鍵；Z4 要三線都在才能冒煙多層場景。Godot 同時 1 個，領導代跑排隊。

| 線 | 誰 | 可寫檔 | 件 | 新 T | codex 回合 |
|----|----|----|----|----|----|
| Z0 地基 | 領導 | `game/data/defs.gd`、`environments.gd`、`scenario_layers.gd`（新）；`game/tests/verify.gd`；`game/tools/trace.gd`（新）| 5 | 0 | — |
| Z1 模擬 | codex | `game/sim/layers.gd`（新）、`unit.gd`、`sim_world.gd`、`orders.gd`、`movement.gd`、`combat.gd`、`objectives.gd`、`enemy_ai.gd`；`tests/cases_layers.gd`（新）；選配 `sim/formation.gd` | 9＋1 | 3 | 估 3，≤ 5 |
| Z2 2D＋下令 | codex | `game/view/` 的 `commands.gd`、`hud.gd`、`projection.gd`、`shapes.gd`、`selection.gd`、`draw_overlay.gd`、`input_controller.gd` | 7 | 0 | 估 2，≤ 4 |
| Z3 3D | codex | `game/view3d/` 的 `coords3d.gd`、`pick3d.gd`、`markers3d.gd`、`overlay3d.gd`、`world_view3d.gd`、`input3d.gd` | 6 | 0 | 估 2，≤ 4 |
| Z4 整合 | 領導 | `game/app/main.gd`、`game/tests/verify.gd`（補 formation）、`dev/play-space.cmd`、`dev/play-sea.cmd`（新）| 4 | 0 | — |

- 領導＝實作領導親自做；codex＝`gpt-6-astra`。每線另可寫上列檔的 `.gd.uid`、`.local/tmp/<線>/`；codex 另加 `.local/codex/<線>-report.md`。清單兩兩不重疊（`verify.gd` 在 Z0 收線後才歸 Z4）。不在清單的檔（`grid.gd`、`pathfinder.gd`、`world_view.gd`、`draw_ground.gd`、`keymap.gd`、`tools/snapshot*.gd`、`dev/*.ps1`、`project.godot`、T1–T12 案例檔）不改，需要改即觸發**件數 gate**。
- **容量 gate**：每 `.gd` ≤ 300 行；`movement.gd` 超 280 才用選配 `formation.gd`；`world_view3d.gd` 超 300 → BLOCKED。
- **測試上限**：全案新 T ≤ 3，只在 Z1（T13–T15）；其餘線 0，不寫臨時測試腳本。回合數含首跑；平行期 T1 紅燈出自他線檔不算本線回合。

## 基準軌跡（硬性驗收：Z0 錄、Z1 自查、Z4 定案）

工具＝Z0 新增的 `game/tools/trace.gd`（規格見附檔第 7 節），每 tick 印一行「不含 cfg、不含新欄位」的舊式摘要。
- 錄：`pwsh -NoProfile -File dev/godot.ps1 --headless --path game --script res://tools/trace.gd -- --out <repo 絕對路徑>/.local/tmp/<線>/<名>.txt`
- 比：`(Get-FileHash A).Hash -eq (Get-FileHash B).Hash` 印 `True` 才算相同。
- 工具變紅證明（Z0）：同指令錄兩次 → `True`；加 `--perturb` 錄一次與 before 比 → `False`。

## 步驟 / 驗證

1. **開工前**：`git status --short -- game dev` 無輸出；SESSION-LOG 寫 open 行；dispatch 現役表登記。
2. **Z0（領導）**：① 只寫 `trace.gd`，錄 `Z0/trace-before.txt`，做工具變紅證明 ② `dev/snapshot.ps1 -Source sim` 的 7 張 PNG 複製到 `.local/tmp/Z0/snap-before/` ③ 改其餘 4 檔。通過：`dev/verify.ps1` 末行 `VERIFY OK`、T13–T15 印 `SKIP`（案例檔不存在）、T1 PASS；再錄 `Z0/trace-z0.txt` 與 before 比 `True`；快照 7 張 hash 與 snap-before 全同。commit `Z0: z 軸地基與基準軌跡`。
3. **Z1 ∥ Z2 ∥ Z3（codex 三個 thread 同時起）**，工人寫完即結束並寫「請求代跑」。
   - **Z1** 通過：`dev/verify.ps1 -Scope sim` 末行 `VERIFY OK`、PASS T13–T15，`.local/tmp/verify-sabotage.log` 含 `FAIL T13`、`FAIL T14`；錄 `Z1/trace.txt` 與 before 比 `True`（不同先查 `dist` 高差 0 分支、`shot` 鍵）；sim 硬規則 grep 無輸出、每檔 ≤ 300 行。**變紅證明 3 跑**（工人綠後領導臨時改、只跑 `-Scope sim`、還原後再綠一次）：R1＝`shares` 恆真＋`fire_layer` 恆 0＋digest 拿掉 `layer` → FAIL T13、T14、T15；R2＝建築寫進所有層＋`dist` 忽略高差＋缺省 `layer_alts` 改兩層 → FAIL T13、T14、T15；**R3＝`orders.gd` 對帶層 MOVE 也當下 `repath`（拿掉 W>L 跳過）→ FAIL T13**（次要風險：先升後走被清命令）。
   - **Z2** 通過：`-Scope view` 末行 `VERIFY OK (view)`；Z1 檔可載入後跑快照，7 張 hash 與 snap-before 全同；`.submit(` 只在 `view/commands.gd`；`game/view*` 無 `res://sim/`。
   - **Z3** 通過：`-Scope view3d` 末行 `VERIFY OK (view3d)`、PASS T9–T12；3D 冒煙 `SMOKE OK`、log 無 `SCRIPT ERROR`／`ERROR:`。
   - 各線收線各自 commit（`Z1: 分層模擬`、`Z2: 分層 2D 與下令`、`Z3: 分層 3D`）。
4. **Z4（領導）**：寫 `--scenario`、兩個啟動檔、文件。通過（硬性，就這 6 條）：
   1. `dev/verify.ps1` 末行 `VERIFY OK`、PASS T1–T15；`git diff --stat <Z0 前 HEAD> HEAD -- game/tests` 只有 `verify.gd`、`cases_layers.gd`。
   2. **錄 `Z4/trace-after.txt`，與 `Z0/trace-before.txt` 比 `True`**；`False` 退回 Z1，不得重錄 before、不得以說明帶過。
   3. 2D 快照 7 張 hash 與 snap-before 全同。
   4. 冒煙 5 次都 `SMOKE OK`、log 無錯：現行 3 種＋`--scenario=space`＋`--scenario=sea --view=2d`；後兩次行尾有 `layers=2`。
   5. sim 硬規則 grep 無輸出；所有 `.gd` ≤ 300 行；`.submit(` 只在 `view/commands.gd`。
   6. 末節文件已改；`git status --short` 無輸出。commit `Z4: z 軸整合`。
5. **收輪**：交接書移 `done/`、dispatch 現役移歷史、SESSION-LOG 刪 open 行、roadmap 列更新、通知使用者目視。commit 後推送 `origin main`（[user](../../common/user.md) 已授權，不 force）。

## compact 間隙

- 領導：Z0 commit 後 compact（續行點寫 SESSION-LOG：Z0 commit、基準檔路徑）；Z1–Z3 全收線後、Z4 前再 compact；收輪後與使用者商量。
- codex：一線一 thread，不 compact；回合用完即收線，不在同 thread 接下一段。
- 細化員：一段一線，帶本檔路徑不帶對話。交接書註明 FAIL 只用於實際失敗。

## 待使用者 5 題（未答照預設）

| 題 | 預設落點 | 答了改哪 |
|----|---------|---------|
| 1 層數層高 | Z0 `environments.gd` space／sea `[0.0, 3.0]` | 只改該值；T13–T15 自帶層高不受影響 |
| 2 跨層互射 | Z0 `defs.gd` `layers.cross_fire=true` | 改值；T14 在 defs 副本寫死 true |
| 3 升降處 | 任意處（Z1 `can_shift`）| 限定點＝另開一輪，本輪不改 |
| 4 升降耗時 | `shift_s=1.5`、`fire_while_shifting=false` | 改 defs 值；T14 副本寫死 false |
| 5 T13–T15 | 加 | 不加：Z0 不加 TESTS 三列、Z1 不寫案例與 R1–R3，R3 風險改由 Z4 space 冒煙＋目視 3；三案超 10 秒則 Z1 把 tick 數減半 |

## 風險與待驗證

| 項 | 誰、何時 | 退路 |
|----|---------|------|
| 單層行為漂移 | 基準軌跡，Z1 自查、Z4 定案 | 退 Z1 |
| 先升後走被當下 repath 清掉 | Z1 R3 | — |
| `movement.gd` 超行 | Z1 | 選配 `formation.gd`，Z4 補 T1 |
| 高度呈現對不對 | 使用者目視 7 項 | WAIT_USER |

## Z4 文件對齊

code-map（sim 加 `layers.gd`、data 加 `scenario_layers.gd`、tools 加 `trace.gd`、dev 加兩啟動檔、tests 加 T13–T15）；testing（T1–T15、基準軌跡一列、冒煙加 `--scenario`）；dev-env 指令表；conventions 數值列加 `scenario_layers.gd`；`wf/wait-user/visual.md` 加 view spec 第 6 節 7 項＋WAIT_USER 一行；原型契約追加「z 軸」一節指到附檔；view3d 契約第 4 節補 `unit_alt_at`；scale spec 檔頭註明 z 軸部分已被取代。

與 spec 的出入、程式碼對照結果見附檔第 1 節。
