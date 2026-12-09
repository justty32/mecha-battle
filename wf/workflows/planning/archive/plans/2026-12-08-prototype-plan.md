> 封存 2026-12-09，原因：2D 原型（L0–L3）已完工；現行跨線契約留在 `wf/workflows/planning/plans/2026-12-08-prototype-plan-contracts.md`

# 原型動工計畫（2026-12-08）

[spec 主檔](../specs/2026-12-08-prototype-architecture.md)｜[跨線契約](2026-12-08-prototype-plan-contracts.md)｜[佔位數值](2026-12-08-prototype-plan-defs.md)｜[快照](2026-12-08-prototype-plan-snapshot.md)｜[交接書](../../dispatch/handoffs/README.md)｜[planning](../../planning.md)

細化段產出，給實作領導（opus）照表驅動工人。目標：把架構 spec 做成可操作的佔位符原型，讓使用者目視判斷玩法與呈現形式。範圍照 spec 的 scope（排除法），不做世界觀、平衡、內容、美術風格。

## 線、派誰、為什麼

| 線 | 派誰 | 理由 | 可寫檔 | 驗收 |
|----|------|------|--------|------|
| L0 地基 | 實作領導親自 | 定共同契約、量測 repo 外、試 codex 本身、git init，全是判斷題 | 12 | 8 |
| L1 模擬 | codex gpt-6-astra，兩階段 | 量體最大、尋路／避讓／決定性最難；可跑 Godot | 11＋1 選配 | 5 |
| L2 呈現 | codex gpt-6-astra | 使用者指示：astra 看圖／畫圖較強；要出快照自己看圖 | 15＋1 選配 | 6 |
| L3 整合 | 實作領導親自 | 動 `wf/`、`AGENTS.md`（保留區）、跨線修介面、看整合快照 | 16（6 個條件式）| 10 |

依賴 **L0 →（L1 ∥ L2）→ L3**，沿用 spec。理由：L1／L2 只靠 data 與契約銜接，平行可省一半時間；L1 內部 a→b 必須依序（b 改 `step()`）。可寫清單兩兩不重疊，聯集涵蓋 files.json 35 列＋快照追加 4 檔（`view/draw_list.gd`、`view/svg_backend.gd`、`tools/snapshot.gd`、`dev/snapshot.ps1`，全歸 L2；`dev/snapshot.ps1` 只呼叫 L0 的 `dev/godot.ps1`，L0 先 commit 故無先後問題）；L3 對 L0–L2 檔的修改靠「收線後寫入權轉移」，不列入它的清單。

模型退路（每線同）：astra 不可用 → `gpt-6.2-astra` → `gpt-6.1-astra`；codex 整體不可用、或 L0 證實 goal 設不起來 → **sonnet 子 agent**（照同一份交接書，Agent 工具派，同時 ≤ 2 個）。

## 資源規則

同時最多 2 個工人、全機 1 個 Godot 行程：`dev/godot.ps1` 以 repo 內 `.local/locks/godot.lock`（mkdir 鎖，被佔回 75）強制，領導另把 L1 驗證與 L2 出圖錯開排程（快照附錄第 3 節）；殘鎖由領導確認 PID 不在後清。派第二個工人前查可用記憶體 ≥ 4 GB，不足就 L1、L2 依序跑。codex 行程設 BelowNormal。全程 headless，不取 resources 的桌面／編輯器鎖。

## 步驟 / 驗證

1. **L0**（[交接書](../../dispatch/handoffs/done/L0-foundation.md)）。驗證：其 8 條驗收；結果檔 `2026-12-08-prototype-L0-results.md` 第 1–6 節寫齊。重導向失敗 → 照 env 退路，向使用者要決定，**L1、L2 等回覆才動工**（兩者都會跑 Godot）。
2. **改交接書**：依 L0 結果檔第 3 節把 L1、L2 範本的 GOAL 區與 stdin 寫法定案；第 6 節有契約偏離就同步改契約檔。驗證：兩份範本裡沒有 `<<GOAL 區` 字樣。
3. **啟動 L1 階段 a 與 L2**（範本在各交接書），在 dispatch 現役表填上線時間。監看三訊號：`*-report.md` 出現、行程消失、log 停滯。驗證：各自的驗收逐條對證據。
4. **L1 階段 b**：a 收線（領導以 justty32 commit `L1a: …`）後才啟動。驗證：L1 全部 5 條。
5. **收 L1、L2**：逐條核驗收 → `git add` 只加該線清單內的檔 → commit（作者 justty32，不 push）→ 交接書移 `handoffs/done/` 附證據 → 現役表移到歷史。
6. **L3**（[交接書](../../dispatch/handoffs/done/L3-integration.md)）。驗證：其 10 條驗收。
7. **交付使用者**：頂層把 7 張整合快照路徑與 WAIT_USER 目視清單交給使用者；目視回饋回來前 spec／plan 不封存（STRUCTURE：動工完成且驗收後才移 `archive/`）。

## compact／收線間隙

