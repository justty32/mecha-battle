# 原型 L0 結果（2026-12-08）

[plan](2026-12-08-prototype-plan.md)｜[契約](2026-12-08-prototype-plan-contracts.md)｜[快照附錄](2026-12-08-prototype-plan-snapshot.md)

L0 地基線的實測結果。證據檔都在 `.local/tmp/L0/`、`.local/tmp/codex-probe/`、`.local/codex/probe*`（不進 git）。

## §1 環境重導向

**通過（做法 1：行程內 `APPDATA`／`LOCALAPPDATA` 重導向）**，退路未啟用、未放 `._sc_`。

- 快照：`.local/tmp/L0/audit-A.csv`、`audit-B.csv`（空等 15 秒）、`audit-C.csv`（經 `dev/godot.ps1` headless 跑 `.local/tmp/envcheck/` 一次後），各 936 列。
- A→B：`NO DIFF`；**B→C：`NO DIFF`**。L0 全部 Godot 執行結束後再取 `audit-D.csv`，A→D 仍 `NO DIFF`：`%APPDATA%\Godot`、`%LOCALAPPDATA%\Godot` 都沒被動到。
- `.local/godot/` 新檔一例：`.local/godot/appdata/Godot/app_userdata/envcheck/logs/godot.log`。
- `dev/godot.ps1` 另把 `TEMP`／`TMP` 指到 `.local/godot/temp/`（多一層保險）。
- 第 1 步：L0 開始時沒有任何 Godot 行程；後來出現的 mecha-srpg 行程用的是它自己 repo 的執行檔（`…\mecha-srpg\Godot_v4.7.2-stable_win64_console.exe`），不是本 repo 的。L0 沒碰它。

## §2 待驗證第 2–11 項＋A、B

| # | 結果 | 證據 | 退路 |
|---|------|------|------|
| 2 | `debug/file_logging/enable_file_logging=false` 與 `.pc=false` 有效 | 關：`app_userdata/envlog-off/logs` 不存在；開：`envlog-on/logs` 存在 | 未啟用 |
| 3 | 未試 `._sc_`（做法 1 已通過，交接書限定退路才建）；mecha-srpg 用自己的執行檔 | `.local/tmp/L0/step1-godot-procs.txt`、行程列表 | 未啟用 |
| 4 | headless `--script` 與 `--quit-after` 都**不會**產生 `.gd.uid`，也**不會**建 `.godot/` | 跑完後 `game/`、`envcheck/`、`envitems/` 檔案清單 | — |
| 5 | 見 §3、§4 | `.local/codex/probe1–4.*` | — |
| 6 | 沒有 `.godot/` 時 `preload` 正常；`class_name` **不可用**（`Parse Error: Identifier "EnvNamed" not declared`） | `item-items.log` 的 ITEM6 | 設計本來就不靠 `class_name` |
| 7 | 見表下的「第 7 項」 | `item-err_runtime.log`、`item-err_preload.log`、`item-argnest.log` | `verify.ps1` 加逾時（預設 180 秒，只終止自己起的行程樹）＋比對 `SCRIPT ERROR` |
| 8 | `DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES` 不切角 | (1,0) 實心時 (0,0)→(1,1) 路徑＝`[(0,0),(0,1),(1,1)]`；無障礙＝`[(0,0),(1,1)]` | 未啟用 |
| 9 | `--headless --quit-after 5` 跑主場景：`_ready` 1 次、`_process` 5 次、`_draw` 6 次，exit 0 | `item-scene.log` | 可選冒煙可行 |
| 10 | CanvasLayer、Label、`queue_redraw`、`draw_arc`、`draw_polyline`、`draw_colored_polygon`、`draw_string`、`OS.get_cmdline_user_args`、`ThemeDB.fallback_font` 都存在 | `item-items.log` 的 ITEM10 | 未啟用 |
| 11 | 手寫 `main.tscn`（`format=3`，ext_resource 不帶 uid）可以載入執行 | `item-scene.log` | 未啟用 |
| A | 可以：`load_svg_from_string` 後 `save_png(<.local 下絕對路徑>)` 寫出 PNG（中心像素紅、角落白） | `.local/tmp/codex-probe/probe.png`、`item-items2.log` | — |
| B | **不行**：SVG 的 `<text>` 不會畫進 PNG（白底黑字 200×60，暗像素 0） | `svgtext.png`、`item-items2.log` | **啟用**：PNG 改用線段字，或文字只留在 SVG（L2 二選一） |

**第 7 項**：
- `_init` 本身出現執行期錯誤時，會印 `SCRIPT ERROR`，但 **Godot 不會退出**：`quit()` 沒被呼叫，行程一直掛著。L0 跑到逾時後，只終止自己起的那個行程。
- 在被呼叫的函式裡出錯時，該函式中止並回傳預設值：回傳型別是 `String` 的函式會回 `""`，等於回報 PASS。呼叫端會繼續跑，exit code 不受影響。
- `preload` 一個不存在的檔：印 `SCRIPT ERROR: Parse Error: Preload file … does not exist`，exit 1。

