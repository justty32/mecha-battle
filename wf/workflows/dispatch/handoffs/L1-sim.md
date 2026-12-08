# 任務：實作模擬層與時鐘，讓 sim 範圍的 headless 驗證轉綠

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。工人：codex `gpt-6-astra`（不可用依序換 `gpt-6.2-astra`、`gpt-6.1-astra`；codex 整體不可用或 goal 設不起來 → sonnet 子 agent，交接書不變）。前置：L0 已 commit。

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
- 每階段寫完才跑驗證：`pwsh -NoProfile -File dev/verify.ps1 -Scope sim`，**每階段最多 3 次**（首跑＋2 次修正）。回 exit 75／`GODOT BUSY`＝L2 正在出快照，等一下再跑，不計次；連續 3 次 BUSY → BLOCKED。驗證要讀的 log：`.local/tmp/verify-normal.log`、`verify-sabotage.log`。沙箱擋住 Godot（L0 結果檔第 3 節會寫）→ 不要繞路，回報 BLOCKED，由實作領導代跑。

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

## codex 啟動範本（實作領導用；PowerShell，在 repo 根）

```powershell
$repo  = 'C:\code\mine\mecha-battle'; $lane = 'L1'; $phase = 'a'   # 第二次執行改 'b'
$model = 'gpt-6-astra'   # 不可用 → gpt-6.2-astra → gpt-6.1-astra（以 L0 結果檔第 3 節為準）
$codex = Join-Path $env:LOCALAPPDATA 'Programs\OpenAI\Codex\bin\codex.exe'
New-Item -ItemType Directory -Force "$repo\.local\codex", "$repo\.local\tmp\$lane" | Out-Null
@"
目標（goal）：完成 L1 階段 $phase 並通過其驗收。（L0 實測：exec＋--ephemeral 無法設 goal，此行只是純文字目標）
讀 $repo\wf\workflows\dispatch\handoffs\README.md 與 L1-sim.md，完整執行 L1 階段 $phase。驗收條數已寫死；只寫、只跑交接書列出的測試，不另加測試、不反覆重跑。結束前輸出終局報告並寫到 .local\codex\L1-report.md。
"@ | Set-Content -Encoding utf8 "$repo\.local\codex\$lane-$phase-prompt.md"
$p = Start-Process -FilePath $codex -NoNewWindow -PassThru `
  -ArgumentList @('exec','-m',$model,'-s','workspace-write','-C',$repo,'--ephemeral','--json','-o',"$repo\.local\codex\$lane-$phase-last.md",'-') `
  -RedirectStandardInput  "$repo\.local\codex\$lane-$phase-prompt.md" `
  -RedirectStandardOutput "$repo\.local\codex\$lane-$phase.log" `
  -RedirectStandardError  "$repo\.local\codex\$lane-$phase.err.log"
$p.PriorityClass = 'BelowNormal'; $p.Id
```

**L0 實測（結果檔 §3）**：`--ephemeral` 下 goal 設不起來（首行 `/goal` 不被解析；`create_goal` 回「非 persistent thread」），沙箱內也啟動不了 shell（跑不了 `dev/*.ps1`）→ 依 plan 風險表本線改 **sonnet 子 agent** 照同一份交接書做；本範本只在使用者另行決定後才用。

- stdin＝prompt 檔，讀完即 EOF（等同 `< /dev/null`，不會卡 stdin）；若 L0 第 3 節定案別的寫法，照它改。`.log` 即 `.local/codex/<線名>.log` 的分階段版本。
- 不加 `--trust`、`--dangerously-*`、`--add-dir`；git init 後不需 `--skip-git-repo-check`。L0 第 3 節若寫「需要 `--approve-for-me`」才加。
