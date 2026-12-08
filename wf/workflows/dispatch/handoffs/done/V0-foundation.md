# 任務：3D 共用地基（資料檔、抽出 commands、keymap／HUD 介面、verify 的 view3d scope）

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。**做的人：實作領導親自**（這條線重構現有 2D 檔，要逐位元比對快照，不外派）。前置：工作樹乾淨、HEAD 含 3D spec 與本計畫。後續 V1、V2 依賴本線。

## 背景與唯一目標

3D 呈現層與 2D 共用 HUD、keymap、selection、下令邏輯。唯一目標：**在不改變 2D 行為的前提下，建好 3D 要用的資料檔與共用介面，並讓 `dev/verify.ps1` 有 `view3d` scope**。

第一步必讀：`AGENTS.md` → `wf/WORKFLOWS.md` → `wf/STRUCTURE.md` → [handoffs/README](README.md) → 本檔 → [計畫](../../planning/plans/2026-12-08-view3d-plan.md) → [契約附檔](../../planning/plans/2026-12-08-view3d-plan-contracts.md) 第 1–3、7 節 → spec 的 [bridge](../../planning/specs/2026-12-08-view3d-bridge.md)、[art](../../planning/specs/2026-12-08-view3d-art.md)、[scale](../../planning/specs/2026-12-08-view3d-scale.md) → `wf/workflows/resources.md` → `wf/workflows/common/gotchas.md`。

## 寫死的取捨

1. 抽 `commands.gd` 是**純搬移**：邏輯一行不改，`input_controller.gd` 改成呼叫它。`.submit(` 在 `game/view/` 只留在 `commands.gd`。
2. `projection.gd` 加 `hud_lines()`，輸出與現行 HUD 投影行逐字相同；`hud.gd` 改呼叫 `proj.hud_lines()`。
3. 陣營色值**複製**到 `defs3d.gd`，`shapes.gd` 不動。
4. `defs.gd` 三個 `height` 改 1.5／1.8／2.2 **放在最後一步**，單獨比對。已確認：`game/sim/` 只在 `unit.gd` 賦值、`sim_world.gd` 的 `digest()` 讀它，規則不讀；T8 比的是兩次 digest 相等，不是固定值。2D 畫面若用到 height，快照會變——預期內。
5. 不碰 `game/sim/`、`game/app/`、`game/project.godot`。

## 工作

1. 改動前：`pwsh -NoProfile -File dev/snapshot.ps1 -Source sim`，7 張 PNG 複製到 `.local/tmp/V0/before/`。
2. 寫 `defs3d.gd`、`mech_parts.gd`、`environments.gd`（契約第 2–3 節）。
3. 抽 `view/commands.gd`、改 `input_controller.gd`；`keymap.gd` 加 6 個動作；`projection.gd` 加 `hud_lines()`、`hud.gd` 改呼叫。
4. `verify.gd`／`verify.ps1` 加 view3d scope、T1 view3d 清單（未建容忍）、T9–T12 派發（缺檔 SKIP）。
5. 跑 `dev/verify.ps1 -Scope all` 與快照，逐位元比對 `.local/tmp/V0/before/`（`Get-FileHash`）。
6. 改 `defs.gd` 的 height，再跑一次 verify 與快照，記錄哪幾張變了、為何。
7. 收線：commit 前檢查（無 > 1MB tracked 檔、無 email／Windows 使用者名稱／使用者目錄路徑、`.local/` 未 track），commit `V0: 3D 共用地基`，推 origin main。

## 硬性限制

