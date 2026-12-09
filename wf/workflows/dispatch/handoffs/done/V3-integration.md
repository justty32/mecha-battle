# 任務：3D 場景、輸入、2D／3D 切換與整合收尾

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。**分兩手、清單不重疊**：節點 6 支＋T12 由 codex `gpt-6-astra`（換用順序同 V1）寫、領導代跑；`main.gd`、截圖入口、`play2d.cmd`、文件由**實作領導親自**寫並監督合流。前置：V1、V2 都已 commit。

## 背景與唯一目標

把 V1 的鏡頭／點選與 V2 的網格接成可玩的 3D 畫面，並讓 2D 保留為除錯視圖。唯一目標：**`--view=3d`（預設）與 `--view=2d` 都能起、F4 可切換，`dev/verify.ps1 -Scope all` 全綠（T1–T12），headless 冒煙通過，3D 畫面交使用者目視**。

第一步必讀（工人只讀這些）：`AGENTS.md`、`wf/WORKFLOWS.md`、`wf/STRUCTURE.md`、`wf/workflows/common/conventions.md`、`code-map.md`、[handoffs/README](README.md)、本檔、[契約附檔](../../planning/plans/2026-12-08-view3d-plan-contracts.md) 全文、spec 的 [bridge](../../planning/specs/2026-12-08-view3d-bridge.md)、[camera](../../planning/specs/2026-12-08-view3d-camera.md)、[art](../../planning/specs/2026-12-08-view3d-art.md) 的物件對照表、[scale](../../planning/specs/2026-12-08-view3d-scale.md) 的環境與高度提示、[verify](../../planning/specs/2026-12-08-view3d-verify.md) 的 T12；實檔（唯讀）`game/view3d/` 的 V1、V2 檔、`game/view/` 全部、`game/data/*.gd`、`game/app/main.gd`、`game/tests/verify.gd`。領導另讀 `wf/workflows/resources.md`、計畫的「待驗證」表。

## 寫死的取捨

1. 節點結構與對帳規則照 bridge；`WorldView3D` 接縫照契約第 6 節。節點上除顯示朝向外不存模擬狀態。
2. `input3d.gd` 只讀輸入、改 `cam_rig`、經 `pick3d` 與 `view/commands.gd` 下令；**不直接寫 `world`**。F2＝`proj.cycle_preset()`；F3＝建築半透明。PageUp／PageDown 本輪只認鍵不下令（模擬沒有 `alt`），HUD 不顯示也可。
3. 環境只做 `ground`；高度提示（落點圈、垂線）程式寫好但 `alt` 恆 0 時不出現。陰影開關照環境定義。
4. 血條、框選矩形畫在 `overlay3d`（CanvasLayer）用 `cam_rig.project()`，不用 3D 看板。
5. 不改 `game/project.godot`（不指定繪製方式）；不開視窗。
6. `snapshot3d.ps1 -Method window|movie|wsl` 在啟動 Godot **之前**印 `NOT AUTHORIZED` 並 exit 2；`-Method wire` 印 `NOT IMPLEMENTED` 並 exit 3。`snapshot3d.gd` 寫好建世界、建 `WorldView3D`、套預設、等幀的骨架，存圖那一步留成單一函式，未授權方法不會走到。
7. `cases_scene3d.gd`（T12）可 `load("res://sim/sim_world.gd")` 建世界；不進場景樹，直接呼叫 `sync_now()`／`reset_world()`。

## 工作

1. **工人**：`materials3d`／`mech_builder` 用法讀 V2 檔；寫 `env3d` → `ground3d` → `markers3d` → `overlay3d` → `world_view3d`（超 300 行拆 `unit_nodes.gd`）→ `input3d` → `tests/cases_scene3d.gd`。寫完結束並寫「請求代跑」。可用 node_repl 讀檔，不跑指令。
2. **領導（與 1 同時）**：`main.gd` 的 `--view`、F4、`--smoke-frames`／`--smoke-toggle`（契約第 8 節）；`snapshot3d.gd`、`dev/snapshot3d.ps1`（照 `dev/snapshot.ps1` 寫法、經 `dev/godot.ps1`、輸出 `.local/snapshots3d/`）；`dev/play2d.cmd`（照 `dev/play.cmd` 加 `--view=2d`；只寫不執行）。
3. **合流（領導代跑）**：`dev/verify.ps1 -Scope all`、冒煙 3D、冒煙 3D＋切換、冒煙 `--view=2d`。結果以 `codex exec resume` 交回工人修；**驗證回合 ≤ 4**（每回合可含上述各跑一次），用盡仍紅 → BLOCKED。
4. 變紅證明：T12 改壞一個常數看到 FAIL 再改回（算在回合內）。
5. **領導收尾**：文件對齊（契約第 9 節）；WAIT_USER 加一行「3D 目視 8 項」指到 `wait-user/visual.md`；收線 commit `V3: 3D 場景與整合` 並推送。

