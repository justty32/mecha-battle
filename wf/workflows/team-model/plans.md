# 方案與時間軸

本頁由 [`../team-model.md`](../team-model.md) 拆出。

這頁是 **project-owned**——隨每月帳單與錢包變動，**每次改動要標日期**，kernel 升級不會覆蓋它。

| 角色 | 現在 | 變動後 |
|---|---|---|
| 頂層 | 待定 | 待定 |
| 領導 | 待定 | 待定 |
| 工人（大量、便宜）| 待定 | 待定 |
| 工人（重要部分）| 待定 | 待定 |

某一層的模型要消失時（方案到期、漲價、下架），先在這裡寫替代方案與連帶效果（通常是工人層消耗整體上升），headcount 要不要下修也一併在這裡定。

## 2026-12-09 派線流程（使用者指示）

現行結論，取代同日舊的「程式碼盡量都由 codex 寫」一段（來源見 [decisions](../decisions.md)）。

**頂層**只跟使用者溝通，事情盡量交給 agent：普通工作給 Opus，簡單工作與雜活給 Sonnet；agent 可再開子 agent；**所有 agent 做事前都要通讀 AGENTS.md 與 wf/ 規矩**。頂層只調度、寫 prompt、代跑驗證、核驗收、改 wf 文件與 commit。

**正規流程**：Opus 帶隊指揮 Sonnet 蒐集資料 → 另一個 Opus 彙總交給 Fable → Fable 設計規劃與架構 → 另一個（可多個）Opus 細化 → Opus 帶隊指揮 Sonnet 實作。低難度任務簡化為「Opus 帶隊指揮 Sonnet」。

**codex CLI**：盡量用 PowerShell 呼叫；gpt-6-astra ≈ Opus、gpt-6-sol ≈ Sonnet，可嫁接替換對應層（程式碼盡量由 astra 寫）。**實測（2026-12-09）：astra／sol 在此 ChatGPT 帳號不可用（報 not supported when using Codex with a ChatGPT account），使用者 2026-12-10 確認：codex 一律用 `-m gpt-6-luna` 當寫碼主力，原本嫁接 astra／sol 的位置都由 luna 擔任；需要 Opus 等級判斷的仍由 Claude Opus 負責。**呼叫 astra／sol **一定要設 goal**（容易做到一半就停）；gpt 系愛寫、愛跑測試（可佔八成時間），交接書寫明**只寫／只跑必要的測試**。

**暫停（2026-12-10）**：使用者的 GPT 訂閱已取消，codex 自 2026-12-10 起暫停，上段 luna 用法僅留供日後恢復參考；嫁接 codex 的位置改由 Claude sonnet 擔任、opus 改由 Claude opus 擔任（寫碼走 Claude opus 帶 sonnet），使用者說恢復前不啟用。

環境邊界與 commit 規矩見 [user](../common/user.md)。
