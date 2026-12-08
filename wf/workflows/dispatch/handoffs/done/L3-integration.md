# 任務：組裝主場景、全範圍驗證到綠、出整合快照、對齊 wf 文件並 commit

> 共同規矩見 [handoffs/README](../README.md)（本交接書的一部分）。**由實作領導親自做**，不交給 codex：要動 `wf/`、`AGENTS.md`（調度者保留區）、要跨線修介面。前置：L1（a、b）與 L2 都已收線並 commit。

## 背景與唯一目標

接縫只有 L3 看得到。唯一目標：**`dev/verify.ps1` 全範圍綠、整合快照看過、文件反映實況、最終 commit**，原型交給使用者目視。

必讀：[契約](../../../planning/plans/2026-12-08-prototype-plan-contracts.md) 第 7 節、[快照附錄](../../../planning/plans/2026-12-08-prototype-plan-snapshot.md)、[verify spec](../../../planning/specs/2026-12-08-prototype-architecture-verify.md)、[files spec](../../../planning/specs/2026-12-08-prototype-architecture-files.md) 的寫碼約定、L0 結果檔（`wf/workflows/planning/plans/2026-12-08-prototype-L0-results.md`）、`.local/codex/L1-report.md`、`L2-report.md` 的 NOTES。

## 工作

1. 寫 `game/main.tscn`（一個掛 `main.gd` 的根節點；格式照 L0 結果檔 §2 第 11 項，失敗就照其退路）與 `game/app/main.gd`（照契約第 7 節）。
2. 跑 `pwsh -NoProfile -File dev/verify.ps1`（scope all），紅就修。**寫入權轉移**：L0–L2 已收線，其清單上的檔此時歸本線，只准做讓介面對上、讓驗證轉綠的最小修改；選配拆檔若存在，補進 `verify.gd` 的 T1 清單。**最多 5 次**，仍紅 → 停下回報。
3. L0 §2 第 9 項若寫「`--quit-after` 可用」：經 `dev/godot.ps1` 跑 `--headless --path game --quit-after 120`，存 `.local/tmp/L3/smoke.log`；不可用就略過並註明。
4. **整合快照**：`pwsh -NoProfile -File dev/snapshot.ps1 -Source sim`（真的 SimWorld），自己逐張看 7 張 PNG（照快照附錄第 4 節自查項），心得寫進終局報告；有問題就修再出，**最多 2 輪**。附給使用者看的清單＝`.local/snapshots/` 的 `start-tilt45`、`start-tilt60`、`start-tilt30`、`start-square`、`combat`、`occluded`、`placement` 七張 PNG（絕對路徑）。另把 `start-tilt45.svg`、`combat.svg` 複製到 `wf/workflows/planning/plans/snapshots/` 進版控（各須 < 1 MB，超過就不留）。
5. 更新文件（只改相關列，不重寫整檔）：
   - `AGENTS.md`、`wf/INDEX.md` 的專案描述：反映「**正方格斜俯視**（軸對齊、可調仰角）」「方格只管建築擺放與位置判定、**機甲以連續座標自由移動**」「佔位圖＝程式繪製的幾何」。`AGENTS.md` 鐵律 1 的「指令待定（技術選型後補）」換成 `pwsh -NoProfile -File dev/verify.ps1` 並刪「屆時填進」。不動 `<!-- wf-… -->` 標記。INDEX 的佈局表把「（遊戲原始碼目錄）待定」列換成 `game/`、`dev/`、`.local/`（不進 git）、`.gitignore` 各一列。
   - `testing.md`：快速＝`dev/verify.ps1 -Scope sim`、完整＝`dev/verify.ps1`；lint 列＝L1 驗收第 3 條的硬規則檢查；新增一列「呈現快照 `dev/snapshot.ps1`，agent 看圖」；目視列指向 WAIT_USER；框架＝自寫 `game/tests/verify.gd`。
   - `dev-env.md`：fresh clone 流程；指令表（跑起來＝使用者雙擊 `dev/play.cmd`、編輯器＝`dev/editor.cmd`、agent 一律經 `dev/godot.ps1`）；env var 列寫 `APPDATA`／`LOCALAPPDATA` 只在 `dev/godot.ps1` 行程內導到 `.local/godot/`；Godot 4.7.2 正式採用。
   - `common/conventions.md`：files spec 寫碼約定 7 條＋契約第 8 節＋「圖元清單是唯一繪圖來源」，每條附檢查方式。`common/code-map.md`：data／sim／app／view／tests／tools／dev 各一列。`common/user.md`：分支 `main`、commit 身分 repo-local justty32、不 push。
   - `WAIT_USER.md`：舊「技術選型」行改成「請確認工作假設（Godot 4.7.2、GDScript、main、justty32、codex 代別）——文件已照預設填」；verify spec **目視 8 項各一行**（`- [testing] 目視 n：… → 回報後我調整預設或開關`，跑法＝雙擊 `dev/play.cmd`，可先看快照）；L0 結果檔 §1、§4 的待決事項各一行。條列 > 1 KB 就照 STRUCTURE 拆：目視 8 行移到 `wf/wait-user/visual.md`，WAIT_USER 留導航表一列。
   - `SESSION-LOG.md`：刪掉「[planning] 遊戲架構規劃＋佔位符原型…」那行。
