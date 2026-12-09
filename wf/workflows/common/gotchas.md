# 共通踩坑（跨工作流）

[common/README](README.md)

不專屬任一工作流的坑記 / 查這裡；工作流專屬的坑記在該工作流自己的 `gotchas.md`（長出來後在下表加一列導流）。

**何時用**：使用者說「記個踩坑」「上次也是這樣」；或動手前要查這個現象以前撞過沒。
**何時不用**：坑專屬某個工作流、而那個工作流已有自己的 `gotchas.md` → 記在那裡；**只撞過一次**的意外 → 不記（門檻是第二次撞到）。

## Done when

- 下表對應的檔多一條坑（粗體標題＋一兩句現象與對策），或查到既有條目並照它處理。

## 哪類坑記哪裡

| 坑的性質 | 記 / 查這裡 |
|---------|------------|
| 共通坑 | **本檔** |

---

- **`python3` 是 Windows 商店空殼，wf-lint 的 Python 檢查靜默跳過**：本機 `command -v python3` 找得到，但一執行只印「Python was not found」；`wf-lint.sh` 因此判定有 Python，錨點、BIGLIST、資料檔連結檢查實際沒跑卻顯示 0。對策：不改 `wf/tools/`（kernel 工具）；**固定跑法 `bash dev/wf-lint.sh --strict`**（自動找真的 Python、經 `.local/tmp/pyshim/` 轉給 `python3`、不產 `__pycache__`），直接跑 `wf/tools/wf-lint.sh` 得到的 0 不算數；單項要查就直接用 `python` 跑 `wf/tools/check_anchors.py <root>`、`wf/tools/find_big_lists.py --min 1024 <md…>`、`wf/tools/tabledb.py check <json>`。
- **跑 wf-lint／`wf/tools/*.py` 會在 `wf/tools/` 產生 `__pycache__`，容易被 commit 進公開 repo**：repo 根 `.gitignore` 已排除 `__pycache__/` 與 `*.pyc`。對策：commit 前仍把 `wf/tools/__pycache__` 移到 `.local/tmp/trash/`，並查 `git ls-files` 無 `.pyc`／`__pycache__`。
