# 任務：3D 鏡頭、座標換算、點選的純函式＋T9、T10

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。工人：codex `gpt-6-astra`（不可用依序換 `gpt-6.2-astra`、`gpt-6.1-astra`；codex 完全不能用才改 sonnet 子 agent）。實作領導代跑所有 Godot 指令。前置：V0 已 commit。與 V2 同時跑。

## 背景與唯一目標

3D 呈現層的滑鼠點選與鏡頭全靠自寫數學，headless 可測，不依賴 Camera3D。唯一目標：**寫完 `coords3d`、`cam_rig`、`pick3d` 與 T9、T10，`dev/verify.ps1 -Scope view3d` 回 `VERIFY OK (view3d)` 且 T9、T10 為 PASS**。

第一步必讀（只讀這些）：`AGENTS.md`、`wf/WORKFLOWS.md`、`wf/STRUCTURE.md`、`wf/workflows/common/conventions.md`、`wf/workflows/common/code-map.md`、[handoffs/README](README.md)、本檔、[契約附檔](../../planning/plans/2026-12-08-view3d-plan-contracts.md) 第 1、2、4 節、spec 的 [camera](../../planning/specs/2026-12-08-view3d-camera.md)、[bridge](../../planning/specs/2026-12-08-view3d-bridge.md) 的「座標對應」、[verify](../../planning/specs/2026-12-08-view3d-verify.md) 的 T9、T10；實檔（唯讀）`game/data/defs3d.gd`、`game/data/defs.gd`、`game/tests/verify.gd`、`game/tests/cases_view.gd`（案例檔寫法範本）、`game/sim/grid.gd` 的 `cell_of`（只讀不 preload）。

## 寫死的取捨

1. 三支都是純函式或 RefCounted，不碰 Node、不建 Camera3D、不讀 Input。
2. 簽名照契約第 4 節；可加私有輔助函式，不可改公開簽名。
3. 正交可視高度 `size = 2 × distance × tan(fov/2)`；垂直固定視角、水平依寬高比。
4. 常數名用 `Coords3`、`Rig`、`Pick3`、`D3`，不可與內建型別同名；`cam_rig` 用 `setup()` 初始化，`_init` 不收參數。
5. `cases_view3d.gd` 只測 verify spec 寫的 T9、T10 內容，單位與 grid 用 Dictionary／小型假物件，**不 preload `res://sim/`**。誤差門檻 0.001 格。

## 工作

1. 寫 `coords3d` → `cam_rig` → `pick3d` → `tests/cases_view3d.gd`（介面照 `verify.gd` 對 `cases_*.gd` 的呼叫方式）。寫完逐檔自查（tab 縮排、型別、preload 路徑、契約名稱）。
2. 寫完即結束本次執行，報告寫「請求代跑 view3d 驗證」。**你起不了 shell，不跑任何指令**；可用 node_repl 讀檔。
3. 領導代跑 `pwsh -NoProfile -File dev/verify.ps1 -Scope view3d`，以 `codex exec resume` 交回輸出；你修。**驗證回合 ≤ 3**，用盡仍紅 → BLOCKED 附現況。
4. 變紅證明：T9、T10 各挑一個常數改壞，請領導在上述回合內順便跑一次看到 FAIL 再改回（算在 3 回合內），結果寫進 NOTES。

## 硬性限制

- **可寫檔案（列舉，共 4）**：`/game/view3d/coords3d.gd`、`/game/view3d/cam_rig.gd`、`/game/view3d/pick3d.gd`、`/game/tests/cases_view3d.gd`；Godot 自動產生的上列檔 `.gd.uid`；`.local/tmp/V1/`；`.local/codex/V1-report.md`。
- **禁區**：其他一切，特別是 `game/view3d/` 的其他檔（V2、V3 的）、`game/view/`、`game/data/`、`game/sim/`、`game/app/`、`game/tests/verify.gd`、`dev/`、`wf/`、`AGENTS.md`。
- 不另加測試、不寫自我檢查腳本、不跑 Godot。

## 交付

