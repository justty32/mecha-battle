# WAIT_USER — 等待使用者（只列 open）

[INDEX](INDEX.md)｜我的進度另記 [SESSION-LOG](SESSION-LOG.md)

需要**使用者親自**做 / 驗證 / 決定的事：實機測試、外部服務登入、環境變數、權限、付費、需帳號的下載、去開另一個 agent。agent 做到結構性驗證的極限，跨不過的那關記這裡。

條目格式：`- [工作流] 請使用者做什麼 → 做完我接著做什麼`，做完即刪。等別的 session / agent 不記這裡（判別表見 [WORKFLOWS](WORKFLOWS.md)）。

> 膨脹就拆：堆多了就開 `wait-user/` 按類別拆檔，本檔只留一張 `| 類別 | open | 清單 |` 導航表，每列連到 `wait-user/<類別>.md`（照 [STRUCTURE](STRUCTURE.md)）。

## 待使用者項

| 類別 | open | 清單 |
|------|------|------|
| 畫面與手感驗收 | 18 | [wait-user/visual](wait-user/visual.md) |

- [testing] 請看 3D 畫面：雙擊 `dev\play.cmd`（預設 3D；`dev\play2d.cmd` 開 2D，遊戲中 F4 切換），照 [wait-user/visual](wait-user/visual.md) 的「3D 目視 8 項」回報 → 我依回報調鏡頭預設、尺寸、顏色
- [testing] 請看 z 軸分層：雙擊 `dev\play-space.cmd`（宇宙）／`dev\play-sea.cmd`（海底），選單位按 PageUp／PageDown 升降，照 [wait-user/visual](wait-user/visual.md) 的「z 軸目視 7 項」回報 → 我依回報調層高、高度提示與升降規則
- [dev-env] 請確認工作假設（Godot 4.7.2、GDScript、分支 main、commit 身分 justty32、codex 代別）——文件已照預設填 → 有異議我改 dev-env／user
- [planning] z 軸分層 5 題（詳見 [spec 待使用者決定](workflows/planning/specs/2026-12-09-zaxis-architecture.md)；未答照預設動工）：①層數層高，預設 2 層 `[0, 3]` 格（上層須 > 1.5 格才飛越建築）②跨層能否互射，預設可（層差 3 格時射程 6 的武器水平只剩 5.2 格；`cross_fire=false` 即只同層）③哪裡能升降，預設任意處（覺得建築對高層無阻擋意義就改限定升降點，多一條線）④升降耗時，預設每層 1.5 秒、升降中不能開火可被打（`shift_s`、`fire_while_shifting` 可改）⑤是否加 T13–T15 三個測試案例，預設加（完整驗證多跑 > 10 秒就減半 tick）→ 答了我改 `data/` 對應值或交接書
- [planning] 請決定單位粒度：單機（現行）或小隊 → 定了我改 scenario 與選取邏輯
- [planning] 請決定暫停中可否下令的預設（現行＝可，開關 1）→ 定了我改 `data/switches.gd` 預設
- [planning] 請確認 3D 畫面驗收方式：是否允許 agent 開視窗截圖（你的傾向，尚未正式授權）與時機（例如只在你不在電腦前時）；是否要試「不搶畫面的出圖方式」——選項與代價見 [view3d verify spec](workflows/planning/specs/2026-12-08-view3d-verify.md) → 選定後細化段據此寫 3D 驗收
- [dev-env] 署名要統一嗎（`42764ee` 是 Opus 5.5，餘為 Fable 5.2）→ 授權強制推送才改
- [dev-env] L0 結果檔 §4：codex 執行時 `~/.codex` 有檔案變動（清單見該節），請確認可接受 → 不接受我改派工方式