## 硬性限制

- **工人可寫（列舉，共 7＋1 選配）**：`/game/view3d/world_view3d.gd`、`/game/view3d/env3d.gd`、`/game/view3d/ground3d.gd`、`/game/view3d/markers3d.gd`、`/game/view3d/overlay3d.gd`、`/game/view3d/input3d.gd`、`/game/tests/cases_scene3d.gd`；選配 `/game/view3d/unit_nodes.gd`；上列 `.gd.uid`；`.local/tmp/V3/`；`.local/codex/V3-report.md`。
- **領導可寫（列舉，共 4＋文件）**：`/game/app/main.gd`、`/game/tools/snapshot3d.gd`、`/dev/snapshot3d.ps1`、`/dev/play2d.cmd`；文件：`wf/workflows/common/code-map.md`、`common/conventions.md`、`testing.md`、`wf/wait-user/visual.md`、`wf/WAIT_USER.md`、`planning/plans/2026-12-08-prototype-plan-contracts.md`（只追加「3D 接縫」一節）。收線登記（dispatch 現役／歷史表、handoffs/README 表、SESSION-LOG、planning roadmap）是領導每條線收線的固定職責，照計畫步驟做，不列入線的清單。
- **禁區（兩手皆是）**：V0–V2 的檔（若必須改，停下由領導判斷並在證據段記錄）、`game/sim/`、`game/app/sim_clock.gd`、`game/project.godot`、`game/main.tscn`、`dev/godot.ps1`、`dev/verify.ps1`、`dev/snapshot.ps1`、`AGENTS.md`、`.gitignore`。
- 不開視窗、不執行 `dev/play.cmd`／`play2d.cmd`；不另加測試。

## 驗收（就這 8 條）

1. 工人 7 檔＋領導 4 檔都在，`game/` 下每檔 ≤ 300 行。
2. `Select-String -Path game/view3d/*.gd,game/view/*.gd -Pattern '\.submit\('` 只出現在 `view/commands.gd`；`Select-String -Path game/view3d/*.gd -CaseSensitive -Pattern 'res://sim/|class_name'` 無輸出。
3. 最後一次 `dev/verify.ps1 -Scope all` 末行 `VERIFY OK`，log 有 `PASS T1`–`PASS T12`，T1 行尾「未建 0」。
4. 3D 冒煙（`--smoke-frames=120`）輸出 `SMOKE OK view=3d`，log 無 `SCRIPT ERROR`／`ERROR:`。
5. 3D＋切換冒煙（`--smoke-toggle`）與 `--view=2d` 冒煙皆 `SMOKE OK`，切換後印出的節點數與單位數相符、log 無錯。
6. `pwsh -NoProfile -File dev/snapshot3d.ps1 -Method window`、`-Method movie`、`-Method wsl` 皆印 `NOT AUTHORIZED` 且 exit 2；`-Method wire` exit 3；跑的過程沒有啟動 Godot。
7. `dev/snapshot.ps1 -Source sim` 的 7 張 2D PNG 與 V0 收線時的 hash 相同（或差異逐張說明）。
8. 文件對齊 5 處已改；`git status --short` 無輸出；已推送，ls-remote hash 與本地相同。

**就這 8 條。** 工人終局報告照 handoffs/README 格式寫 `.local/codex/V3-report.md`（只報 1–5 中與其檔有關者，條號照本段）。

## codex 啟動

同 [V1](done/V1-camera.md) 末段，線名換 `V3`。總回合（含首跑）≤ 5。

## 完成證據（2026-12-09 收線，實作領導核）