| 產物 | 路徑 |
|------|------|
| 純函式＋案例 | `game/view3d/coords3d.gd`、`cam_rig.gd`、`pick3d.gd`、`game/tests/cases_view3d.gd` |
| 終局報告 | `.local/codex/V1-report.md` |

## 驗收（就這 5 條）

1. 4 個檔都在，每檔 ≤ 300 行。
2. `Select-String -Path game/view3d/coords3d.gd,game/view3d/cam_rig.gd,game/view3d/pick3d.gd,game/tests/cases_view3d.gd -CaseSensitive -Pattern 'res://sim/|class_name|extends Node|Camera3D\.new|Input\.|get_tree\('` 無輸出。
3. 最後一次 `dev/verify.ps1 -Scope view3d` 末行 `VERIFY OK (view3d)`，log 有 `PASS T9`、`PASS T10`。
4. 終局報告 NOTES 寫明 T9、T10 各自改壞哪個常數、看到的 FAIL 行。
5. `git status --short -- game/view game/data game/sim game/app game/tests/verify.gd dev wf AGENTS.md` 無輸出（V2 同時段改的 `game/view3d/` 其他檔不計）。

**就這 5 條**，不做其他驗證。

## codex 啟動（沿用 2026-12-08 定案，實作領導用）

- `Start-Process codex exec -m gpt-6-astra -s workspace-write -C <repo> --json -o .local/codex/V1-last.md -`，`-RedirectStandardInput` 指向 `.local/codex/V1-prompt.md`。**不加 `--ephemeral`**；不加 bypass 旗標、不關沙箱、不改 codex 設定。
- prompt 開頭：先以 `create_goal` 設目標再做事、未達成不要結束；第一步讀上面的必讀清單。**prompt 不要禁用 node_repl**（上一輪禁用導致空轉）。
- 續跑：`codex exec resume <thread id>`，把 verify 輸出貼回。總回合（含首跑）≤ 4。

## 完成證據（2026-12-09 收線，實作領導核）

- 工人：codex `gpt-6-astra`，thread `01a25842-93b1-70f0-901c-00cb343a0337`（首跑＋2 次 `exec resume`，總回合 3／4）；首跑約 2 分鐘寫完 4 檔，goal 有效、未空轉、未越界、未加碼測試。
- 領導代跑 view3d 驗證 3／3 回合：①首跑全綠 ②變紅證明 ③還原後全綠。
1. PASS — 4 檔都在：coords3d 36、cam_rig 134、pick3d 121、cases_view3d 117 行。
2. PASS — 指定 `Select-String`（`res://sim/|class_name|extends Node|Camera3D\.new|Input\.|get_tree\(`）無輸出。
3. PASS — 回合 3 `dev/verify.ps1 -Scope view3d`：`PASS T1 腳本可載入 (載入 13／缺 0／未建 6)`、`PASS T9 3D 座標與鏡頭`、`PASS T10 3D 點選`、末行 `VERIFY OK (view3d)`，0 個 `SCRIPT ERROR`；log 存 `.local/tmp/V1/verify-final.log`。收線前完整 `dev/verify.ps1` 也 `VERIFY OK`（T1–T11 PASS、T12 SKIP 未建）。
4. PASS — 回合 2 把 `T9_EXPECTED_WORLD` 改 `Vector3(1.0, 2.0, -0.5)`、`T10_NEAREST_ID` 改 1：`FAIL T9 3D 座標與鏡頭: coordinate mapping differs from expected world point`、`FAIL T10 3D 點選: ray crossing two units did not select nearest unit`、`VERIFY FAIL: 正常跑 exit=3`（`.local/tmp/V1/verify-redproof.log`）；已還原。報告 `.local/codex/V1-report.md`。
5. PASS — `git status --short -- game/view game/data game/sim game/app game/tests/verify.gd dev wf AGENTS.md` 只有領導改的 `wf/` 兩檔（SESSION-LOG、dispatch 領地表上線時間），工人未動禁區。

註：簽名照契約第 4 節，無偏離。新檔未產生 `.gd.uid`（headless 不產生）。
