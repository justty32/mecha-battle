# conventions — 程式碼慣例（碰原始碼的工作流共用）

[common/README](README.md)｜[INDEX](../../INDEX.md)

碰原始碼的工作流（feature-dev / refactor / investigation）共用這套規矩：**寫碼時要遵守什麼**。哪個檔負責什麼領域、測試在哪 → [code-map](code-map.md)；真相層優先序也在 [code-map](code-map.md)。結構整理原則 → [STRUCTURE](../../STRUCTURE.md)。

## 慣例

| 項目 | 規矩 |
|------|------|
| 行數 | 每支 `.gd` ≤ 300 行；查 `(Get-Content f).Count` |
| 引用 | 只用 `preload`，禁 `class_name`（`addons/` 符合[輪子條件](../decisions.md)可例外）；grep 查 |
| 架構 | 無 InputMap、跨層訊號；autoload 可用但 sim 不取用；`addons/` 例外條件見 [decisions](../decisions.md)（sim 永不放行）；查 `project.godot` |
| 型別 | 加型別標註；識別字英文、註解繁中；review |
| sim 純度 | 見 [testing](../testing.md) 硬規則指令 |
| 素材 | `game/` 無圖、字型、音檔、`.import`；查 `git ls-files game` |
| 數值 | 字面量放 `game/data/`（規則 `defs.gd`、3D 鏡頭色彩 `defs3d.gd`、機體外型 `mech_parts.gd`、環境 `environments.gd`、分層場景 `scenario_layers.gd`），他處只留 0、1、0.5、2；review |
| 契約 | 照 [契約](../planning/plans/2026-12-08-prototype-plan-contracts.md)，可加欄位不可改名；`dev/verify.ps1` |
| 繪圖 | 畫面與快照只消費 `view/draw_list.gd` 圖元；查 `_draw` |