**引數**：使用者參數寫成 `--x=C:\…` 時，Godot 會在冒號處把它切成兩段（`["--out=C", "\\code\\…"]`）。把絕對路徑當成獨立的一個引數傳就不會被切。

## §3 codex

- **可用模型**：`gpt-6-astra` 4 次都可用（codex-cli 0.174.0）。6.2／6.1 沒試。
- **goal 寫法定案：在 `exec --ephemeral` 下 a、b 都不行。**
  - a：prompt 首行 `/goal …` 不會被解析，`--json` 也沒有 goal 事件，只被當成一般文字。
  - b：模型確實呼叫了 `create_goal`／`update_goal`，但回「目前不是 persistent thread」而失敗。推斷要拿掉 `--ephemeral` 才設得起來，但這和使用者規定的 `--ephemeral` 衝突，所以沒試。
- **stdin 寫法**：`Start-Process … -RedirectStandardInput <prompt 檔>` 搭配最後一個引數 `-`，可以正常讀完並退出（4 次 exit 0，沒有卡住）。
- **沙箱能否跑 verify：不能。** workspace-write 沙箱裡任何 shell 都起不來：`exec_command` 失敗，訊息是 `CreateProcessAsUserW failed: 5（存取被拒）`，pwsh 是 WindowsApps 版。檔案寫入走 `apply_patch`，可以用。`verify-exit.txt`＝`NOT_STARTED`。
- **能否看圖：可以。** prompt 沒透露圖的內容，`seen.txt` 卻正確寫出「白色背景上有一個紅色實心正方形，位於圖片中央」。
- **`--approve-for-me`**：沒試。shell 失敗是沙箱造成的，不是批准問題；stderr 提示 exec 會直接拒絕批准請求。
- **結論**：照現行限制（`--ephemeral`、不加 `--dangerously-*`），codex 工人設不了 goal、也跑不了 Godot。依 plan 風險表，L1、L2 改由 **sonnet 子 agent** 照原交接書做。L1／L2 交接書的 GOAL 區已改成純文字目標並加註。

## §4 `~/.codex` 變動檔名

前後清單分別是 `.local/tmp/codex-probe/home-before.csv`、`home-after.csv`，差異在 `home-diff.txt`，只列檔名與 mtime，沒讀內容。期間機器上另有其他 codex 行程（桌面 app、其他 session）在跑，所以差異裡混有它們的變動。本次 4 個 thread id 都沒出現在 `sessions/`，代表 `--ephemeral` 有效。

- 新增：`tmp/arg0-windows/codex-arg0*/`（`.lock`、`apply_patch.bat`、`applypatch.bat`）。
- 變動：`.sandbox/sandbox.<日期>.log`、`cache/codex_apps_server_info/*.json`、`cache/codex_apps_tools/*.json`、`cap_sid`、`goals_1.sqlite-wal`、`logs_2.sqlite`（含 `-wal`）、`models_cache.json`、`state_5.sqlite`（含 `-wal`）、`thread_history_1.sqlite`（含 `-wal`）、`thread-writer-locks/`、`node_repl/active_execs`、`tui-thread-reference-capabilities`。另有 `plugins/cache/…`、`packages/…`、`sessions/2026/12/08/` 下他人 session 的變動，應屬其他 codex 行程。
- 消失：`memories_1.sqlite-shm`／`-wal`、`thread-writer-locks/<他人 id>.lock`、舊的 `tmp/arg0-windows/codex-arg0*/`。

## §5 git

- 分支 `main`。repo-local `user.name=justty32`，email 取自 `wsl git config --global`。沒改任何 global 設定，沒有 remote。
- 首次 commit：`L0: 地基與環境驗證`（hash 用 `git log --grep '^L0:'` 查）。

## §6 對契約的偏離

1. 快照附錄 `--out=<絕對路徑>` 改成 `--out <絕對路徑>`（兩個引數），已同步改在快照附錄。
2. `dev/verify.ps1` 多一個 `-TimeoutSec`（預設 180）：逾時就判失敗，並只終止自己起的行程樹。原因是 §2 第 7 項：`_init` 出錯時 Godot 不會退出。
3. `verify.gd` 的 T1 除了檢查 `load()` 不為 null，還要求 `can_instantiate()`。原因是 parse error 時 `load()` 仍會回一個 Script。
4. `switches.gd` 的 `hotkey` 是字串 `"1"`–`"9"`；`""` 表示沒有熱鍵。
5. 給 L1／L2：案例在 `run()` 內出執行期錯誤時，typed `String` 會回 `""`，看起來像 PASS，只能靠 `verify.ps1` 比對 `SCRIPT ERROR` 抓出來。console 執行檔會再起一個 GUI 執行檔當子行程，數行程或終止行程時要看整棵行程樹。
