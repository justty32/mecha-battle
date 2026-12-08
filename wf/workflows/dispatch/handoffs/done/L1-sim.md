# 任務：實作模擬層與時鐘，讓 sim 範圍的 headless 驗證轉綠

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。工人：codex `gpt-6-astra`（不可用依序換 `gpt-6.2-astra`、`gpt-6.1-astra`）；使用者定案「codex 寫碼、opus 代跑」，sonnet 只在 codex 完全不能用時才用。前置：L0 已 commit。

## 背景與唯一目標

模擬層＝RefCounted 純資料＋規則，不碰 Node／輸入／繪圖，所以能 headless 測。唯一目標：**`pwsh -NoProfile -File dev/verify.ps1 -Scope sim` 回 `VERIFY OK`，且 T3–T8 全 PASS**。

必讀（只讀這些）：[sim](../../planning/specs/2026-12-08-prototype-architecture-sim.md)、[move](../../planning/specs/2026-12-08-prototype-architecture-move.md)、[scope](../../planning/specs/2026-12-08-prototype-architecture-scope.md) 的「戰鬥規則細節」與「開關」、[verify](../../planning/specs/2026-12-08-prototype-architecture-verify.md) 的 T3–T8、[契約](../../planning/plans/2026-12-08-prototype-plan-contracts.md)、[defs 附錄](../../planning/plans/2026-12-08-prototype-plan-defs.md)；實檔 `game/data/*.gd`、`game/tests/verify.gd`（唯讀）。

## 寫死的取捨（spec 與此衝突時以此為準）

1. 對外名稱照契約第 4 節，**可加欄位、不可改名**；order 格式照契約第 3 節，view 會直接組 Dictionary 送進來。
2. 硬規則：`game/sim/`、`game/app/sim_clock.gd` 不出現 `Node`、`Input`、`DisplayServer`、`get_tree`、`randf`、`randi`、`Time.`、`OS.`、`class_name`、任何 `res://view/`；跨檔一律 `const X = preload("res://…")`。AStarGrid2D 只准出現在 `pathfinder.gd`。
3. 固定 `dt = 1.0 / tick_hz`；迭代依 id 遞增；不用 `delta`、亂數、牆上時間。所有數值字面量取自 cfg（0、1、0.5 這類結構常數除外）。
4. `cd_left` 用 tick；秒制的 defs 值在 `create` 時換成 tick。
5. 案例只用 `ctx.defs` 建世界（契約第 5 節），破壞跑才有效。
6. `diagonal_mode` 以 L0 結果檔第 2 節第 8 項為準；`class_name`、`preload` 行為以第 6 項為準。

## 工作（兩階段，各是一次獨立的 codex 執行；不可平行）

- **階段 a**：`grid.gd`、`pathfinder.gd`、`unit.gd`、`orders.gd`、`movement.gd`、`sim_world.gd`（`step()` 先只接移動，其餘步驟留註解位置）、`app/sim_clock.gd`、`tests/cases_sim.gd` 的 T3–T6（T7、T8 先回 `"SKIP: 階段 b"`）。
- **階段 b**：`combat.gd`、`objectives.gd`、`enemy_ai.gd`；把它們接進 `sim_world.step()` 的固定順序；`cases_sim.gd` 補 T7、T8。
- **驗證由實作領導代跑（回合制）**：工人沙箱起不了 shell，**不跑任何指令**。每階段寫完即結束本次執行並在終局報告寫「請求代跑」；領導跑 `pwsh -NoProfile -File dev/verify.ps1 -Scope sim`，把 PASS／FAIL 行、SCRIPT ERROR、逾時交回續跑。**每階段驗證回合 ≤ 4**，用盡仍紅 → BLOCKED 附現況。
- 只寫 verify spec 列的 T3–T8 案例；不另加測試檔、不寫自我檢查腳本。

## 硬性限制

- **可寫檔案（列舉，共 11＋1 選配）**：`/game/sim/sim_world.gd`、`/game/sim/unit.gd`、`/game/sim/grid.gd`、`/game/sim/pathfinder.gd`、`/game/sim/movement.gd`、`/game/sim/combat.gd`、`/game/sim/orders.gd`、`/game/sim/objectives.gd`、`/game/sim/enemy_ai.gd`、`/game/app/sim_clock.gd`、`/game/tests/cases_sim.gd`；選配 `/game/sim/formation.gd`（僅在 `movement.gd` 會超過 300 行時）。另可寫 `.local/tmp/L1/`、`.local/codex/L1-report.md`；Godot 自動產生的上列檔的 `.gd.uid`。
- **禁區**：其他一切，特別是 `game/data/`、`game/tests/verify.gd`、`game/view/`、`game/tests/cases_view.gd`、`game/app/main.gd`、`game/main.tscn`、`game/project.godot`、`dev/`、`.gitignore`、`wf/`、`AGENTS.md`。缺 defs 鍵或要改執行器 → 寫進 NOTES，不自己改。
- 不取任何鎖；只跑上面那一個驗證指令；不寫其他測試。

