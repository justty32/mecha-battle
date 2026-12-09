> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型架構：目錄佈局、檔案清單、寫碼約定

[主檔](2026-12-08-prototype-architecture.md)｜相關：[lanes](2026-12-08-prototype-architecture-lanes.md)、[env](2026-12-08-prototype-architecture-env.md)

## 佈局（定案：Godot 專案放子資料夾 `game/`）

```
mecha-battle/
├─ AGENTS.md、CLAUDE.md、wf/、tools/、inbox/、.claude/     既有，不動
├─ Godot_v4.7.2-stable_win64*.exe                         既有，.gitignore 排除
├─ .gitignore
├─ dev/            啟動與驗證的包裝腳本（PowerShell／cmd）
├─ game/           Godot 專案根（res://）
│  ├─ project.godot、main.tscn
│  ├─ app/         組裝與時鐘
│  ├─ data/        佔位數值、開關、測試場景
│  ├─ sim/         模擬層（RefCounted）
│  ├─ view/        呈現層（Node）
│  └─ tests/       headless 測試
├─ .local/         （不進 git）暫存、Godot 重導向資料、codex 輸出
└─ editor_data/、._sc_   （不進 git，視驗證結果才有，見 env）
```

理由：repo 根已有 `wf/`、`tools/`、`inbox/` 與兩個執行檔；專案若放根，Godot 會把它們全掃進 `res://`，`.godot/` 快取也落在根。放 `game/` 後 `res://` 只有遊戲本身。代價：指令要帶 `--path game`（已包在 `dev/` 腳本裡）。之後要搬回根，走 refactor 的搬移專章。

## 檔案清單

目的：列出原型要建立的每個檔（路徑、一句職責、所屬切線、所屬層），給細化段照單派工。

已抽到 [2026-12-08-prototype-architecture-files.json](2026-12-08-prototype-architecture-files.json)（35 列）。

欄位說明：

- `file`：相對 repo 根的路徑（以 `/` 開頭）。
- `role`：職責一句話。
- `lane`：切線代號 L0–L3，定義見 [lanes](2026-12-08-prototype-architecture-lanes.md)。
- `layer`：`repo`／`dev`／`game`／`data`／`sim`／`app`／`view`／`tests`。

統計：L0 共 11 列（.gitignore、dev 5 檔、project.godot、data 3 檔、測試執行器）；L1 共 11 列（sim 9 檔、時鐘、sim 測試）；L2 共 11 列（view 10 檔、view 測試）；L3 共 2 列（main.tscn、main.gd）。GDScript 共 27 檔。

各層一句話：`data`＝數值與場景；`sim`＝世界狀態、格、尋路、移動、戰鬥、指令、據點、敵方 AI；`app`＝時鐘與組裝；`view`＝投影、排序、三個繪圖層、外形、輸入、選取、HUD、按鍵表；`tests`＝一個執行器＋兩個案例檔；`dev`＝Godot 包裝、驗證入口、repo 外寫入稽核、兩個給使用者雙擊的啟動檔。

## 寫碼約定（原型期間；細化段寫進 conventions）

1. **單檔 ≤ 300 行**。預估最容易超標的是 `movement.gd`、`input_controller.gd`、`cases_sim.gd`；超過就按職責再拆（例如把落點分配拆成 `formation.gd`），拆檔時同步更新檔案清單。
2. **跨檔引用一律 `const X = preload("res://…/x.gd")`，不用 `class_name`**。原因：全域類別名要靠編輯器掃描後寫進 `.godot/` 快取才認得，fresh clone 直接跑 `--headless --script` 可能找不到（待細化段驗證；用 preload 就不受影響）。
3. **不用 autoload、不用 InputMap、不用訊號跨層**（view 讀狀態＋取事件）。
   > 註（2026-12-09）：autoload 已解禁（app／view／`addons/` 可用，`game/sim/` 不取用）；`class_name` 仍禁（`addons/` 依輪子條件例外）。現行決定以 [decisions](../../decisions.md) 為準，本條保留原文。
4. 變數與函式加型別標註；識別字用英文，註解用繁中（預設，使用者可改）。
另外三條是可以用搜尋檢查的硬規則：

5. `sim/`、`data/` 不得出現 `Node`、`Input`、`get_tree`、`randf`／`randi`、`Time.`、`OS.`。這條可用 grep 檢查。
6. 不放任何圖檔、字型、音檔；專案內不應出現 `.import` 檔。
7. 所有數值字面量放 `data/defs.gd`；`sim/` 與 `view/` 內只留 0、1、0.5 這類結構性常數。

## `.gitignore`（L0 建立）

```
Godot_v*.exe
/.local/
/editor_data/
/._sc_
/game/.godot/
```

- 1 MB 限制：repo 內除了兩個被排除的執行檔，沒有任何會接近 1 MB 的 tracked 檔（無圖檔；最大的是文字腳本）。
- `*.gd.uid`：Godot 4.4 起編輯器會在每個腳本旁產生 `.uid` 小檔。預設**進 git**（官方建議，檔很小）。headless `--script` 會不會產生這些檔＝待細化段驗證；若會產生就一併 commit，不要加進 `.gitignore`。

## `project.godot` 要點（L0 建立；鍵名待細化段驗證）

- `config_version=5`、`application/config/name="mecha-battle"`（調查已驗證最小專案只需這兩項）。
- `application/run/main_scene="res://main.tscn"`、視窗 1280×720、可調整大小。
- 關閉檔案 log（鍵名見 [env](2026-12-08-prototype-architecture-env.md)）。
- 不寫 `[autoload]`、`[input]`、`[rendering]` 區段；用引擎預設。