- 工人：codex `gpt-6-astra`，thread `01a2584c-39c2-73d3-b385-a20cc4cbb084`（首跑＋3 次 `exec resume`，總回合 4／5）；首跑約 5 分鐘寫完 7 檔，goal 有效、未空轉、未越界、未加碼測試；報告 `.local/codex/V3-report.md`。
- 領導代跑驗證 4／4 回合：①T12 引發 SCRIPT ERROR（案例把單位 `order` 設成送單用的 `{"type":"STOP"}`，movement 讀 `order.pos`）→ 改 `{}` ②全綠＋三冒煙 OK ③變紅證明 ④還原後全綠。回合 1 另有兩次冒煙無效（領導的暫存冒煙腳本把陣列參數黏成一個字串、逾時殘鎖），修腳本後重跑，不算工人回合。
1. PASS — 工人 7 檔（env3d 29、ground3d 106、markers3d 121、overlay3d 65、world_view3d 243、input3d 219、cases_scene3d 148 行；未拆 unit_nodes）＋領導 4 檔（main.gd、tools/snapshot3d.gd、dev/snapshot3d.ps1、dev/play2d.cmd）都在；`game/` 下無 >300 行的 `.gd`。
2. PASS — `.submit(` 只命中 `view/commands.gd:23`；`res://sim/|class_name`（view3d，大小寫敏感）無輸出。
3. PASS — 最終 `dev/verify.ps1`（all）：`PASS T1 腳本可載入 (載入 45／缺 0／未建 0)`、PASS T2–T12、破壞跑 exit=5 FAIL 5 條、末行 `VERIFY OK`；正常跑 log 0 個 `SCRIPT ERROR`／`ERROR:`（`.local/tmp/V3/verify-final*.log`）。變紅證明：`EMPTY_COUNT` 0→1 得 `FAIL T12 3D 場景對帳: 換世界時未立即清表`、`VERIFY FAIL: 正常跑 exit=1`（`.local/tmp/V3/verify-redproof.log`），已還原。
4. PASS — `--smoke-frames=120`：`SMOKE OK view=3d units=12 nodes=12 buildings=12 building_nodes=12`，log 無錯（`.local/tmp/V3/smoke3d-final.log`）。
5. PASS — `--smoke-toggle`：`SMOKE TOGGLE view=2d children=3`、`SMOKE TOGGLE view=3d children=4`、`SMOKE OK view=3d units=12 nodes=12`；`--view=2d`：`SMOKE OK view=2d units=12 nodes=0`（2D 無單位節點，nodes 固定 0）；log 皆無錯。
6. PASS — `window`／`movie`／`wsl` 皆印 `NOT AUTHORIZED` exit 2、`wire` 印 `NOT IMPLEMENTED` exit 3；前後 Godot 行程數 0／0，未建 `.local/snapshots3d`。
7. PASS — `dev/snapshot.ps1 -Source sim` 的 7 張 PNG 與 V0 收線（`.local/tmp/V0/after-height/`）SHA256 全同（`.local/tmp/V3/snapshot2d-hash-final.txt`）。
8. 部分偏離 — 文件 5 處已改（conventions、code-map、testing、wait-user/visual、prototype contracts 第 9 節）＋收線登記；已 commit，**未推送**：本輪調度者指示「不 push」優先於交接書（權重：調度者 > 交接書），推送留給使用者／調度者。

偏離與註記：
- 領導改了 V1 的 `cam_rig.gd`（+4 行）：加唯讀屬性 `preset_name`（回傳 `preset`），因共用 HUD 讀 `proj.preset_name`，不加則 3D 下 HUD 報錯。契約「可加欄位不可改名」範圍內。
- `wait-user/visual.md` 未整份換成 3D 8 項：原 2D 清單中與視圖無關的 3 項玩法（繞路、暫停下令、開關 2–8）保留為「玩法 3 項」，免得丟掉待驗項。
- 材質屬性名（albedo_color、shading_mode、transparency、no_depth_test、render_priority）與陰影、霧屬性：冒煙與 T12 實際建出機體與標記，無 SCRIPT ERROR／ERROR——只證明存在、不證明畫面效果（待驗證第 3、6 項的效果交目視）。
- 共用 HUD 的說明行仍是 2D 文字（如 `F3 OUTLINE`），3D 下 F3＝建築半透明；未改（`hud.gd` 是 V0 檔），留待目視後一起調。
- voxel 未做（`mech_parts.gd` 無 `voxel_sample`）；F1 的 ray 誤差在 `world_view3d.camera_ray_error()` 已寫，headless 回 0、視窗內才有意義。