- **可寫檔案（列舉，共 11）**：`/game/data/defs3d.gd`（新）、`/game/data/mech_parts.gd`（新）、`/game/data/environments.gd`（新）、`/game/data/defs.gd`（只改三個 height）、`/game/view/commands.gd`（新）、`/game/view/input_controller.gd`、`/game/view/keymap.gd`、`/game/view/hud.gd`、`/game/view/projection.gd`、`/game/tests/verify.gd`、`/dev/verify.ps1`；以及上列檔的 `.gd.uid`、`.local/tmp/V0/`。收線登記（dispatch 現役／歷史表、SESSION-LOG）是領導的固定職責，照計畫步驟做，不列入本清單。
- **禁區**：其他一切，特別是 `game/sim/`、`game/app/`、`game/view3d/`（V1–V3 的）、`game/project.godot`、`game/main.tscn`、`dev/godot.ps1`、`dev/snapshot.ps1`、`AGENTS.md`、`.gitignore`。
- 只准 headless；verify 重跑 ≤ 4 次、快照 ≤ 3 次。不另加測試。

## 驗收（就這 6 條）

1. 11 個檔都在，`game/` 下每檔 ≤ 300 行；`Select-String -Path game/view/*.gd -Pattern '\.submit\('` 只出現在 `commands.gd`。
2. 第 5 步：`dev/verify.ps1 -Scope all` 末行 `VERIFY OK`，log 有 `PASS T1`–`PASS T8`，T9–T12 皆 `SKIP`，T1 行尾含「未建」計數。
3. 第 5 步：7 張 2D 快照 PNG 的 hash 與 `before/` 全同（不同就修到同，不得以說明帶過）。
4. 第 6 步：`dev/verify.ps1 -Scope all` 仍 `VERIFY OK`；快照差異逐張列出（變了哪幾張、原因一句）。
5. `dev/verify.ps1 -Scope view3d` 末行 `VERIFY OK (view3d)`。
6. `git status --short -- game/sim game/app game/project.godot game/main.tscn dev/godot.ps1 dev/snapshot.ps1` 無輸出；已 commit 並推送，ls-remote hash 與本地相同。

**就這 6 條。** 終局報告照 handoffs/README 格式，寫到收線證據段（本線無 codex）。

## 完成證據（2026-12-08 收線，實作領導；上線 16:24）

1. PASS：11 檔都在（新增 defs3d、mech_parts、environments、view/commands；改 defs、input_controller、keymap、hud、projection、tests/verify.gd、dev/verify.ps1）；`game/` 最長 cases_sim.gd 229 行；`.submit(` 在 `game/view/*.gd` 只出現在 `commands.gd:23`。
2. PASS：第 5 步 `dev/verify.ps1 -Scope all` 末行 `VERIFY OK`；PASS T1–T8，T9–T12 皆 `SKIP Tn 未建`；T1 行 `(載入 34／缺 0／未建 11)`；破壞跑 exit=4、FAIL 4 條。（第 1 次跑因 input_controller 漏 `const Cmds` preload 而 Parse Error，補上後重跑綠。）
3. PASS：第 5 步 7 張快照 SHA256 與 `.local/tmp/V0/before/` 全同。
4. PASS：第 6 步 height 改 1.5／1.8／2.2 後 `-Scope all` 仍 `VERIFY OK`（T1–T8 PASS）。快照：combat、occluded、start-square、start-tilt30／45／60 變了——2D 機體本體／HP 條／選取頂點以 `project(pos, u.height)` 畫，高度變高、畫得更高（預期內）；placement 不變——該畫面不畫到高度相關的機體部分（推測，未目視）。改後快照存 `.local/tmp/V0/after-height/`。
5. PASS：`dev/verify.ps1 -Scope view3d` 末行 `VERIFY OK (view3d)`。
6. PASS：`git status --short -- game/sim game/app game/project.godot game/main.tscn dev/godot.ps1 dev/snapshot.ps1` 無輸出；commit `V0: 3D 共用地基`，推送與 ls-remote 核對見收線報告。

註：`commands.gd` 的下令函式比契約多一個 `clock` 參數（暫停把關要用；契約允許「可增不可漏」），`main` 參數目前未用。`hud_lines()` 只含 `KY/KZ/ANGLE` 那行（`VIEW` 名與速度同一行，留在 hud.gd）。verify 次數 4／4、快照 3／3。
