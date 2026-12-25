# dev-env — 開發環境、指令、外部工具

[WORKFLOWS](../WORKFLOWS.md)｜[INDEX](../INDEX.md)

這台機器上要能開發需要什麼、怎麼裝、跑什麼指令；外部工具設定與 env var 也收在這裡。

**何時用**：fresh clone、換機器、裝不起來、忘了指令、要加一個外部工具或環境變數。
**何時不用**：驗證 / 測試怎麼跑 → [testing](testing.md)；程式碼慣例 → [common/conventions](common/conventions.md)。

## Done when

- 照「流程（fresh clone 後）」走完，`pwsh -NoProfile -File dev/verify.ps1` 末行 `VERIFY OK`、exit 0。
- Linux 改跑 `bash dev/verify.sh`，同樣末行 `VERIFY OK`。
- 下面三張表沒有空欄；要使用者親自做的（帳號、授權、金鑰）在 [WAIT_USER](../WAIT_USER.md) 各佔一行。

## Linux（Manjaro）這台

使用者 2026-12-25：可能在 Windows 與 Manjaro 兩台開發。Linux 不需要 `pwsh`，用系統的 `godot-mono`（4.8）；下面 Windows 指令的對應：

| 做什麼 | 指令 |
|--------|------|
| 驗證 | `bash dev/verify.sh`（或加 `sim`／`view`／`view3d`），末行 `VERIFY OK` |
| agent 跑 Godot | `bash dev/godot.sh --headless --path game …`（引數與 `godot.ps1` 相同）|
| 快照 | `bash dev/snapshot.sh sim` |
| 3D 出圖（不開視窗）| `bash dev/snapshot3d.sh game [--scenario=…]`；看外部模型 `… style <夾>` |
| 開遊戲（使用者）| `bash dev/play.sh [2d] [space\|sea\|squads\|village]`；agent 不得執行 |

- 換執行檔：設 `GODOT_BIN`，或把 4.7.2 的 Linux 版 `Godot_v4.7.2-stable_linux.x86_64` 放專案根（優先於系統的）。
- **不要用 4.8 的編輯器開專案存檔**：可能改寫 `project.godot` 與場景格式，Windows 那台是 4.7.2。
- `.local/` 不進 git，兩台各自一份；快照、`.local/tmp/SQ/` 不會跟著 clone 過來；基準軌跡改比雜湊（見 [testing](testing.md)）。

## 流程（fresh clone 後，Windows）

1. 把 `Godot_v4.7.2-stable_win64.exe` 與 `_console.exe` 放到專案根（`.gitignore` 排除，不進版控）。
2. 不需安裝其他依賴；需要 PowerShell 7（`pwsh`）。
3. 跑 `pwsh -NoProfile -File dev/verify.ps1`，末行 `VERIFY OK` 即就緒。
4. 使用者要開遊戲或編輯器：一律雙擊 `dev\play.cmd`、`dev\editor.cmd`（經 `dev/godot.ps1`，Godot 使用者資料才不會寫到 repo 外）。

## 指令表

<!-- wf-nav -->
| 做什麼 | 指令 | 備註 |
|--------|------|------|
| 安裝依賴 | 無 | 只需專案根的 Godot 4.7.2 執行檔與 `pwsh` |
| build / 匯出 | 未設（原型不匯出）| |
| 跑起來（使用者）| 雙擊 `dev\play.cmd` | 開遊戲視窗；agent 不得執行 |
| 分層／小隊場景（使用者）| 雙擊 `dev\play-space.cmd`（宇宙）／`play-sea.cmd`（海底）／`play-squads.cmd`（小隊）／`play-village.cmd`（村莊、技能）| 即 `play.cmd` 加 `-- --scenario=space\|sea\|squads\|village`（R 重開沿用；不帶＝預設場景）；agent 不得執行 |
| 編輯器（使用者）| 雙擊 `dev\editor.cmd` | agent 不得執行 |
| agent 跑 Godot | `pwsh -NoProfile -File dev/godot.ps1 <Godot 引數>` | 一律經此包裝（行程鎖＋環境重導向），只准 headless；PowerShell 內用 `pwsh -File` 呼叫，勿用 `&`（會吃掉 `--`）|
| 快照 | `pwsh -NoProfile -File dev/snapshot.ps1 -Source sim` | 輸出 `.local/snapshots/` |
| lint / format | 硬規則檢查見 [testing](testing.md) | 無 formatter |

另有：`dev\play2d.cmd`（使用者）＝ `play.cmd` 加 `-- --view=2d` 開 2D 除錯視圖（`play.cmd` 預設 3D，遊戲中 F4 切換）；`pwsh -NoProfile -File dev/audit-outside.ps1 -Snapshot A`／`-Compare A,B` ＝ repo 外寫入稽核（只讀列 `%APPDATA%\Godot`、`%LOCALAPPDATA%\Godot`，快照存 `.local/tmp/L0/`，無差異印 `NO DIFF`）。

wf 文件檢查：`bash dev/wf-lint.sh --strict`（包 `wf/tools/wf-lint.sh`、先找真的 Python；本機 `python3` 是空殼，見 [gotchas](common/gotchas.md)），`TOTAL` 行六項全 0 才算乾淨。

驗證與測試指令不列這裡——連同「誰跑」一起在 [testing](testing.md)。

## 跨機 / 離線差異

| 環境 | 能跑 | 跑不了的 → 怎麼辦 |
|------|------|------------------|
| Windows 11 | 全部 | — |
| Linux（Manjaro）| 驗證、冒煙、2D 快照、基準軌跡、wf 文件檢查 | 3D 截圖與 repo 外寫入稽核沒有 bash 版，在 Windows 跑 |
| CI | 無 | — |

## 外部工具與 env var

| 名稱 | 用途 | 怎麼取得 / 設定 |
|------|------|----------------|
| Godot | 遊戲引擎 | 正式採用 4.7.2：專案根 `Godot_v4.7.2-stable_win64.exe`（編輯器）與 `_console.exe`（命令列）|
| env var | `APPDATA`、`LOCALAPPDATA`（與 `TEMP`／`TMP`）| 只在 `dev/godot.ps1` 行程內導到 `.local/godot/`，不改全域設定；使用者不需自行設定 |

需要帳號、付費、授權才能取得的：守鐵律 2（授權來源），並在 [WAIT_USER](../WAIT_USER.md) 記一行。

## 交接

- 環境就緒要開工 → [feature-dev](feature-dev/README.md)；先確認驗證跑得動 → [testing](testing.md)。
- 同一個裝機坑第二次撞到 → [common/gotchas](common/gotchas.md)。