6. lint（Python 段改用 `python` 直接跑，見 `wf/workflows/common/gotchas.md`）：`bash wf/tools/wf-lint.sh --strict .`；`python wf/tools/check_anchors.py .`；`python wf/tools/tabledb.py check wf/workflows/planning/specs/2026-12-08-prototype-architecture-files.json`；`python wf/tools/find_big_lists.py --min 1024 --exempt-file AGENTS.md --exempt-file INDEX.md <第 5 步改過的 md>`。有命中先精簡；conventions、code-map 的表仍超 1 KB 就照 `common/data-files.md` 抽成同名 `.json`。
7. 最終 commit：先做 L0 交接書第 10 步兩道檢查；訊息 `L3: 原型整合與文件對齊`＋調度者給的 attribution 行；作者 justty32。不 push。

## 硬性限制

- **可寫檔案（列舉，共 16；標「條件」者僅條件成立才建）**：`/game/main.tscn`、`/game/app/main.gd`、`/AGENTS.md`、`/wf/INDEX.md`、`/wf/WAIT_USER.md`、`/wf/wait-user/visual.md`（條件）、`/wf/SESSION-LOG.md`、`/wf/workflows/testing.md`、`/wf/workflows/dev-env.md`、`/wf/workflows/common/code-map.md`、`/wf/workflows/common/conventions.md`、`/wf/workflows/common/user.md`、`/wf/workflows/common/conventions.json`（條件）、`/wf/workflows/common/code-map.json`（條件）、`/wf/workflows/planning/plans/snapshots/start-tilt45.svg`、`/wf/workflows/planning/plans/snapshots/combat.svg`（兩者條件：< 1 MB）；另可寫 `.local/tmp/L3/`、`.local/snapshots/`；加上第 2 步的寫入權轉移。
- **禁區**：`wf/tools/`（kernel，不改）、`planning/specs/`、`research/`、`CLAUDE.md`、`.claude/`、`tools/`、`inbox/`、上列以外的 wf 檔。不開視窗、不跑 `dev/play.cmd`／`editor.cmd`；Godot 只跑第 2、3、4 步的指令。

## 交付

| 產物 | 路徑 |
|------|------|
| 主場景與組裝 | `C:\code\mine\mecha-battle\game\main.tscn`、`…\game\app\main.gd` |
| 整合快照 | `C:\code\mine\mecha-battle\.local\snapshots\`（7 張 PNG）、`…\wf\workflows\planning\plans\snapshots\` |
| 文件更新、驗證 log | 上列 md；`…\.local\tmp\verify-*.log`、`…\.local\tmp\L3\` |

## 驗收（就這 10 條）

1. `game/main.tscn`、`game/app/main.gd` 存在；`game/` 下每支 `.gd` ≤ 300 行。
2. `dev/verify.ps1` exit 0、末行 `VERIFY OK`；`verify-normal.log` 恰 8 行 `PASS T`、0 行 `FAIL`、0 行 `SKIP`，T1 行 `缺 0`。
3. smoke log 無 `SCRIPT ERROR`，或報告寫明「L0 判定不可用，略過」。
4. `dev/snapshot.ps1 -Source sim` exit 0；7 張 PNG 存在；終局報告有逐張看圖結論與給使用者的 7 個絕對路徑。
5. L1 驗收第 3 條的硬規則檢查無輸出；`git ls-files game | Select-String '\.(png|svg|jpg|import|ttf|ogg|wav)$'` 無輸出。
6. `Select-String -Path AGENTS.md, wf/INDEX.md, wf/workflows/testing.md, wf/workflows/dev-env.md, wf/workflows/common/conventions.md, wf/workflows/common/code-map.md -Pattern '技術選型後補'` 無輸出；`AGENTS.md` 含 `dev/verify.ps1`、`正方格斜俯視`、`連續`。
7. WAIT_USER（含拆出檔）合計 8 行 `目視`；SESSION-LOG「最新進度」沒有 `[planning]` 行。
8. wf-lint TOTAL 行 broken=0、oversize=0；`check_anchors.py` 無輸出；`tabledb.py check` 印 `[]`；`find_big_lists.py` 對改過的檔無命中。
9. 兩道 1MB／執行檔檢查無輸出；`git log -1 --format='%an <%ae>'` 為 justty32 那組。
10. `git status --short` 無輸出；`git log --oneline` 有 L0、L1、L2、L3 的 commit；`git remote` 無輸出。

**就這 10 條。** 終局報告交調度者，由頂層轉給使用者（附 7 張快照路徑與 WAIT_USER 目視清單）。

## 完成證據

收線 2026-12-08：commit `8612aed`（L3: 原型整合與文件對齊）、`44c0e54`（L3: 排序偏移與 T2 誤差改取 defs），`dev/verify.ps1` 末行 `VERIFY OK`；登記見 [dispatch 歷史表](../../README.md#歷史收線後移來附完成證據)。
