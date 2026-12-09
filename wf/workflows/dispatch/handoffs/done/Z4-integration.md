# 任務：z 軸整合（`--scenario` 啟動、啟動檔、基準軌跡定案、文件對齊）

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。**做的人**（2026-12-09 分工更正，使用者要求「寫程式的應該是 codex」）：**4 個程式檔由 codex 寫**（`main.gd` 用 gpt-6-astra；兩個 `.cmd` 純機械可用 gpt-6-sol），先 `create_goal`、少測試、只寫列舉的檔；**實作領導（opus）只做 prompt、代跑驗證、定案基準軌跡與冒煙、文件對齊、commit**。單行級修正領導可自改，但要列進證據段。前置：Z1、Z2、Z3 都已收線並 commit；領導已在 Z1–Z3 全收線後 compact。

## 背景與唯一目標

三條平行線只靠契約對接，要在一處接起來並證明單層行為沒變。唯一目標：**讓 `--scenario=space|sea` 起得來，並以基準軌跡 `Z4/trace-after.txt` 與 `Z0/trace-before.txt` 逐位元相同定案「單層行為不變」**。

必讀：`AGENTS.md` → `wf/WORKFLOWS.md` → `wf/STRUCTURE.md` → [handoffs/README](README.md) → 本檔 → [plan](../../planning/plans/2026-12-09-zaxis-plan.md) 步驟 4–5 與「Z4 文件對齊」節 → [契約](../../planning/plans/2026-12-09-zaxis-plan-contracts.md) 第 1、9 節 → spec [rules](../../planning/specs/2026-12-09-zaxis-rules.md) 第 5 節、[view](../../planning/specs/2026-12-09-zaxis-view.md) 第 6 節 → `wf/workflows/resources.md`；Z1–Z3 收線證據與 `.local/codex/Z1-report.md`（有無用 `formation.gd`）。

## 寫死的取捨

1. `main.gd` 照契約第 9 節：認 `--scenario=space|sea` → `ScenarioLayers.data(值)`，重開（R）沿用；其他值 `push_warning` 一次用預設；沒帶 → `Scenario.data()`，**行為一字不改**。冒煙行尾只在帶 `--scenario` 時加 ` scenario=<值> layers=<n>`。
2. `dev/play-space.cmd`、`play-sea.cmd` 照 `dev/play.cmd` 加 `-- --scenario=…`；**只寫不執行**。`tools/snapshot.gd` 不讀此旗標。
3. `verify.gd` 只在 Z1 用了選配 `sim/formation.gd` 時把它加進 `SCRIPTS_SIM`；沒用就不動。
4. **基準不得重錄**：`trace-after` 與 before 不同 → 退回 Z1（另開回合），不得重錄 before、不得以說明帶過。
5. 驗證過程發現 Z1–Z3 的檔要改 → 停下，退回該線或記證據段由調度者判斷，不在本線順手改。

## 工作

1. 寫 `main.gd`、兩個啟動檔；視取捨 3 改 `verify.gd`。
2. 跑 `pwsh -NoProfile -File dev/verify.ps1`（all）。
3. 錄 after：`pwsh -NoProfile -File dev/godot.ps1 --headless --path game --script res://tools/trace.gd -- --out <repo 絕對路徑>/.local/tmp/Z4/trace-after.txt`，與 `.local/tmp/Z0/trace-before.txt` 用 `(Get-FileHash A).Hash -eq (Get-FileHash B).Hash` 比。
4. `pwsh -NoProfile -File dev/snapshot.ps1 -Source sim`，7 張與 `.local/tmp/Z0/snap-before/` 比 SHA256。
5. 冒煙 5 次（`pwsh -NoProfile -File dev/godot.ps1 --headless --path game -- --smoke-frames=120` 再加：無／`--smoke-toggle`／`--view=2d`／`--scenario=space`／`--scenario=sea --view=2d`），每次自加逾時，log 存 `.local/tmp/Z4/`。
6. 文件對齊（照 plan「Z4 文件對齊」節）＋ WAIT_USER 一行「z 軸目視 7 項」指到 `wf/wait-user/visual.md`。
7. commit `Z4: z 軸整合`。commit 後 `git push origin main`（使用者已授權，見 `wf/workflows/common/user.md`；不 force，被拒就停下回報；調度者當輪另有指示以調度者為準）。收輪照 plan 步驟 5；之後與使用者商量 compact。

## 硬性限制

