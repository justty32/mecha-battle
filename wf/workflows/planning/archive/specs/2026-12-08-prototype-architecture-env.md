> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型架構：環境約束——不汙染 repo 外

[主檔](2026-12-08-prototype-architecture.md)｜相關：[verify](2026-12-08-prototype-architecture-verify.md)、[調查：Godot CLI](../research/01-godot-cli.md)、[調查：codex](../research/02-codex-cli.md)

使用者原話：「盡量不要汙染到repo外的東西」。這是**高優先設計目標**：Godot 的每一次執行（agent 的 headless 驗證、使用者開編輯器／遊戲）都盡可能不寫 `%APPDATA%\Godot`、`%LOCALAPPDATA%\Godot`；寫入導向 repo 內被 `.gitignore` 排除的資料夾。另一限制：機器上 mecha-srpg 專案的 Godot 編輯器正在跑、共用全域 `editor_settings-4.7.tres`，本設計**不得影響它**。

已知事實（調查段實測）：headless 執行會新增 `%APPDATA%\Godot\app_userdata\<專案名>\logs\`、更新 `editor_settings-4.7.tres` 的 mtime；`--doctool` 會刪 `%LOCALAPPDATA%` 的 doc cache。下列做法**本機皆未驗證，全部標「待細化段驗證」**。

## repo 內的落點（定案）

- `.local/tmp/`：所有暫存與丟棄物（驗證 log、稽核快照、試驗用小專案、各線草稿）。**不再使用系統暫存目錄**；各線用 `.local/tmp/<線名>/`。
- `.local/godot/appdata/`、`.local/godot/localappdata/`：Godot 被重導向後的使用者層資料。
- `.local/codex/`：codex 的輸出檔（`-o`、`--json`）。
- 整個 `.local/` 不進 git，可隨時整個刪掉重來。

## 候選做法與排序

**1（主）行程層級環境變數重導向**：`dev/godot.ps1` 在自己的行程內設 `$env:APPDATA`、`$env:LOCALAPPDATA` 指到 `.local/godot/` 下的絕對路徑，再啟動 Godot。依據（既有知識，待驗證）：Godot 在 Windows 以這兩個環境變數決定設定、資料、快取目錄。優點：不必在 repo 放特殊檔；只影響這個行程樹，**不可能動到別的 Godot 實例或全域設定**；`user://`、編輯器設定、快取一次導走。規定：agent 與交接書裡出現的 Godot 指令**一律經 `dev/godot.ps1`**，不得直接呼叫執行檔。

**2（輔）專案設定關閉檔案 log**：`project.godot` 設 `debug/file_logging/enable_file_logging=false` 與 `debug/file_logging/enable_file_logging.pc=false`（鍵名待驗證）。即使重導向失效，也少寫一類檔。

**3（輔）程式不用 `user://`**：原型沒有存檔、設定檔、截圖；測試腳本不寫任何檔（log 由 `verify.ps1` 從標準輸出接到 `.local/tmp/`）。

**4（備）self-contained 模式**：在執行檔旁（repo 根）放空檔 `._sc_`，讓編輯器資料落在執行檔旁的 `editor_data/`。用途：補「使用者直接雙擊執行檔」這個繞過包裝腳本的情況。風險：是否仍支援、是否涵蓋 `user://` 與快取皆未驗證；**放之前必須確認正在跑的 mecha-srpg 編輯器不是用本 repo 根的執行檔啟動的**（查該行程的執行檔路徑）——若是，放了會改變它下次啟動讀設定的位置，此時不放。

**5（補）`--log-file`**：只在做法 2 無效時，把 log 指到 `.local/tmp/`。

**不採用**：自訂 user dir（`use_custom_user_dir`）——據既有知識它只改 `%APPDATA%` 底下的資料夾名，仍在 repo 外。

**一律禁止**：`--doctool`；agent 執行 `-e`（編輯器）、`-p`（專案管理員）、`--import`；改任何全域設定或環境變數（只准改包裝腳本自身行程內的）。

## 驗證方法（細化段第一件事；通過前不跑其他 Godot 指令）

用 `.local/tmp/envcheck/` 下的最小專案（只有 `project.godot` 與一支印字後 `quit(0)` 的腳本）：

1. `dev/audit-outside.ps1` 對 `%APPDATA%\Godot` 與 `%LOCALAPPDATA%\Godot` 遞迴列出「路徑、大小、mtime」存成快照 A（稽核腳本對 repo 外**只讀**）。
2. 什麼都不跑，等與步驟 4 相近的時間，存快照 B。A→B 的差異＝別的 Godot（mecha-srpg）自己造成的背景雜訊。
3. 經 `dev/godot.ps1` 跑最小專案一次（headless）。
4. 存快照 C，比對 B→C。
5. **通過條件**：B→C 沒有新增、刪除、mtime 改變的項目（扣掉步驟 2 已出現的同類雜訊，且任何路徑含本專案名的項目一律算自己的）；**並且** `.local/godot/` 底下確實出現了新檔（證明重導向真的生效，而不是剛好沒寫）。
6. 再把 `project.godot` 的檔案 log 設定打開／關閉各跑一次，確認鍵名有效（看 `.local/godot/` 下有無 `logs/`）。
7. 若要採用做法 4，另做一輪：不經包裝、直接執行檔 `--headless`，同樣比對。

## 驗證失敗時的退路（依序）

1. 做法 1 無效 → 改試做法 4（先過 mecha-srpg 檢查）。
2. 都無效 → 保留做法 2、3、5，把殘餘寫入縮到最小，並把**實際會被寫的路徑清單**記到 WAIT_USER 請使用者決定可否接受；在他回覆前，Godot 只跑 `dev/verify.ps1`，不做其他執行。
3. 任何情況都不為了「清乾淨」去刪 repo 外的檔（包含調查段先前留下的 `app_userdata` 目錄）——列給使用者，由他處理。

## 使用者自己開編輯器／遊戲

雙擊 `dev/editor.cmd`、`dev/play.cmd`（內部呼叫 `dev/godot.ps1`）。副作用：這個編輯器用的是 `.local/godot/` 裡的全新編輯器設定（版面、最近專案為預設值），與他其他專案的編輯器設定互不相干。直接雙擊執行檔則會寫回 `%APPDATA%`（除非做法 4 生效）。

## codex 與其他 agent 工具

- codex 一律加 `--ephemeral`（不存 session）；不加 `--trust`、不加 `--dangerously-*`；`-C` 指 repo 根、`-s workspace-write`、不用 `--add-dir` 指向 repo 外；`-o` 與 `--json` 的輸出寫到 `.local/codex/<線名>/`。
- `~/.codex` 的殘餘寫入（歷史、log、模型快取等）無法在不搬動登入憑證的前提下導走：把 codex 家目錄整個改位置會連登入狀態一起失效，而複製憑證不可做。處理方式＝**接受並量測**：第一個極小 codex 任務前後各列一次 `~/.codex` 的檔名與 mtime（不讀內容），把有變動的檔名回報使用者。
- 交接書對每條線寫明：草稿只放 `.local/tmp/<線名>/`；Godot 只准跑 `dev/verify.ps1`；不寫 repo 外。workspace-write 沙箱下 Godot 若想寫 `%APPDATA%` 可能被擋而報錯，做法 1 同時避免了這個問題（待驗證）。
- git：`git init` 與身分設定都用 repo-local，不改全域 git 設定。
