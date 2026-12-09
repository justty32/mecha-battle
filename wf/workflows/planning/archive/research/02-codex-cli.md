> 封存 2026-12-09，原因：原型動工前的事實調查，2D 原型已完工；環境與指令的現行做法見 `wf/workflows/dev-env.md`、`wf/workflows/testing.md`

# 題 2：codex cli

[索引](2026-12-08-prototype-research.md)

只做唯讀查詢與 `--help`；未啟動任何 codex 任務、未改設定、未讀 auth.json。

## 已驗證事實

- 安裝位置：`%LOCALAPPDATA%\Programs\OpenAI\Codex\bin\codex.exe`；`codex --version` → `codex-cli 0.174.0`。WSL 內沒有 codex。
- `codex exec --help`（非互動，別名 `e`；子指令 resume／fork／review）實際旗標：
  - 工作目錄 `-C, --cd <DIR>`；追加可寫目錄 `--add-dir <DIR>`（可重複）。
  - 沙箱 `-s, --sandbox`：`read-only | workspace-write | danger-full-access`。
  - 核准：**exec 沒有 `-a`**（頂層互動 `codex --help` 才有 `-a on-request|never`），也**沒有 `--full-auto`**；有 `--approve-for-me`（核准請求改走自動審核，用 workspace-write 沙箱）、`--dangerously-bypass-approvals-and-sandbox`、`--dangerously-bypass-hook-trust`。
  - 模型 `-m, --model`；設定覆蓋 `-c key=value`（TOML 值，如 `-c model_reasoning_effort="high"`）；`--enable/--disable <FEATURE>`。
  - `-p, --profile`、`--ignore-user-config`、`--ignore-rules`、`--strict-config`。
  - `--skip-git-repo-check`（非 git 目錄需要；本專案目前未 git init）、`--ephemeral`（不存 session）、`--trust`（會寫入信任設定）、`--worktree`。
  - 輸出 `--json`（JSONL 事件到 stdout）、`-o, --output-last-message <FILE>`、`--output-schema <FILE>`。
  - PROMPT 可為參數或 `-`／stdin；stdin 有管線且同時給 prompt 時，stdin 會附加成 `<stdin>` 區塊。
- 模型 id（唯讀 `~/.codex/models_cache.json`）：可見 `gpt-6.2-sol`、`gpt-6.2-astra`、`gpt-6.1-sol`、`gpt-6.1-terra`、`gpt-6-astra`、`gpt-6-sol`、`gpt-6-luna`、`gpt-5.6-luna`；隱藏 `gpt-5.6-sol`、`gpt-5.6-terra`、`gpt-reserve`、`codex-auto-review`。
- `~/.codex/config.toml` 現行預設：`model = "gpt-6-astra"`、`model_reasoning_effort = "high"`、`service_tier = "fast"`；**無 goal 專屬設定鍵**。
- goal 機制：
  - `codex features list` → `goals  stable  true`（預設啟用，不需 `--enable`）。
  - codex.exe 內字串：TUI 斜線指令 `Usage: /goal [<objective>|clear|edit|pause|resume]`；提示文字指出 goals 啟用時用 `/goal` 設定或查看長任務目標；模型端工具 `get_goal`、`create_goal`（參數 objective、可選 token budget）、`update_goal`（只能標 complete／blocked／paused）；狀態字樣 Pursuing goal／Goal stalled／Goal unmet／Goal achieved；有「resumed goal turns」——goal 未達成時閒置會自動續跑。
  - `~/.codex/history.jsonl` 有使用者在互動 TUI 打過 `/goal <目標>` 的紀錄；`~/.codex/goals_1.sqlite` 存在（未開）。

## 未驗證／查不到

- **非互動 `codex exec` 怎麼設 goal：查不到。** exec 的 help 無 goal 旗標，config 無 goal 鍵；`/goal` 是 TUI 斜線指令，exec 是否解析 prompt 開頭的 `/goal ...` 未驗證（規定不得啟動任務）。候選（皆未驗證）：(a) prompt 以 `/goal <目標>` 開頭；(b) prompt 內要求模型先呼叫 `create_goal`；(c) 改用互動 TUI（終端多工器送 `/goal`）而非 exec。
- `-m gpt-6-sol`／`gpt-6.2-sol` 等在此帳號是否實際可用：只見於 models_cache，未實測。
- PowerShell 下等價於 `< /dev/null` 的寫法（避免卡 stdin）：未實測。
- 未跑 `exec resume/fork/review --help`。

## 非互動指令範本（PowerShell；goal 那段未驗證）

```powershell
codex exec -m gpt-6-sol -c model_reasoning_effort="high" -s workspace-write `
  -C "C:\code\mine\mecha-battle" --add-dir "<額外可寫目錄，如 inbox>" `
  --skip-git-repo-check --ephemeral --json -o "<scratch>\last.txt" `
  "/goal <目標＋寫死的驗收條件>`n讀 <交接書絕對路徑> 並完整執行；驗收條數已寫死，不要自行加碼。" `
  > "<scratch>\run.jsonl" 2>&1
```

- astra 換 `-m gpt-6-astra`（或較新的 `gpt-6.2-astra`）。不加 `--dangerously-*`、`--trust`；exec 無 `-a`。

## 給架構設計者的選項（不下結論）

- 用哪一代模型 id：team-model 表寫的 `gpt-6-astra/sol` 與快取中較新的 `gpt-6.1-*`／`gpt-6.2-*`。
- goal 設定方式：先用極小任務實測 (a)／(b)，或直接走互動 TUI＋`/goal`。
- 核准：`--approve-for-me`（自動審核）vs. 無人值守時遇批准提示就卡住。