- **可寫程式檔（列舉，共 4）**：`/game/app/main.gd`、`/game/tests/verify.gd`（僅取捨 3 的情形）、`/dev/play-space.cmd`（新）、`/dev/play-sea.cmd`（新）；上列 `.gd.uid`；`.local/tmp/Z4/`。
- **可寫文件（列舉）**：`wf/workflows/common/code-map.md`、`common/conventions.md`、`wf/workflows/testing.md`、`dev-env.md`、`wf/wait-user/visual.md`、`wf/WAIT_USER.md`、`planning/plans/2026-12-08-prototype-plan-contracts.md`（只追加「z 軸」一節指到 zaxis 契約）、`planning/plans/2026-12-08-view3d-plan-contracts.md`（只在第 4 節補 `unit_alt_at`）、`planning/specs/2026-12-08-view3d-scale.md`（只在檔頭註明 z 軸部分已被取代）。收線登記（dispatch 現役／歷史表、handoffs/README 表、SESSION-LOG、planning roadmap）是領導固定職責，不列入。
- **禁區（排除法）**：上列以外所有 `game/`、`dev/` 檔，特別是 Z0–Z3 的檔（含 `game/tools/trace.gd`）、`game/sim/`、`game/view/`、`game/view3d/`、`game/data/`、`game/tests/cases_*.gd`、`game/app/sim_clock.gd`、`game/project.godot`、`game/main.tscn`、`dev/godot.ps1`、`dev/verify.ps1`、`dev/snapshot*.ps1`、`dev/play.cmd`、`dev/play2d.cmd`、`AGENTS.md`、`.gitignore`。
- 只准 headless：不開視窗、不執行 `dev/play*.cmd`、`dev/editor.cmd`、`dev/snapshot3d.ps1`；不取任何鎖。
- **測試上限**：新 T 0 個；本線無新檢查，無變紅步驟。不另加測試、不寫臨時測試腳本。verify ≤ 3 次、trace 錄製 1 次（after，不重錄）、快照 ≤ 2 次、冒煙每種 ≤ 2 次。
- **件數 gate**：要寫清單外任何檔。**容量 gate**：任一 `.gd` > 300 行（`main.gd` 現 174 行）、或次數用盡仍紅。任一觸發停下報調度者。

## 驗收（就這 6 條，硬性）

1. `dev/verify.ps1` 末行 `VERIFY OK`，log 有 `PASS T1`–`PASS T15`、T1 行尾 `缺 0`；`git diff --stat <Z0 前 HEAD> HEAD -- game/tests` 只列 `verify.gd`、`cases_layers.gd`。
2. **`.local/tmp/Z4/trace-after.txt` 與 `.local/tmp/Z0/trace-before.txt` 比印 `True`**，after 末行 `TRACE OK ticks=1800`；`False` 退回 Z1。
3. 2D 快照 7 張 SHA256 與 `snap-before/` 全同。
4. 冒煙 5 次都 `SMOKE OK`、log 無 `SCRIPT ERROR`／`ERROR:`；`--scenario=space` 與 `--scenario=sea --view=2d` 兩次行尾含 `layers=2`。
5. `Get-ChildItem game/sim/*.gd, game/app/sim_clock.gd | Select-String -CaseSensitive -Pattern '\b(Node|Input|DisplayServer|get_tree|randf|randi|class_name)\b|Time\.|OS\.|res://view/'` 無輸出；`game/` 下所有 `.gd` ≤ 300 行；`Select-String -Path game/view/*.gd,game/view3d/*.gd -Pattern '\.submit\('` 只在 `view/commands.gd`。
6. 「Z4 文件對齊」各處已改；`git log -1 --format=%s` 為 `Z4: z 軸整合`；`git status --short` 無輸出。

**就這 6 條。** 終局報告照 handoffs/README 格式，寫到收線證據段（2026-12-09 收線更正：本線程式由 codex 寫，報告另在 `.local/codex/Z4-report.md`）。

> 自查：「唯一目標」定案軌跡，取捨 4 禁止重錄、工作 3 只錄 after，三者一致；衝突以 plan 步驟 4 為準。

## 完成證據（2026-12-09 收線，實作領導核；上線 10:32）

工人報告原文（第 6 條由領導收線時補成 PASS）：

