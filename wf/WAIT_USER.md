# WAIT_USER — 等待使用者（只列 open）

[INDEX](INDEX.md)｜我的進度另記 [SESSION-LOG](SESSION-LOG.md)

需要**使用者親自**做 / 驗證 / 決定的事：實機測試、外部服務登入、環境變數、權限、付費、需帳號的下載、去開另一個 agent。agent 做到結構性驗證的極限，跨不過的那關記這裡。

條目格式：`- [工作流] 請使用者做什麼 → 做完我接著做什麼`，做完即刪。等別的 session / agent 不記這裡（判別表見 [WORKFLOWS](WORKFLOWS.md)）。

> 膨脹就拆：堆多了就開 `wait-user/` 按類別拆檔，本檔只留一張 `| 類別 | open | 清單 |` 導航表，每列連到 `wait-user/<類別>.md`（照 [STRUCTURE](STRUCTURE.md)）。

## 待使用者項

- [dev-env] 請使用者定技術選型與開發慣例：採用的 Godot 版本（專案根已有 4.7.2 執行檔，是否就用它）、GDScript 或 C#、測試框架與驗證指令（快速／完整／lint）、分支慣例、程式碼慣例，以及除本機外有無其他開發機或 CI → 定了我填 `workflows/dev-env.md`、`workflows/testing.md`、`workflows/common/conventions.md`、`workflows/common/user.md` 的「待定」欄與 AGENTS.md 鐵律 1 的驗證指令
