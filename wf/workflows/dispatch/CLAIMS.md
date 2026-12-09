# CLAIMS — 領地登記（現役／保留／歷史）

[dispatch](README.md)｜[handoffs](handoffs/README.md)

由 [dispatch README](README.md) 拆出（2026-12-09，README 逼近 8 KB）。三張表是活狀態，隨每輪派線增減；登記與收線規則見 README「流程」第 2、6 步。

## 現役

| 線 | 可寫目錄 | 唯讀 / 禁區 | 上線時間 |
|----|---------|------------|---------|

## 保留給調度者，任何線都不得寫

| 目錄 | 理由 |
|------|------|
| `AGENTS.md`、`wf/`（SESSION-LOG、WAIT_USER、INDEX、code-map）| 多條線同時動會互相打架，收線時由調度者統一更新 |
| 本檔既有內容、交接書目錄 | 線只能追加自己那一格 |

## 歷史（收線後移來，附完成證據）

| 線 | 完成證據 | 收線時間 |
|----|---------|---------|
| L0 地基（15:15）| 8 PASS，[done/L0](handoffs/done/L0-foundation.md)；結果檔 [L0-results](../planning/plans/2026-12-08-prototype-L0-results.md) | 2026-12-08 15:40 |
| L1 模擬（15:34，codex）| 5 PASS，[done/L1](handoffs/done/L1-sim.md) | 2026-12-08 16:00 |
| L2 呈現（15:34，codex）| 6 PASS，[done/L2](handoffs/done/L2-view.md) | 2026-12-08 15:52 |
| L3 整合 | commit `8612aed`、`44c0e54`，VERIFY OK | 2026-12-08 |
| V0 3D 地基（上線 16:24）| 6 條 PASS，見 [done/V0](handoffs/done/V0-foundation.md) | 2026-12-08 16:31 |
| V1 3D 鏡頭（12-09 08:45，codex）| 5 PASS，[done/V1](handoffs/done/V1-camera.md) | 2026-12-09 |
| V2 3D 網格（12-09 08:45，codex）| 5 PASS，[done/V2](handoffs/done/V2-mesh.md) | 2026-12-09 |
| V3 3D 整合（12-09 08:56，codex＋領導）| 7 PASS＋1 偏離（未推送），[done/V3](handoffs/done/V3-integration.md) | 2026-12-09 |
| Z0 z 軸地基（12-09 10:14，領導）| 6 PASS，基準 `.local/tmp/Z0/trace-before.txt`，[done/Z0](handoffs/done/Z0-foundation.md) | 2026-12-09 10:20 |
| Z1 分層模擬（12-09 10:20，codex）| 8 PASS，軌跡 `True`，[done/Z1](handoffs/done/Z1-sim.md) | 2026-12-09 10:30 |
| Z2 分層 2D＋下令（12-09 10:20，codex）| 6 PASS，快照 7 張同 hash，[done/Z2](handoffs/done/Z2-view2d.md) | 2026-12-09 10:33 |
| Z3 分層 3D（12-09 10:22，codex）| 5 PASS，[done/Z3](handoffs/done/Z3-view3d.md) | 2026-12-09 10:35 |
| Z4 z 軸整合（12-09 10:32，codex＋領導）| 6 PASS，軌跡 `True`、快照 7 張同 hash、冒煙 5 次 OK，[done/Z4](handoffs/done/Z4-integration.md) | 2026-12-09 10:37 |
| P1 待補小項（12-09 10:44，codex＋領導）| VERIFY OK、軌跡 `True`、sea／space 冒煙 OK、試作 4–5 跑完，[done/P1](handoffs/done/P1-small-items.md) | 2026-12-09 10:50 |
| Z5 邊走邊升降＋3D 點選本體（12-09 11:00，codex astra ×2＋領導）| VERIFY OK、變紅證明、軌跡 `True`、sea／space 冒煙 OK，[done/Z5](handoffs/done/Z5-walk-shift.md) | 2026-12-09 |