```
=== FINAL REPORT Z4 ===
STATUS: DONE
SUMMARY: Z4 程式已完成，領導首回合代跑驗收 1–5 全數通過；文件與 commit 由領導接續。
FILES CHANGED:
- game/app/main.gd（修改）
- dev/play-space.cmd（新增）
- dev/play-sea.cmd（新增）
- .local/codex/Z4-report.md（新增）
ACCEPTANCE:
1. PASS — 領導代跑 dev/verify.ps1：exit 0，PASS T1 腳本可載入 (載入 49／缺 0／未建 0)、PASS T2–T15；破壞跑 exit=7（FAIL 7 條），末行 VERIFY OK。證據：.local/tmp/Z4/verify-r1.log。領導確認 git diff --stat a0babe9 HEAD -- game/tests 只列 cases_layers.gd、verify.gd。
2. PASS — 領導確認 .local/tmp/Z4/trace-after.txt 末行 TRACE OK ticks=1800；與 .local/tmp/Z0/trace-before.txt 的 SHA256 皆為 13D127DC…2203，比對 True。
3. PASS — 領導代跑 dev/snapshot.ps1 -Source sim：SNAPSHOT OK source=sim failures=0；7 張與 snap-before SHA256 全同。證據：.local/tmp/Z4/snap-compare.txt。
4. PASS — 領導代跑指定 5 次冒煙，全 exit 0、SMOKE OK，log 無 SCRIPT ERROR／ERROR:。無旗標 view=3d tick=28；--smoke-toggle view=3d tick=29；--view=2d view=2d tick=28；space：SMOKE OK view=3d units=12 nodes=12 buildings=28 building_nodes=28 tick=28 scenario=space layers=2；sea 加 --view=2d：SMOKE OK view=2d units=12 nodes=0 buildings=28 building_nodes=0 tick=28 scenario=sea layers=2。證據：.local/tmp/Z4/smoke-*.log。
5. PASS — 領導確認 sim 硬規則 Select-String 0 筆；game/ 53 支 .gd 均 ≤ 300 行（main.gd 191 行）；.submit( 只在 view/commands.gd:23。證據：.local/tmp/Z4/check5.txt。
6. PASS（領導收線核）— 「Z4 文件對齊」各處已改（code-map、conventions、testing、dev-env、wait-user/visual、WAIT_USER、原型契約第 10 節、view3d 契約第 4 節、scale spec 檔頭）；commit `Z4: z 軸整合` 後 `git status --short` 無輸出。
NOTES: 領導回報驗證回合 1/4 全綠；本次只更新報告，未修改任何程式。驗收 1–5 依領導提供的代跑證據記錄，工人未執行指令。3 個程式檔已於首跑逐檔靜態自查；未新增測試／檢查腳本，未修改 wf/ 或 verify.gd。STATUS DONE 依本輪指示表示程式工人任務完成，第 6 條仍待領導；無契約偏離。
=== END ===
```

- 領導逐條核：① `.local/tmp/Z4/verify-r1.log` 末行 `VERIFY OK`、PASS T1–T15、T1 `(載入 49／缺 0／未建 0)`；`git diff --stat a0babe9 HEAD -- game/tests` 只列 `cases_layers.gd`、`verify.gd`。② `.local/tmp/Z4/trace-after.txt` 末行 `TRACE OK ticks=1800`，SHA256 `13D127DCAFCD48BC5A85BDAC6E5356FF8EBE7A3B19D67FBF1ADBD45E906F2203`，與 `.local/tmp/Z0/trace-before.txt` 相同（`True`），只錄 1 次。③ `.local/tmp/Z4/snap-compare.txt` 7 列皆 `True`。④ `.local/tmp/Z4/smoke-{plain,toggle,2d,space,sea2d}.log` 各 1 次、全 exit 0、`SCRIPT ERROR`／`ERROR:` 0 筆。⑤ `.local/tmp/Z4/check5.txt`（`check5.ps1` 只是把驗收第 5 條三條指令寫成檔以免 bash 轉義，不是測試）。
- 次數：verify 1／3、trace 1／1、快照 1／2、冒煙每種 1／2。
- 工人：codex `gpt-6-astra`，thread `01a258a5-cd6f-7d42-bf72-054e63609024`；3 個程式檔（含 2 個 `.cmd`）併在同一回合、沒另起 sol；首跑約 1 分鐘寫完，回合 2／4（首跑＋1 次 `exec resume` 只改終局報告）；goal 有效、未空轉、未越界、未加測試。
- 取捨 3：Z1 未用 `formation.gd` → `verify.gd` 不動。
- 領導親手改的程式行：無。
- 偏離交接書：① 本檔末句原寫「本線無 codex」，與分工更正後實情不符，已更正；② 收線時 `dispatch/README.md` 逼近 8 KB，照 STRUCTURE 把領地三表拆到 `dispatch/CLAIMS.md`（README 留導航）。
- 新癖好：無新觀察。
