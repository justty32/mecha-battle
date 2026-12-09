# handoffs — 原型動工的現役交接書（共同規矩）

[dispatch](../README.md)｜[planning](../../planning.md)

本目錄＝現役交接書；收線後移 `done/`（附證據）。**本檔（含它抽出的 [hard-limits.json](hard-limits.json)）是每份交接書的一部分**：工人讀「本檔＋hard-limits.json＋自己那份交接書＋交接書指到的 spec／附錄」即可開工，其他 wf 文件不必讀。

| 線 | 交接書 | 誰做 |
|----|--------|------|
| L0 地基 | [done/L0-foundation.md](done/L0-foundation.md)（已收線）| 實作領導親自 |
| L1 模擬 | [done/L1-sim.md](done/L1-sim.md)（已收線）| codex gpt-6-astra |
| L2 呈現 | [done/L2-view.md](done/L2-view.md)（已收線）| codex gpt-6-astra |
| L3 整合 | [done/L3-integration.md](done/L3-integration.md)（已收線）| 實作領導親自 |
| V0 3D 共用地基 | [done/V0-foundation.md](done/V0-foundation.md)（已收線）| 實作領導親自 |
| V1 3D 鏡頭／點選 | [done/V1-camera.md](done/V1-camera.md)（已收線）| codex |
| V2 3D 網格 | [done/V2-mesh.md](done/V2-mesh.md)（已收線）| codex |
| V3 3D 整合 | [done/V3-integration.md](done/V3-integration.md)（已收線）| codex＋實作領導 |
| Z0 z 軸地基 | [done/Z0-foundation.md](done/Z0-foundation.md)（已收線）| opus 實作領導（分工更正前已寫完並驗證，未重做）|
| Z1 分層模擬 | [done/Z1-sim.md](done/Z1-sim.md)（已收線）| codex gpt-6-astra（領導代跑驗證與 R1–R3）|
| Z2 分層 2D＋下令 | [done/Z2-view2d.md](done/Z2-view2d.md)（已收線）| codex gpt-6-astra（領導代跑驗證與快照）|
| Z3 分層 3D | [done/Z3-view3d.md](done/Z3-view3d.md)（已收線）| codex gpt-6-astra（領導代跑驗證與冒煙）|
| Z4 z 軸整合 | [done/Z4-integration.md](done/Z4-integration.md)（已收線）| codex gpt-6-astra（3 檔一回合）；領導代跑驗證、文件、commit |
| P1 待補小項 | [done/P1-small-items.md](done/P1-small-items.md)（已收線）| codex gpt-6-sol／astra；領導代跑驗證、文件、commit |
| Z5 邊走邊升降＋3D 點選本體 | [done/Z5-walk-shift.md](done/Z5-walk-shift.md)（已收線）| codex gpt-6-astra ×2（檔案不重疊）；領導代跑驗證、文件、commit |

## 第一步（每條線都一樣）

動手前通讀專案規矩，最少這幾份（repo 根相對路徑）：`AGENTS.md` → `wf/WORKFLOWS.md` → 本檔 → 自己的交接書 → `wf/workflows/testing.md` 的「綠燈不等於有檢查」段 → `wf/workflows/dispatch/lessons.md` 第 4 條。L0、L3 另讀 `wf/STRUCTURE.md` 與 `wf/workflows/resources.md`。

## 使用者的硬限制（權威，任何交接書都不能放寬）

九條已抽到 [hard-limits.json](hard-limits.json)（9 列）。欄位：`n`＝原編號、`text`＝條目原文（巢狀子項與續行原樣併在同一列），依原順序。

## 兩道 gate（任一觸發就停，回報 BLOCKED）

- **件數 gate**：需要寫交接書「可寫檔案」清單以外的任何檔。
- **容量 gate**：某檔超過 300 行且選配拆檔也放不下；或驗證跑到上限次數仍紅；或卡住超過 10 分鐘沒進展。

## 終局報告（必做；格式固定）

結束時（不論成敗）**最後輸出**下面這段；codex 工人另把同一段寫到 `.local/codex/<線名>-report.md`（這是它唯一可寫的 `.local/codex/` 檔）。不用 inbox 腳本、不寫 ROSTER。

```
=== FINAL REPORT <線名>[-<階段>] ===
STATUS: DONE | BLOCKED | NEEDS-USER | FAILED
SUMMARY: <一句自足的結論，不可只寫「完成」>
FILES CHANGED:
- <repo 相對路徑>（新增／修改）
ACCEPTANCE:
1. PASS|FAIL — <證據：跑了哪個指令＋關鍵輸出一行，或 log 路徑＋行號>
2. …（條數與交接書驗收段一致）
NOTES: <偏離契約處、需要的新欄位、給 L3 的待對齊事項；沒有寫「無」>
=== END ===
```

STATUS 語意：`DONE`＝驗收全 PASS；`BLOCKED`＝觸發 gate 或缺前置；`NEEDS-USER`＝要使用者決定；`FAILED`＝做了但驗收沒過。**證據要對得上**：收線時實作領導逐條核，不看自我宣告。

## 權重

實作領導的指示 > 交接書 > [跨線契約](../../planning/plans/2026-12-08-prototype-plan-contracts.md) > spec。交接書內寫死「以 X 為準」處照寫死的做。z 軸線（Z0–Z5）的跨線契約另以 [zaxis 契約](../../planning/plans/2026-12-09-zaxis-plan-contracts.md) 為準。
