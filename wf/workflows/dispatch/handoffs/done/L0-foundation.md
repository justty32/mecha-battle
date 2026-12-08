# 任務：打好原型地基並驗證環境不汙染 repo 外

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。**由實作領導親自做**，不交給 codex：要判斷、要量測 repo 外、要試 codex 本身、要 git init。

## 背景與唯一目標

建立 L1／L2 共用的契約檔（data、測試執行器、包裝腳本），並在任何其他 Godot 執行之前證明「Godot 寫入被導回 repo 內」。唯一目標：**L0 結果檔寫齊、地基檔 commit 進 main**。

必讀：[快照附錄](../../planning/plans/2026-12-08-prototype-plan-snapshot.md) 第 3 節、[env](../../planning/specs/2026-12-08-prototype-architecture-env.md)、[files](../../planning/specs/2026-12-08-prototype-architecture-files.md)、[verify](../../planning/specs/2026-12-08-prototype-architecture-verify.md)、[lanes 待驗證清單](../../planning/specs/2026-12-08-prototype-architecture-lanes.md)、[契約](../../planning/plans/2026-12-08-prototype-plan-contracts.md)、[defs 附錄](../../planning/plans/2026-12-08-prototype-plan-defs.md)。

## 工作（照順序；第 4 步通過前不跑任何其他 Godot 指令）

1. 唯讀記下正在跑的 Godot 行程的執行檔路徑（`Get-Process Godot* | Select-Object Id, Path`），不碰它。
2. 寫 `.gitignore`（files spec 的 5 行）。`git init -b main`；repo-local 身分：值取自 `wsl git config --global --get user.name`／`user.email`，以 `git config --local` 設定（只讀 WSL、不改任何 global）。
3. 寫 `dev/godot.ps1`（行程內設 `$env:APPDATA`、`$env:LOCALAPPDATA` 指 `.local/godot/appdata`、`.local/godot/localappdata` 的絕對路徑，必要時建目錄；取 `.local/locks/godot.lock` 行程鎖（快照附錄第 3 節，BUSY 回 75）；再 `&` 專案根 console exe、引數原樣轉交、回傳其 exit code、finally 放鎖）與 `dev/audit-outside.ps1`（對 `%APPDATA%\Godot`、`%LOCALAPPDATA%\Godot` 遞迴列「路徑、大小、mtime」存 `.local/tmp/L0/audit-*.csv`，並能比對兩份快照；對 repo 外**只讀**）。
4. **環境重導向驗證**：照 env spec「驗證方法」1–6 步，用 `.local/tmp/envcheck/` 最小專案。快照 A → 空等 → B → 經 `dev/godot.ps1` headless 跑一次 → C；通過＝B→C 無新增／刪除／mtime 變動（扣掉 A→B 背景雜訊，含 `mecha-battle`／`envcheck` 的路徑算自己的）**且** `.local/godot/` 出現新檔。再開／關檔案 log 鍵各跑一次。失敗才做第 7 步（`._sc_`；放之前先用第 1 步結果確認那個編輯器不是用本 repo 根的 exe 啟動）。仍失敗 → 照 env 的退路 2，把實際被寫路徑列進結果檔第 1 節，**停下**向調度者報 NEEDS-USER，等回覆再繼續（L1 動工也等）。不刪 repo 外任何檔。
5. 寫 `game/project.godot`（files spec 要點＋第 4 步驗出的 log 鍵）、`game/data/defs.gd`、`switches.gd`、`scenario.gd`（照 defs 附錄，介面照契約第 1 節）、`game/tests/verify.gd`、`dev/verify.ps1`（照契約第 5、6 節）、`dev/editor.cmd`、`dev/play.cmd`（呼叫 `dev/godot.ps1`；只寫不執行）。scenario 的出生點與建築做一次性自查（不新增測試）。
6. 逐項驗證 lanes 待驗證清單第 2–11 項（第 1 項＝第 4 步），一律在 `.local/tmp/envcheck/` 經 `dev/godot.ps1`；第 9、11 項在 envcheck 裡放一個手寫最小場景試。另加兩項：**A** headless 下 `Image.load_svg_from_string` 後 `save_png(<.local 下絕對路徑>)` 能否寫出 PNG；**B** SVG 的 `<text>` 是否被畫進 PNG。每項記「結果／證據／退路是否啟用」。
7. 跑 `pwsh -NoProfile -File dev/verify.ps1 -Scope sim`：此時沒有案例檔，**預期 exit 1、最後一行 `VERIFY FAIL`、原因是破壞跑沒變紅**——這就是「檢查能變紅」的證明；同時 `.local/tmp/verify-normal.log` 顯示 T1 PASS、T2–T8 SKIP。
8. **codex 極小實測**（最多 4 次 codex 執行，用 L1／L2 實際要用的 `gpt-6-astra`，順便確認它可用；Godot 不同時跑）：先把 `~/.codex` 遞迴列「檔名、mtime」存 `.local/tmp/codex-probe/home-before.csv`（不讀內容）。
   - 跑 1：goal 候選 a（prompt 首行 `/goal <目標>`），任務＝只在 `.local/tmp/codex-probe/hello.txt` 寫一行 `ok`。用 L1 交接書的範本（Start-Process＋stdin 餵 prompt 檔）。看 `--json` log 有無 goal 相關事件（只搜自己這次的 log）。
   - 跑 2（跑 1 沒有 goal 事件才跑）：候選 b（prompt 要求先呼叫 `create_goal`）。
   - 跑 3：要它執行一次 `pwsh -NoProfile -File dev/verify.ps1 -Scope sim` 並把 exit code 寫到 `.local/tmp/codex-probe/verify-exit.txt`——驗證 workspace-write 沙箱能否跑 Godot。
   - 跑 4：要它用看圖能力打開一張 L0 用第 6 步 A 項產的 PNG（`.local/tmp/codex-probe/probe.png`，畫一個紅色方塊），把看到的顏色與形狀寫進 `.local/tmp/codex-probe/seen.txt`——驗證工人能否看快照。
   - 最後存 `home-after.csv`，比對出「新增／變動的檔名」。
