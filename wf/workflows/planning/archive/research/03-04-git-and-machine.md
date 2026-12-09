> 封存 2026-12-09，原因：原型動工前的事實調查，2D 原型已完工；環境與指令的現行做法見 `wf/workflows/dev-env.md`、`wf/workflows/testing.md`

# 題 3：git 身分／題 4：機器資源

[索引](2026-12-08-prototype-research.md)

## 題 3：git 身分（只讀）

### 已驗證事實

- Windows：`git config --global` 的 user.name／user.email 是另一組身分（**不是** justty32；不使用，值不記錄）。
- WSL：`wsl git config --global --get user.name` → `justty32`；`user.email` 為 justty32 帳號的信箱（值取自 `wsl git config --global`，此處不記錄）。
- 結論：之後 commit 用 **`justty32` 與其信箱，來源＝WSL 的 git global 設定**。Windows 端 global 是另一組身分，直接在 Windows 下 commit 會用錯。

### 未驗證／查不到

- repo 尚未 git init，無 repo-local 設定可查；gh 登入狀態未查。

### 給架構設計者的選項

- git init 後設 repo-local `user.name/user.email`（只影響本 repo）／每次 commit 用 `git -c user.name=... -c user.email=... commit`／在 WSL 內做 commit。改全域設定不在選項內（使用者未授權）。

## 題 4：機器資源（唯讀）

### 已驗證事實

- CPU：Intel Core Ultra 7 258V，邏輯 8、實體 8（無超執行緒）。
- 記憶體：總 31.5 GB；查詢當下可用 9.5 GB。
- 當下記憶體大戶（依行程名合計）：Memory Compression 4.6 GB、claude 2.8 GB、chrome 2.8 GB、vmmemWSL 2.4 GB、svchost 1.8 GB、Code 1.5 GB、msedgewebview2 0.8 GB、ChatGPT 0.8 GB。
- 另有 mecha-srpg 專案的 Godot 編輯器在跑（見[題 1](01-godot-cli.md)）。

### 估計（未實測）

- 每個 Claude／codex agent 行程約 0.4–0.8 GB；Godot headless 約 0.15–0.4 GB、吃約 1 核（匯入時更高）。
- 算法：可用 9.5 GB − 保留 3 GB（使用者桌面與瀏覽器波動）＝ 6.5 GB；CPU 8 核保留 2 核給使用者。

### 保守建議數字

- **同時 agent ≤ 4、Godot headless ≤ 2**（合計約 4.5 GB、6 核內）；每加開一個先重查可用記憶體，**可用 < 4 GB 就不再加開**。使用者已在指令中限定本輪「同時 ≤ 2 個子 agent、不平行跑多個 Godot」，以使用者指令為準。

### 給架構設計者的選項

- 自動測試是否允許平行多個 Godot headless（1 個最穩；2 個是上限估計）。
