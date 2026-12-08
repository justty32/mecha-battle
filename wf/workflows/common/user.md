# user — 使用者偏好與確認邊界

[common/README](README.md)

agent 不用重猜的事。always-on 鐵律在 AGENTS.md，這裡是**這位使用者**的偏好——改了改這裡，不改鐵律。

**何時用**：使用者說了偏好、講定了確認邊界（哪些事可以直接做、哪些一定先問）、或講定分支慣例／時區／語言時，記到這裡。
**何時不用**：一次性的小事不必記（例如「這次先不要跑測試」）——那是當下的指示，不是長期偏好；長期知識歸屬層的原則見 [STRUCTURE](../../STRUCTURE.md)。

## Done when

對應的那一列已更新（或新開一列），沒有留下與新偏好矛盾的舊值。

| 項目 | 設定 |
|------|------|
| 語言 | 繁中（使用者以繁中溝通）；程式註解繁中、識別字英文 |
| 分支慣例 | `main`；commit 身分為 repo-local justty32（不改全域 git 設定）|
| 直接做、不用問 | 每條線收線 commit 後推送 `origin main`（使用者已授權；不 force）|
| 一定先問 | 其他對外動作依鐵律 2；repo 為公開，commit 前查無 email、使用者名稱、>1 MB 檔 |
| 回覆風格 | 通用風格見 [reply-style.md](reply-style.md)；這位使用者的例外：待定；使用者問「要不要」時附**可執行判準**（門檻數字）與後果，讓他能改數字 |
| 時區 | Asia/Taipei（本機系統時區 Taipei Standard Time，UTC+08:00）|

領域詞彙常猜錯 → 開 `glossary.md`（見 [common/README](README.md)）。