9. 寫結果檔（路徑見交付），**節次固定**：§1 環境重導向；§2 待驗證第 2–11 項＋A、B；§3 codex（goal 寫法定案、stdin 寫法、模型可用性、沙箱能否跑 verify、能否看圖、是否需要 `--approve-for-me`）；§4 `~/.codex` 變動檔名；§5 git（分支、身分、首次 commit hash）；§6 對契約的偏離（無則「無」）。
10. commit 前：`git add -A` 後 `git ls-files | ForEach-Object { Get-Item -LiteralPath $_ } | Where-Object Length -gt 1MB` 必須無輸出；`git ls-files | Select-String 'Godot_v'` 無輸出。commit 訊息 `L0: 地基與環境驗證`，結尾照調度者給的 attribution 行；`git log -1 --format='%an <%ae>'` 必須是 justty32 那組。

## 硬性限制

- **可寫檔案（列舉，共 12＋scratch）**：`/.gitignore`、`/dev/godot.ps1`、`/dev/verify.ps1`、`/dev/audit-outside.ps1`、`/dev/editor.cmd`、`/dev/play.cmd`、`/game/project.godot`、`/game/data/defs.gd`、`/game/data/switches.gd`、`/game/data/scenario.gd`、`/game/tests/verify.gd`、`/wf/workflows/planning/plans/2026-12-08-prototype-L0-results.md`；另可寫 `.local/` 底下任何東西、`.git/`（只經 git 指令）；第 4 步退路啟用時才可建 `/._sc_`。
- **禁區**：`game/sim/`、`game/app/`、`game/view/`、`game/tests/cases_*.gd`、`game/main.tscn`、`AGENTS.md`、`wf/` 其餘全部（WAIT_USER 也不寫，需使用者決定的寫進結果檔並向調度者回報）。
- 不取 resources 的桌面／編輯器鎖（全程 headless）；只用自己建的 repo 內 Godot 行程鎖。不 push、不改 global git／codex 設定。codex 不加 `--trust`、`--dangerously-*`。

