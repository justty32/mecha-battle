# 原型 L0 結果（2026-12-08）

[契約](2026-12-08-prototype-plan-contracts.md)｜[快照附錄](2026-12-08-prototype-plan-snapshot.md)

L0 地基線的實測結果。證據檔都在 `.local/tmp/L0/`、`.local/tmp/codex-probe/`、`.local/codex/probe*`（不進 git）。

## §1 環境重導向

**通過（做法 1：行程內 `APPDATA`／`LOCALAPPDATA` 重導向）**，退路未啟用、未放 `._sc_`。

- 快照：`.local/tmp/L0/audit-A.csv`、`audit-B.csv`（空等 15 秒）、`audit-C.csv`（經 `dev/godot.ps1` headless 跑 `.local/tmp/envcheck/` 一次後），各 936 列。
- A→B：`NO DIFF`；**B→C：`NO DIFF`**。L0 全部 Godot 執行結束後再取 `audit-D.csv`，A→D 仍 `NO DIFF`：`%APPDATA%\Godot`、`%LOCALAPPDATA%\Godot` 都沒被動到。
- `.local/godot/` 新檔一例：`.local/godot/appdata/Godot/app_userdata/envcheck/logs/godot.log`。
- `dev/godot.ps1` 另把 `TEMP`／`TMP` 指到 `.local/godot/temp/`（多一層保險）。
- 第 1 步：L0 開始時沒有任何 Godot 行程；後來出現的 mecha-srpg 行程用的是它自己 repo 的執行檔（`…\mecha-srpg\Godot_v4.7.2-stable_win64_console.exe`），不是本 repo 的。L0 沒碰它。

## §2 待驗證第 2–11 項＋A、B

已抽到 [2026-12-08-prototype-L0-results-items.json](2026-12-08-prototype-L0-results-items.json)（12 列：第 2–11 項＋A、B）。

欄位說明：

- `no`：項次（2–11、A、B）。
- `result`：結果。
- `evidence`：證據。
- `fallback`：退路。

**第 7 項**：
- `_init` 本身出現執行期錯誤時，會印 `SCRIPT ERROR`，但 **Godot 不會退出**：`quit()` 沒被呼叫，行程一直掛著。L0 跑到逾時後，只終止自己起的那個行程。
- 在被呼叫的函式裡出錯時，該函式中止並回傳預設值：回傳型別是 `String` 的函式會回 `""`，等於回報 PASS。呼叫端會繼續跑，exit code 不受影響。
- `preload` 一個不存在的檔：印 `SCRIPT ERROR: Parse Error: Preload file … does not exist`，exit 1。

**引數**：使用者參數寫成 `--x=C:\…` 時，Godot 會在冒號處把它切成兩段（`["--out=C", "\\code\\…"]`）。把絕對路徑當成獨立的一個引數傳就不會被切。

## §3 codex

已抽到 [2026-12-08-prototype-L0-results-codex.json](2026-12-08-prototype-L0-results-codex.json)（7 列：可用模型、goal 寫法、stdin 寫法、沙箱、看圖、`--approve-for-me`、結論）。欄位：`text`＝條目原文（巢狀子項與續行原樣併在同一列），依原順序。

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