- 領導：步驟 1 結束後、步驟 6 開始前各 compact 一次；壓縮前把續行點（目前步驟、現役線、log 路徑）寫進 `wf/SESSION-LOG.md` 一行。
- 工人：一段任務一次 codex 執行（`--ephemeral`），不在同一 session 接續；L1 a／b 是兩次獨立執行，交接靠檔案與 `L1-report.md`，不靠對話。
- 卡住 > 10 分鐘或反覆跑測試 → 停掉行程、縮小範圍重派。

## 整體完成條件

- L3 驗收 10 條全 PASS；`git log` 有 L0、L1a、L1b、L2、L3 commit，作者皆 justty32，無 remote。
- `handoffs/` 頂層只剩 README（四份交接書都在 `done/`），dispatch 現役表為空。
- WAIT_USER 有目視 8 項與待決事項。

## 風險與退路

| 風險 | 退路 |
|------|------|
| APPDATA 重導向無效 | env 退路：試 `._sc_`（先確認 mecha-srpg 編輯器沒用本 repo 的 exe）→ 仍無效就把被寫路徑交使用者決定；期間 Godot 只跑 `dev/verify.ps1`，不刪 repo 外任何檔 |
| codex goal 在 exec 設不起來 | 不硬用 codex（使用者要求一定設 goal），改 sonnet 子 agent |
| astra／codex 不可用 | 換 6.2／6.1 astra；都不行 → sonnet 子 agent |
| 沙箱擋 Godot | L1 不繞路，回 BLOCKED；領導代跑 `dev/verify.ps1 -Scope sim` 把 log 交回 |
| `~/.codex` 殘餘寫入使用者不接受 | L1、L2 全改 sonnet 子 agent |
| SVG→PNG 或 `<text>` 在 headless 不可用 | L0 驗 A／B 項；PNG 不行就只看 SVG（領導用讀圖工具），文字不行就線段字或只留 SVG |
| codex 不能看圖 | L2 只出 1 輪圖，領導看圖後把意見交下一輪 |
| 跨線接縫錯到 L3 才爆 | L3 寫入權轉移＋驗證上限 5 次；超過停下回報 |
| L1 吃不下 | 已切 a／b；a 仍過大 → 把 T5（避讓）移到 b |
| gpt 系愛加測試、愛重跑 | 交接書寫死條數與重跑上限；監看時發現就停掉重派 |

## 對 spec 的更動與補洞

1. **git**：spec 說 L3 做 git init 且要先問授權；使用者已授權 → **L0 做 git init（main）與首次 commit**，各線收線由領導 commit。工人不 commit。
2. **codex 輸出**：spec 寫 `.local/codex/<線名>/`；改照使用者：`.local/codex/<線名>.log`、`<線名>-report.md`（L1 分階段加 `-a`／`-b`）。回報改「終局報告區塊」，不用 inbox、不寫 ROSTER。
3. **模型**：L2 由「較謹慎的模型」定為 astra（使用者指示）；L1 也用 astra。
4. **補洞**（全在契約檔）：order Dictionary 格式、sim 公開欄位補 `grid.w/h/can_place/cell_of` 與時鐘 API、案例檔介面、`verify.gd` 的 scope 與 SKIP 語意（L1 驗證不載入 L2 半成品）、view↔main 接縫、選配拆檔名、`.gd.uid` 歸屬、佔位數值與測試場景。
5. **L0 的 verify.ps1** 在沒有案例時必然紅（破壞跑不會失敗）——當作「檢查能變紅」的證明；第一次綠在 L1 階段 a。
6. **需要使用者決定**的事不由 L0 寫 WAIT_USER（保留給 L3 的清單），L0 寫進結果檔並由領導當場轉問。
7. **快照（使用者追加：「只能headless，看看要不要先畫圖看圖，畫完再拿去headless測試」）**：view spec 的 `_draw` 直畫改為「圖元清單＋`_draw`／SVG 兩後端」，新增 4 檔歸 L2、7 張固定快照、看圖上限 3 輪；原「L2 不跑 Godot」改為 L2 可跑 `dev/snapshot.ps1` 與 `dev/verify.ps1 -Scope view`，靠行程鎖不與 L1 同跑；`verify.gd` 加 `--scope=view`（無破壞跑）；L0 多驗 `save_png`、SVG 文字、codex 看圖三項。細節見[快照附錄](2026-12-08-prototype-plan-snapshot.md)。

## 其他判斷

- 需求書 `specs/2026-12-08-prototype-brief.md` 第 38–45 行：屬給人讀的一次性 spec，依 STRUCTURE「本質不可分的 spec 可超標保留」**不動**；`research/` 與本計畫附錄同理，完成後一起封存。
- wf-lint 的 `python3` 誤判記在 `wf/workflows/common/gotchas.md`；L3 改用 `python` 直接跑檢查。

## 需要使用者決定（都不擋 L0）

1. APPDATA 重導向若失敗：可接受哪些 repo 外寫入。
2. `~/.codex` 的殘餘變動（L0 量測後列檔名）可否接受；不接受 → 全改 sonnet。
3. lanes spec「仍需使用者決定」1–5 與需求書第 6 節：試玩後再定，已照預設做。
