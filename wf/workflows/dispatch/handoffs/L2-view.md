# 任務：實作呈現層（圖元清單＋兩個後端）、出快照看圖、T2 案例

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。工人：codex `gpt-6-astra`（使用者指示：astra 看圖／畫圖較強；不可用依序換 `gpt-6.2-astra`、`gpt-6.1-astra`，不降 sol；codex 整體不可用或 goal 設不起來 → sonnet 子 agent）。前置：L0 已 commit。可與 L1 同時跑。

## 背景與唯一目標

使用者只准 headless，但要先「畫成圖看」再測。所以呈現層先產**圖元清單**，遊戲內 `_draw` 與 SVG 兩個後端吃同一份。唯一目標：**寫完呈現層與快照工具，7 張快照逐張看過、`dev/verify.ps1 -Scope view` 回 `VERIFY OK (view)`**。

必讀（只讀這些）：[view](../../planning/specs/2026-12-08-prototype-architecture-view.md)、[快照附錄](../../planning/plans/2026-12-08-prototype-plan-snapshot.md)（與 view spec 衝突以它為準）、[scope](../../planning/specs/2026-12-08-prototype-architecture-scope.md) 的「包含」與「開關」、[verify](../../planning/specs/2026-12-08-prototype-architecture-verify.md) 的 T2、[契約](../../planning/plans/2026-12-08-prototype-plan-contracts.md) 第 2–8 節、[defs 附錄](../../planning/plans/2026-12-08-prototype-plan-defs.md)；實檔 `game/data/*.gd`、`game/tests/verify.gd`、`dev/godot.ps1`（唯讀）；L0 結果檔第 2 節（第 10 項、A、B）與第 3 節。`game/sim/` **不讀、不 preload**（`snapshot.gd` 的 `--source=sim` 分支除外，用 `load()` 於執行時載入）。

## 寫死的取捨

1. 投影照 view spec 公式；預設取 `defs.view.presets`；所有數值取自 defs（0、1、0.5 除外）。
2. 不用 Camera2D、TileMapLayer、Sprite2D、Polygon2D、圖檔、InputMap、autoload、`class_name`、跨層訊號；跨檔 `const X = preload("res://view/…")`。
3. `draw_list.gd`、`shapes.gd`、`draw_ground.gd`、`draw_overlay.gd`、`draw_order.gd`、`projection.gd`、`selection.gd`、`svg_backend.gd` 是純函式，不碰 Node；只有 `world_view.gd`、`input_controller.gd`、`hud.gd` 是節點。
4. 改狀態只經 `world.submit(order)`（契約第 3 節）；開關與重開只呼叫 `main.toggle_switch(key)`、`main.restart()`；時鐘只改 `paused`、`speed`、`step_requests`。`orders_while_paused` 關時暫停中拒收會改變單位行為的指令。
5. `cases_view.gd` 只測 T2 三件事，用 Dictionary 假物件。

## 工作

1. 寫：`keymap` → `projection` → `draw_order` → `selection` → `shapes` → `draw_ground` → `draw_overlay` → `hud`（含 `lines()`）→ `draw_list` → `svg_backend` → `world_view`（`_draw` 後端）→ `input_controller` → `tests/cases_view.gd` → `tools/snapshot.gd` → `dev/snapshot.ps1`。寫完逐檔讀一遍自查（tab 縮排、型別、preload 路徑、契約名稱）。
2. **出圖看圖**：`pwsh -NoProfile -File dev/snapshot.ps1`（fixture）→ 打開 `.local/snapshots/` 的 7 張 PNG 逐張看，照快照附錄第 4 節的自查項對照 view spec → 修 → 再出。**最多 3 輪**；L0 第 3 節若寫「codex 不能看圖」，只出 1 輪並在報告寫明「待領導看圖」。
3. 跑 `pwsh -NoProfile -File dev/verify.ps1 -Scope view`，**最多 3 次**。
4. 兩個指令回 75（`GODOT BUSY`）＝L1 在跑，等一下再跑、不計次；連續 3 次 → BLOCKED。

## 硬性限制

- **可寫檔案（列舉，共 15＋1 選配）**：`/game/view/projection.gd`、`/game/view/draw_order.gd`、`/game/view/world_view.gd`、`/game/view/draw_ground.gd`、`/game/view/shapes.gd`、`/game/view/draw_overlay.gd`、`/game/view/input_controller.gd`、`/game/view/selection.gd`、`/game/view/hud.gd`、`/game/view/keymap.gd`、`/game/view/draw_list.gd`、`/game/view/svg_backend.gd`、`/game/tests/cases_view.gd`、`/game/tools/snapshot.gd`、`/dev/snapshot.ps1`；選配 `/game/view/placement.gd`（`input_controller.gd` 會超過 300 行時）。另可寫 `.local/tmp/L2/`、`.local/snapshots/`、`.local/codex/L2-report.md`；Godot 自動產生的上列檔的 `.gd.uid`。
- **禁區**：其他一切，特別是 `game/sim/`、`game/app/`、`game/data/`、`game/tests/verify.gd`、`game/tests/cases_sim.gd`、`game/main.tscn`、`game/project.godot`、`dev/` 其餘、`.gitignore`、`wf/`、`AGENTS.md`。
- Godot 只准跑上面兩個指令；不寫其他測試。不取 resources 的鎖（行程鎖由 `dev/godot.ps1` 自理）。

