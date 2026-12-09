# WAIT_USER — 等待使用者（只列 open）

[INDEX](INDEX.md)｜我的進度另記 [SESSION-LOG](SESSION-LOG.md)

需要**使用者親自**做 / 驗證 / 決定的事：實機測試、外部服務登入、環境變數、權限、付費、需帳號的下載、去開另一個 agent。agent 做到結構性驗證的極限，跨不過的那關記這裡。

條目格式：`- [工作流] 請使用者做什麼 → 做完我接著做什麼`，做完即刪。等別的 session / agent 不記這裡（判別表見 [WORKFLOWS](WORKFLOWS.md)）。

> 膨脹就拆：堆多了就開 `wait-user/` 按類別拆檔，本檔只留一張 `| 類別 | open | 清單 |` 導航表，每列連到 `wait-user/<類別>.md`（照 [STRUCTURE](STRUCTURE.md)）。

## 待使用者項

| 類別 | open | 清單 |
|------|------|------|
| 畫面與手感驗收 | 3 | [wait-user/visual](wait-user/visual.md) |
| 玩法設計決定 | 0 | [wait-user/planning](wait-user/planning.md) |

- [dev-env] 請確認工作假設（Godot 4.7.2、GDScript、分支 main、commit 身分 justty32、codex 代別）——文件已照預設填 → 有異議我改 dev-env／user
- [planning] 請確認 3D 畫面驗收方式：是否允許 agent 開視窗截圖（你的傾向，尚未正式授權）與時機（例如只在你不在電腦前時）；是否要試「不搶畫面的出圖方式」——選項與代價見 [view3d verify spec](workflows/planning/specs/2026-12-08-view3d-verify.md) → 選定後細化段據此寫 3D 驗收
- [dev-env] codex 在此 ChatGPT 帳號只能用 gpt-6-luna（astra／sol 報不支援），要換方案或接受 luna 當寫碼主力？→ 定了我改 team-model／plans
