> 封存 2026-12-09，原因：原型動工前的事實調查，2D 原型已完工；環境與指令的現行做法見 `wf/workflows/dev-env.md`、`wf/workflows/testing.md`

# 題 1：本機 Godot（命令列／headless）

[索引](2026-12-08-prototype-research.md)

exe：專案根 `Godot_v4.7.2-stable_win64_console.exe`（下稱 `$G`）。原始輸出（help.txt、api-out.txt 等）在蒐集段 scratch，未進 repo。

## 已驗證事實

- `$G --version` → `4.7.2.stable.official.ed1daf0bf`，exit 0。`--help` 圖例標明本 build＝editor 版（旗標分 R＝都有、X＝編輯器或 export 模板、E＝僅編輯器）。
- **不是 mono／.NET 版**：檔名無 mono；headless 腳本裡 `ClassDB.class_exists("CSharpScript")`=false、`OS.has_feature("mono")`／`("dotnet")`=false、`Engine.has_singleton("GodotSharp")`=false。help 雖列 `--build-solutions`，實際無 C# 支援。
- help 實際列出的命令列旗標（摘要）：
  - `--headless`（R）：等於 `--display-driver headless --audio-driver Dummy`，help 註明 "Useful for servers and with --script"。
  - `-s, --script <script>`（X）；`--check-only`（X，只解析就退出，配 `--script`）；`--main-loop <class 名>`（X）。
  - `--path <dir>`、`--scene <path|uid>`（X）；`--main-pack`。
  - `--quit`（跑一個 iteration 後退出）、`--quit-after <int>`（R，N 個 iteration 後退出，0＝停用）。
  - `--import`（E，開編輯器、匯入完退出）、`-e/--editor`、`-p/--project-manager`。
  - `--doctool [path]`、`--no-docbase`、`--gdextension-docs`、`--gdscript-docs <path>`（E）。
  - `--log-file <file>`、`-v/--verbose`、`--quiet`、`--no-header`。
  - `--`／`++` 之後的使用者引數以 `OS.get_cmdline_user_args()` 讀取。
  - 對測試可能有用：`--fixed-fps <fps>`、`--time-scale <scale>`、`--disable-render-loop`、`--write-movie`、`--export-release/-debug/-pack/-patch`（E）。
  - **help 沒有**：`--test`、任何內建單元測試框架旗標、self-contained 模式說明。
- **最小 headless 指令（實跑，exit 0）**——暫存專案只有 `project.godot`（config_version=5、name），腳本 `extends SceneTree`、`_init()` 裡 `print("hello headless")` 後 `quit(0)`：

  ```powershell
  & "C:\code\mine\mecha-battle\Godot_v4.7.2-stable_win64_console.exe" --headless --path "<scratch>\proj" --script res://min0.gd
  # 輸出：標頭一行 "Godot Engine v4.7.2..." + "hello headless"；$LASTEXITCODE = 0
  ```

- 同指令跑 `quit(3)` 的腳本 → **exit 3**：exit code 可直接當測試結果。
- `--check-only --script res://bad.gd`（故意語法錯）→ `SCRIPT ERROR: Parse Error ...`，exit 1；語法正確的腳本 `--check-only` → exit 0。
- 不給 `--path`、cwd 不在任何專案內，只給 `--script <絕對路徑>.gd` 也能跑，`quit(3)` 同樣 exit 3；但此時 user:// 名為 `[unnamed project]`，`res://` 資源找不到。
- `--doctool <dir>` 在 headless 下約 4.7 秒、exit 0，輸出 810 個類別 xml；**xml 的 description 全空、無任何 deprecated 屬性**。
- **headless 執行會寫使用者層**（執行前後列目錄比對）：
  - 新增 `%APPDATA%\Godot\app_userdata\<專案名>\logs\`（godot.log ＋帶時間戳 log）；
  - 修改 `%APPDATA%\Godot\editor_settings-4.7.tres`（mtime 更新，內容未比對）；
  - `--doctool` 會**刪除** `%LOCALAPPDATA%\Godot\editor_doc_cache-4.7.res`（印出 "Deleting docs cache..."；編輯器下次開會重建）。
- 本機另有 `C:\code\mine\mecha-srpg\` 專案的 Godot 4.7.2 編輯器／console 行程在跑（非本段啟動，未動）。共用同一份 `%APPDATA%\Godot\editor_settings-4.7.tres`。

## 未驗證／查不到

- 4.7 相對 4.3／4.4 的差異：help 中看得到 `--export-patch/--patches`、`--accessibility*`、`--recovery-mode`、`--gpu-abort` 等旗標，但**哪些是 4.4 之後才加的查不到**（無舊版 exe 可對照、doctool 說明為空）。
- `--import`、`--main-loop`、`--quit-after`、`--no-header`、`--log-file` 的實際行為：未實跑。
- self-contained 模式（exe 旁放 `._sc_`／`_sc_` 檔以避免寫 %APPDATA%）：help 未提，未實測（且會寫進 repo 根，故未試）。
- editor_settings-4.7.tres 具體被改了什麼：未比對。

## 給架構設計者的選項（不下結論）

- 測試入口：(a) `--script` 跑 `extends SceneTree` 的測試腳本、以 `quit(code)` 回報；(b) `--main-loop` 自訂 MainLoop；(c) 引入第三方 GDScript 測試框架（需下載，屬使用者決定）。
- 語法 gate：`--check-only --script <檔>` 逐檔檢查（exit 1＝有錯）。
- 是否在意 headless 寫 `%APPDATA%\Godot`：接受（log 會累積）／用 `--log-file` 導走（未驗證能否完全避免）／採 self-contained（未驗證）。
- `--doctool` 會刪使用者層 doc cache，與另一個在跑的 Godot 編輯器共用目錄：之後是否禁用此旗標。