## 交付

| 產物 | 路徑 |
|------|------|
| 地基檔 11 個 | `C:\code\mine\mecha-battle\` 下上列路徑 |
| L0 結果檔 | `C:\code\mine\mecha-battle\wf\workflows\planning\plans\2026-12-08-prototype-L0-results.md` |
| 稽核快照、codex 實測 | `C:\code\mine\mecha-battle\.local\tmp\L0\`、`…\.local\tmp\codex-probe\` |

## 驗收（就這 8 條）

1. `git check-ignore Godot_v4.7.2-stable_win64.exe Godot_v4.7.2-stable_win64_console.exe .local/x game/.godot/x` 四個都印出。
2. 結果檔 §1 寫明通過或失敗，附 A／B／C 三份快照路徑與 B→C 差異（應為空）及 `.local/godot/` 新檔一例。
3. 結果檔 §2 有第 2–11 項與 A、B 共 12 項，每項都有結果與證據。
4. `.local/tmp/codex-probe/hello.txt` 存在；§3 寫明 goal 寫法（a／b／都不行）、沙箱能否跑 verify、能否看圖；§4 列出變動檔名（可為空）。
5. `pwsh -NoProfile -File dev/verify.ps1 -Scope sim` exit 1 且末行為 `VERIFY FAIL`（破壞跑未變紅）；`verify-normal.log` 有 `PASS T1` 與 7 行 `SKIP`。
6. 11 個地基檔都存在；`game/` 下每檔 ≤ 300 行。
7. `git rev-parse --abbrev-ref HEAD` 為 `main`；`git log -1 --format='%an <%ae>'` 為 WSL 那組身分；`git status --short` 無輸出。
8. 第 10 步的兩道 1MB／執行檔檢查無輸出。

**就這 8 條。** 終局報告交調度者，並列出 `NEEDS-USER` 事項（重導向失敗、`~/.codex` 變動）。

## 完成證據（2026-12-08 收線，實作領導）

1. PASS：`git check-ignore Godot_v4.7.2-stable_win64.exe Godot_v4.7.2-stable_win64_console.exe .local/x game/.godot/x` 印出四行。另外加了 `/.claude/settings.local.json`，是調度者追加的要求。
2. PASS：結果檔 §1「通過」。A→B、B→C、A→D 都是 `NO DIFF`；新檔例：`.local/godot/appdata/Godot/app_userdata/envcheck/logs/godot.log`。
3. PASS：結果檔 §2 有 2–11 項與 A、B，共 12 列。B 不行，已啟用退路。
4. PASS：`hello.txt`＝`ok`。§3：goal 寫法 a、b 在 `--ephemeral` 下都不行；沙箱跑不了 verify；能看圖。§4 已列出變動的檔名。
5. PASS：`dev/verify.ps1 -Scope sim` exit 1，末行 `VERIFY FAIL: 破壞跑沒有變紅（exit=0、FAIL 行 0 條…）`；`verify-normal.log` 有 `PASS T1 腳本可載入 (載入 4／缺 11)` 與 7 行 `SKIP`。
6. PASS：11 個地基檔都在；`game/` 最長的是 `tests/verify.gd`，160 行。
7. PASS：branch `main`；author 是 justty32（email 取自 WSL）；commit 後 `git status --short` 為空。commit 是 `L0: 地基與環境驗證`。
8. PASS：tracked 檔裡沒有超過 1MB 的；`git ls-files | Select-String 'Godot_v'` 無輸出。

另外依調度者的追加要求，commit 前清了個資：tracked 檔中 email 樣式命中 0、Windows 使用者名稱命中 0。