## 交付

| 產物 | 路徑 |
|------|------|
| 呈現層、T2、快照工具 | `C:\code\mine\mecha-battle\game\view\`、`…\game\tests\cases_view.gd`、`…\game\tools\snapshot.gd`、`…\dev\snapshot.ps1` |
| 快照 | `C:\code\mine\mecha-battle\.local\snapshots\`（7 張 `.svg`＋`.png`）|
| 終局報告 | `C:\code\mine\mecha-battle\.local\codex\L2-report.md` |

## 驗收（就這 6 條）

1. 15 個必要檔都存在，`game/` 下每檔 ≤ 300 行。
2. `Get-ChildItem game/view/*.gd, game/tests/cases_view.gd | Select-String -CaseSensitive -Pattern 'res://sim/|class_name|Camera2D|TileMapLayer|Sprite2D|Polygon2D|InputMap|get_tree\(|\.(png|svg|jpg)"'` 無輸出；`Select-String -Path game/view/*.gd -Pattern '\.submit\('` 只出現在 `input_controller.gd`（及選配 `placement.gd`）。
3. `.local/snapshots/` 下 `start-tilt45`、`start-tilt60`、`start-tilt30`、`start-square`、`combat`、`occluded`、`placement` 七張 `.png` 都存在（PNG 不可行時依 L0 結果改為七張 `.svg`，並在報告寫明）。
4. 終局報告 NOTES 有**逐張**的看圖結論（7 段：看到什麼、修了什麼、剩什麼問題、第幾輪），或寫明「codex 不能看圖、待領導看」。
5. 最後一次 `dev/verify.ps1 -Scope view` 末行 `VERIFY OK (view)`，`verify-normal.log` 有 `PASS T1`、`PASS T2`。
6. `git status --short -- game/sim game/app game/data game/tests/verify.gd game/tests/cases_sim.gd game/project.godot dev/godot.ps1 dev/verify.ps1 wf AGENTS.md .gitignore` 無輸出。

**就這 6 條**，不做其他驗證。

## codex 啟動範本（實作領導用；PowerShell，在 repo 根）

```powershell
$repo  = 'C:\code\mine\mecha-battle'; $lane = 'L2'
$model = 'gpt-6-astra'   # 不可用 → gpt-6.2-astra → gpt-6.1-astra（以 L0 結果檔第 3 節為準）
$codex = Join-Path $env:LOCALAPPDATA 'Programs\OpenAI\Codex\bin\codex.exe'
New-Item -ItemType Directory -Force "$repo\.local\codex", "$repo\.local\tmp\$lane" | Out-Null
@"
目標（goal）：完成 L2 並通過其 6 條驗收。（L0 實測：exec＋--ephemeral 無法設 goal，此行只是純文字目標）
讀 $repo\wf\workflows\dispatch\handoffs\README.md 與 L2-view.md 並完整執行。看圖最多 3 輪、驗證最多 3 次；只跑交接書列出的指令，不另加測試。結束前輸出終局報告並寫到 .local\codex\L2-report.md。
"@ | Set-Content -Encoding utf8 "$repo\.local\codex\$lane-prompt.md"
$p = Start-Process -FilePath $codex -NoNewWindow -PassThru `
  -ArgumentList @('exec','-m',$model,'-s','workspace-write','-C',$repo,'--ephemeral','--json','-o',"$repo\.local\codex\$lane-last.md",'-') `
  -RedirectStandardInput  "$repo\.local\codex\$lane-prompt.md" `
  -RedirectStandardOutput "$repo\.local\codex\$lane.log" `
  -RedirectStandardError  "$repo\.local\codex\$lane.err.log"
$p.PriorityClass = 'BelowNormal'; $p.Id
```

**L0 實測（結果檔 §3）**：`--ephemeral` 下 goal 設不起來（首行 `/goal` 不被解析；`create_goal` 回「非 persistent thread」），沙箱內也啟動不了 shell（跑不了 `dev/*.ps1`）→ 依 plan 風險表本線改 **sonnet 子 agent** 照同一份交接書做；本範本只在使用者另行決定後才用。

stdin＝prompt 檔，讀完即 EOF；L0 第 3 節定案別的寫法就照改。不加 `--trust`、`--dangerously-*`、`--add-dir`；第 3 節寫「需要 `--approve-for-me`」才加。
