# WAIT_USER — 等待使用者（只列 open）

[INDEX](INDEX.md)｜我的進度另記 [SESSION-LOG](SESSION-LOG.md)

需要**使用者親自**做 / 驗證 / 決定的事：實機測試、外部服務登入、環境變數、權限、付費、需帳號的下載、去開另一個 agent。agent 做到結構性驗證的極限，跨不過的那關記這裡。

條目格式：`- [工作流] 請使用者做什麼 → 做完我接著做什麼`，做完即刪。等別的 session / agent 不記這裡（判別表見 [WORKFLOWS](WORKFLOWS.md)）。

> 膨脹就拆：堆多了就開 `wait-user/` 按類別拆檔，本檔只留一張 `| 類別 | open | 清單 |` 導航表，每列連到 `wait-user/<類別>.md`（照 [STRUCTURE](STRUCTURE.md)）。

## 待使用者項

| 類別 | open | 清單 |
|------|------|------|
| 畫面與手感驗收 | 8 | [wait-user/visual](wait-user/visual.md) |

- [dev-env] 請確認工作假設（Godot 4.7.2、GDScript、分支 main、commit 身分 justty32、codex 代別）——文件已照預設填 → 有異議我改 dev-env／user
- [planning] 請決定單位粒度：單機（現行）或小隊 → 定了我改 scenario 與選取邏輯
- [planning] 請決定暫停中可否下令的預設（現行＝可，開關 1）→ 定了我改 `data/switches.gd` 預設
- [dev-env] L0 結果檔 §4：codex 執行時 `~/.codex` 有檔案變動（清單見該節），請確認可接受 → 不接受我改派工方式
