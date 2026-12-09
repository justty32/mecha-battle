> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型架構：給細化段——切線、待驗證清單、待使用者決定

[主檔](2026-12-08-prototype-architecture.md)｜相關：[files](2026-12-08-prototype-architecture-files.md)、[env](2026-12-08-prototype-architecture-env.md)、[verify](2026-12-08-prototype-architecture-verify.md)

## 切線（按檔案清單切，互不寫同一檔）

每個檔屬於哪條線，以[檔案清單](2026-12-08-prototype-architecture-files.md)的 `lane` 欄為準。

**L0 地基（先做、單線、最小）**：`.gitignore`、`dev/` 5 檔、`game/project.godot`、`game/data/` 3 檔、`game/tests/verify.gd`。同時完成 env 的重導向驗證與本檔的待驗證清單。建議由細化段自己或一個能力較強的 agent 做——它決定了其餘各線的共同契約（資料表的鍵名、測試執行器怎麼呼叫案例檔）。此時 `verify.gd` 的 T2–T8 先接到尚不存在的案例檔，可暫時回報「略過」；L3 收尾時不得再有略過。

**L1 模擬（L0 之後；與 L2 平行）**：`game/sim/` 9 檔、`game/app/sim_clock.gd`、`game/tests/cases_sim.gd`。這條線持有「跑 Godot」的權利（`dev/verify.ps1`）。量體最大；若單一 agent 吃不下，在線內**依序**分兩段：L1a＝`grid`、`pathfinder`、`unit`、`orders`、`movement`、`sim_world`、`sim_clock`＋T3–T6；L1b＝`combat`、`objectives`、`enemy_ai`＋T7–T8（L1b 會補 `sim_world.step()` 的呼叫，所以不能與 L1a 平行）。

**L2 呈現（L0 之後；與 L1 平行）**：`game/view/` 10 檔、`game/tests/cases_view.gd`。只依賴 sim 文件裡寫死的公開欄位與 `data/`，不必等 L1 完成。使用者限制「不平行跑多個 Godot」：L2 開發期間不跑 Godot，只在 L1 空檔或 L3 時統一驗證；因此 L2 適合較謹慎、會自己讀程式檢查的模型。

**L3 整合（L1、L2 都完成後、單線）**：`game/main.tscn`、`game/app/main.gd`；跑 `dev/verify.ps1` 到綠；修跨線介面不合處（此時才允許改別線的檔）；更新 `code-map`、`conventions`、`testing`、`dev-env`、`INDEX`、`WAIT_USER`（目視驗收 8 項）；`git init` 與首次 commit 需使用者授權來源，沒有就先問。

依賴：L0 → （L1 ∥ L2）→ L3。同時最多 2 個子 agent、1 個 Godot 行程，符合使用者本輪限制。

給細化段的提醒：

1. 交接書要附 sim 文件的「對外介面」原文，並寫明「可補欄位、不可改名」；L1 與 L2 若需要新欄位，寫進各自的回報，由 L3 統一對齊。
2. gpt 系模型的線：測試只寫檔案清單裡分配的案例，不自行加碼；驗收條數寫死。
3. 每條線的草稿與輸出放 `.local/tmp/<線名>/`；Godot 指令只准 `dev/verify.ps1`。
4. codex 的參數與 `~/.codex` 的處理見 env。

## 待驗證清單（細化段或 L0 在本機確認；每項都有退路）

**環境（最優先）**

1. 環境變數 `APPDATA`／`LOCALAPPDATA` 重導向對 Godot 4.7.2 有效。退路見 env。
2. `project.godot` 關檔案 log 的鍵名：`debug/file_logging/enable_file_logging` 與其 `.pc` 變體。
3. self-contained（`._sc_`）在 4.7 是否有效、涵蓋範圍；以及 mecha-srpg 編輯器所用執行檔的路徑。
4. headless `--script` 會不會在腳本旁產生 `.gd.uid` 檔、會不會建立 `game/.godot/`。
5. codex 加 `--ephemeral` 後 `~/.codex` 實際還會變動哪些檔；workspace-write 沙箱下能否跑 `dev/verify.ps1`。

**引擎行為**

6. fresh clone（無 `.godot/`）下 `--headless --script` 能用 `preload` 載入其他腳本並正常執行；`class_name` 在此情況是否可用（設計上不依賴它）。
7. `--script` 模式下執行期錯誤與 `preload` 失敗時的 exit code 與輸出字樣（`verify.ps1` 靠比對 `SCRIPT ERROR`）。
8. AStarGrid2D `diagonal_mode = ONLY_IF_NO_OBSTACLES` 是否真的不切角。退路：`NEVER` 或自寫 A*。
9. `--quit-after N` 的行為、headless 下主場景能否跑完 `_ready`／`_process`（可選冒煙用）。
10. 類別與方法存在：CanvasLayer、Label、`Node2D.queue_redraw`、`CanvasItem.draw_arc`／`draw_polyline`、`OS.get_cmdline_user_args`（調查提過但未實跑）。退路：橢圓與弧線用 `draw_colored_polygon`／`draw_line` 自己取點。
11. 手寫的最小 `main.tscn` 文字格式能被 4.7.2 載入。退路：不用場景檔，`project.godot` 改以 `--script` 風格的主迴圈或由使用者在編輯器存一次場景。

**只有使用者看得到**

12. `_draw` 實際畫面、排序觀感、輸入手感、縮放清晰度——見 verify 的目視 8 項。

驗證方式一律是 `.local/tmp/` 下的最小專案＋經 `dev/godot.ps1` 的 headless 腳本，結果補進調查文件；不得用 `--doctool`。

## 仍需使用者決定（都不擋進度，先照預設做）

1. **投影預設值**。預設：傾斜模式 θ=45°；原型內 F2 可切四種，試玩後定。
2. **單位粒度**：一台機甲一個單位，還是多機小隊。預設：一台一個單位；小隊留擴充點。
3. **暫停中可否下令**。預設：可以；開關 1 可關，試玩後定。
4. **使用者自己開 Godot 的方式**：是否願意改用 `dev/editor.cmd`／`dev/play.cmd`（才能不寫 repo 外），以及是否允許在 repo 根放 `._sc_`。預設：用 `dev/` 啟動檔；`._sc_` 只在驗證有效且不影響 mecha-srpg 時才放。
5. **codex 對 `~/.codex` 的殘餘寫入**可否接受。預設：接受（加 `--ephemeral`、量測後回報變動檔名）；不接受的話實作改全由 Claude 系子 agent 做。

需求書第 6 節原有、本段未動的：工作假設正式定案（GDScript、分支、commit 身分、codex 模型代別）、codex goal 的設定方式——仍照需求書的預設。

## 順手發現（未處理，供調度者決定）

本機的 `python3` 是 Windows 商店的空殼別名（執行即報「Python was not found」），可用的是 `python`。`wf-lint.sh` 以 `command -v python3` 判斷有無 Python，在這台機器上會誤判為有，使 BIGLIST、資料檔、錨點等需要 Python 的檢查可能實際沒跑卻顯示 0——屬於 testing 說的「綠燈不等於有檢查」。本段另以 `python` 直接跑過相同工具確認產出檔無超標與壞連結。
