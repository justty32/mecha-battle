> 封存 2026-12-09，原因：原型動工前的事實調查，2D 原型已完工；環境與指令的現行做法見 `wf/workflows/dev-env.md`、`wf/workflows/testing.md`

# 原型前置蒐集報告（2026-12-08）

[research/README](README.md)

蒐集段產出（opus 領導＋2 個 sonnet 工人），供彙總段與架構設計使用。**只列事實與選項，不含設計決策。** 全文超過 8 KB，依 [STRUCTURE](../../../STRUCTURE.md) 按題拆檔；本檔是索引，每題附摘要。各題細檔都分「已驗證事實」「未驗證／查不到」「給架構設計者的選項」三段。

## 題 1：本機 Godot → [01-godot-cli.md](01-godot-cli.md)

- 4.7.2 stable official，**非 mono 版**（無 CSharpScript）。help 有 `--headless`、`--script`、`--check-only`、`--path`、`--quit`、`--quit-after`、`--import`、`--main-loop`；**沒有 `--test`**。
- 實跑 exit 0 的最小 headless 指令：

  ```powershell
  & "C:\code\mine\mecha-battle\Godot_v4.7.2-stable_win64_console.exe" --headless --path "<暫存專案目錄>" --script res://min0.gd
  ```

  腳本 `extends SceneTree`、`_init()` 裡 `quit(0)`；改 `quit(3)` 則 exit 3，exit code 可當測試結果。`--check-only` 遇語法錯 exit 1。
- headless 會寫 `%APPDATA%\Godot\app_userdata\<專案名>\logs\`、更新 `editor_settings-4.7.tres`；`--doctool` 會刪 `%LOCALAPPDATA%\Godot\editor_doc_cache-4.7.res`。
- 查不到：4.7 相對 4.3／4.4 的差異。

## 題 2：codex cli → [02-codex-cli.md](02-codex-cli.md)

- 已安裝 `codex-cli 0.174.0`。exec 旗標：`-C`、`--add-dir`、`-s read-only|workspace-write|danger-full-access`、`-m`、`-c key=value`、`--approve-for-me`、`--skip-git-repo-check`、`--json`、`-o`；**exec 沒有 `-a`、沒有 `--full-auto`**。
- 模型 id：`gpt-6-astra`、`gpt-6-sol`（另有 `gpt-6.1-*`、`gpt-6.2-astra/sol`）；現行預設 `gpt-6-astra`。
- goal：`goals` feature 預設啟用，TUI 有 `/goal [<objective>|clear|edit|pause|resume]`，模型端有 `create_goal` 等工具。**非互動 exec 設 goal 的寫法查不到**（無旗標、無設定鍵），候選寫法未驗證。範本見細檔。

## 題 3：git 身分 → [03-04-git-and-machine.md](03-04-git-and-machine.md#題-3git-身分只讀)

- Windows 全域 git 是另一組身分（非 justty32，不使用）。**commit 用 `justty32` 與其信箱，來源＝WSL 的 `git config --global`。**

## 題 4：機器資源 → [03-04-git-and-machine.md](03-04-git-and-machine.md#題-4機器資源唯讀)

- 8 邏輯核（8 實體）、31.5 GB，查詢當下可用 9.5 GB。保守建議：同時 agent ≤ 4、Godot headless ≤ 2，可用 < 4 GB 就不加開（記憶體佔用是估計值）。

## 題 5：Godot 4 技術事實 → [05-godot-tech.md](05-godot-tech.md)

- 4.7 本機已驗證：TileMapLayer、TileSet（ISOMETRIC＋DIAMOND_DOWN 等列舉）、AStarGrid2D（cell_shape 含 ISOMETRIC_RIGHT／DOWN、diagonal_mode 四種）、SceneTree.paused＋process_mode、Image／ImageTexture、`load_svg_from_string` 都在。
- headless 實跑可用：程式產圖、SVG 轉貼圖、等角座標換算（64x32：(1,0)→(64,32)）、isometric AStarGrid2D 尋路。繪圖結果與輸入無法在 headless 驗。
- 查不到：TileMap 是否 deprecated（doctool 無說明文字）。

## 題 6：類型參考 → [06-genre-reference.md](06-genre-reference.md)

- SRW 的機體／駕駛／武器／氣力／精神結構，CoH／DoW 的小隊、掩體、壓制、據點資源、士氣、撤退；SRW 類 9 條、CoH／DoW 類 10 條取捨選項。全憑既有知識；CoH／DoW 能否在暫停中下令**不確定**。

## 待使用者決定（彙整自各題）

1. 非互動 codex 的 goal 設法要不要先用極小任務實測，或改用互動 TUI＋`/goal`。
2. 是否接受 Godot headless 寫入 `%APPDATA%\Godot`（log 會累積）；`--doctool` 會刪共用 doc cache，是否禁用。
3. git init 後身分要用 repo-local 設定還是每次 `git -c` 指定。
4. 只用 GDScript（本機 exe 非 mono），或另取 mono 版 exe 用 C#（需下載）。
