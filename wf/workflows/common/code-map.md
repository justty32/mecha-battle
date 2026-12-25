# code-map — 程式碼導航 index（哪個檔負責什麼）

[common/README](README.md)｜[INDEX](../../INDEX.md)

碰原始碼前先查這張表，只讀相關領域列出的檔；動完再照維護鏈把表更新回去。寫碼慣例本身在 [conventions](conventions.md)。

## 領域表

<!-- wf-nav -->
| 領域 | 檔案 | 職責 | 測試在哪 |
|------|------|------|---------|
| data | `game/data/*.gd` | 數值 defs、開關、場景；3D 的鏡頭色彩、機體外型、環境；開放資料表（[契約](../planning/plans/2026-12-25-open-data-contracts.md)）| T3–T29 |
| sim | `game/sim/*.gd` | 純資料世界：格、尋路、移動避讓、推擠（`separation.gd`）、多方敵我（`sides.gd`）、戰鬥、命令、勝負、敵 AI | `tests/cases_sim.gd`（T3–T8）|
| app | `game/app/*.gd`、`game/main.tscn` | 固定步長時鐘、主場景組裝、2D／3D 切換、冒煙、開關切換 | T6、T1、冒煙 |
| view | `game/view/*.gd` | 投影、排序、圖元清單、繪製、輸入、HUD、SVG 後端、共用下令與速度切換（`commands.gd`）| T2、快照 |
| view3d | `game/view3d/*.gd`、`solid*.gdshader*` | 3D 鏡頭點選、場景對帳、輸入；長相：`solid3d.gd`（一列資料→切角塊＋描邊合成一張網格）、共用材質 `solid.gdshaderinc`、機體 `mech_builder.gd`、建築 `props3d.gd`、地面與星點 `terrain3d.gd` | T9–T12、冒煙 |
| tests | `game/tests/*.gd` | headless 執行器與案例（含 `view3d` scope）| — |
| tools | `game/tools/*.gd` | 2D 快照；3D 截圖骨架；基準軌跡 | `dev/snapshot*.ps1` |
| 規模量測 | `dev/bench.sh`（`verify\|tick\|sub\|path\|select\|spike\|3d`）、`game/tools/bench*.gd` | 量幾台撐得住；`bench_step.gd` 在外部照 `SimWorld.step` 的順序計時，改 `step` 要同步改它 | `dev/bench.sh verify`（順序錯會紅）|
| dev | `dev/*` | Godot 包裝、驗證、快照、使用者啟動檔| `dev/verify.ps1` |

`dev/` 的 `.ps1`／`.cmd` 給 Windows，`.sh` 給 Linux（驗證＝`dev/verify.sh`）。

**z 軸分層**散在各領域：sim `layers.gd`（層數、同層、升降、跨層距離、高度上下限驗證）與 `sim_world.gd`（讀場景選填 `z_min`／`z_max`／`max_layers`）、data `scenario_layers.gd`（分層場景）與 `environments.gd` 的 `layer_alts`、app `main.gd` 的 `--scenario=space|sea`、tools `trace.gd`（基準軌跡）、tests `cases_layers.gd`（T13–T15）、dev `play-space.cmd`／`play-sea.cmd`。

**小隊單位**散在各領域：sim `squads.gd`（`enroll`／`bury` 小隊查表、`assign` 多隊多台時的方塊陣形，否則等同 `Movement.assign_slots`）與 `unit.gd` 的 `squad_id`、`sim_world.gd` 的 `squads`／`next_squad_id`；view `squads_view.gd`（`expand` 點一台選整隊、`groups`）、`hud.gd` 的 `SQ` 摘要行、view3d `markers3d.gd` 的隊環；data `scenario_squads.gd`（`--scenario=squads`）；tests `cases_squads.gd`（T16）、`cases_squads_view.gd`（T17）；dev `play-squads.cmd`。契約見 [小隊契約](../planning/plans/2026-12-10-squads-plan-contracts.md)。

**加速**：sim `neighbors.gd`（鄰居表與各方名冊，每 tick 重建、不進 digest）、`clearance.gd`（淨空表，`grid.gd` 用來跳過空地）、`pairing.gd`（落點貪婪配對）；view3d `shot_finder.gd`；慢版對照在 `tests/ref/`，改移動、推擠、戰鬥、索敵、格子的規則時兩邊都要改；tests `cases_neighbors.gd`（T30），長比對 `tools/compare.gd`。

**靈能與技能**散在各領域（契約見 [開放資料契約](../planning/plans/2026-12-25-open-data-contracts.md)）：sim `loadouts.gd`（配裝展開、負載與輸出檢查）、`effects.gd`（效果動詞、形狀打到誰、`WORDS`）、`skills.gd`（下令、靈能、冷卻、結算）、`skill_ai.gd`、`statuses.gd`、`zones.gd`；view `skill_aim.gd`（選招與瞄準）、`skill_bar.gd`（圖示列）、`skill_icon.gd`、`power_feed.gd`（把世界整理成畫面要的純資料）；長相只在 `draw_powers.gd`（2D）與 view3d `powers3d.gd`（3D），要換外觀就換這兩支；data `skill_icons.gd`、`scenario_village.gd`（`--scenario=village`）；tests T22–T29；dev `play-village.cmd`。

一列一個**領域**、不是一列一個檔；檔案欄可用 glob。表大到難讀就按領域拆成 `common/code-map/` 資料夾＋一個 index（照 [STRUCTURE](../../STRUCTURE.md) 四級成長軌跡）。

## 真相層優先序

各專案可以改自己的優先序，但必須明確。預設：

```text
code/tests > schema/examples/fixtures > code map > docs > generated
```

- 上層與下層衝突時，**以上層為準並修正下層**。
- generated（產生出來的檔、html）永遠不是唯一真相。
- 原始來源與摘要衝突時，以**原始來源**為準。
- code map 是**導航不是規格**；行為以 code/tests 為準。

## 維護鏈：程式碼 > code map > 文檔

**優先級**（衝突或時間不夠時，依序保持一致）：程式碼 > code map > 文檔。
**code map 與程式碼衝突時以程式碼為準，立刻改 code map。**

1. **修改前**：先讀本表找到相關領域，只讀清單裡的檔——不讀無關領域的檔。
2. **修改後**：新增／刪除了原始碼檔案，或某檔職責顯著改變，必須同步更新本表。
3. 原始碼裡**不加**「對應 code map」的註釋（維護成本過高）；反向查找直接 grep 本檔。
4. 迭代期間本表可暫時落後，**commit 前必須對齊**（見 [feature-dev](../feature-dev/README.md)）。