## 交付

| 產物 | 路徑 |
|------|------|
| 模擬層與時鐘、sim 測試 | `C:\code\mine\mecha-battle\game\sim\`、`…\game\app\sim_clock.gd`、`…\game\tests\cases_sim.gd` |
| 終局報告 | `C:\code\mine\mecha-battle\.local\codex\L1-report.md` |

## 驗收（就這 5 條；階段 a 只核 1、2a、3、4、5）

1. 可寫清單內本階段該有的檔都存在，每檔 ≤ 300 行（`(Get-Content <檔>).Count`）。
2. 最後一次 `dev/verify.ps1 -Scope sim` 末行 `VERIFY OK`；`verify-normal.log`：2a（階段 a）有 `PASS T1`、`PASS T3`–`PASS T6`；2b（階段 b）有 `PASS T1`、`PASS T3`–`PASS T8`，0 行 `FAIL`。
3. `Get-ChildItem game/sim/*.gd, game/app/sim_clock.gd | Select-String -CaseSensitive -Pattern '\b(Node|Input|DisplayServer|get_tree|randf|randi|class_name)\b|Time\.|OS\.|res://view/'` 無輸出（註解裡也別寫這些字）。
4. `git status --short -- game/data game/tests/verify.gd game/view game/tests/cases_view.gd game/project.godot dev wf AGENTS.md .gitignore` 無輸出。
5. `Select-String -Path game/sim/sim_world.gd -Pattern 'func (create|submit|step|take_events|digest)\b'` 的結果裡五個名稱各至少出現一次。

**就這 5 條**，不做其他驗證。

## codex 啟動（定案 2026-12-08，實作領導用）

- 使用者定案：codex 寫碼、opus 代跑；**不加 `--ephemeral`**（讓 goal 生效，接受 `~/.codex` 留 session 紀錄）；沙箱維持 `-s workspace-write`，不加任何 bypass 旗標、不改 codex 設定。
- 寫法沿用 L0：`Start-Process codex exec -m <model> -s workspace-write -C <repo> --json -o .local/codex/<線>-last.md -`，`-RedirectStandardInput` 指向 `.local/codex/` 下的 prompt 檔；log 也放 `.local/codex/`。
- prompt 開頭：先以 `create_goal` 設目標再做事、未達成不要結束（goal 不生效時由領導以 `codex exec resume` 外層續跑）；第一步讀 `AGENTS.md`、`wf/WORKFLOWS.md`、`wf/STRUCTURE.md`、`wf/workflows/common/conventions.md`、`code-map.md`、`handoffs/README.md`、本交接書與它指到的 spec／plan。
- 代跑結果交回：續跑 prompt 附 verify 輸出摘錄。

## 完成證據（2026-12-08 收線，實作領導核）

- 工人：codex `gpt-6-astra`；階段 a thread `01a25493-78a6-7532-aa75-418ee7587b27`（1 次執行）、階段 b thread `01a2549a-4a97-76f0-b196-f71a5f193f8d`（首跑因領導 prompt 禁用 node_repl 而停下詢問讀檔方式，`exec resume` 放行唯讀後完成）。goal 機制在非 ephemeral 下有效。
- 領導代跑 verify：階段 a 1／4 回合、階段 b 1／4 回合，皆首跑綠燈。
1. PASS — 11 檔都在，最大 `cases_sim.gd` 229 行、`movement.gd` 221 行；未用選配 `formation.gd`。
2. PASS（2b）— 最後一次 `dev/verify.ps1 -Scope sim` 末行 `VERIFY OK`；`verify-normal.log`：`PASS T1 (載入 15／缺 0)`、`PASS T3`–`PASS T8`，0 行 `FAIL`、0 個 `SCRIPT ERROR`；破壞跑 exit=4、FAIL 4 條。（2a 於階段 a：PASS T1、T3–T6，VERIFY OK。）
3. PASS — 禁用字樣 Select-String 無輸出；AStarGrid2D 只在 `pathfinder.gd`。
4. PASS（附註）— 禁區 git status 只有本交接書（領導改的定案段），工人未動禁區。
5. PASS — `sim_world.gd` 有 `func create`／`submit`／`step`／`take_events`／`digest`。
