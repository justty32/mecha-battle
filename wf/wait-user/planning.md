# wait-user／planning — 玩法設計決定（只列 open）

[WAIT_USER](../WAIT_USER.md)

已照預設動工、等使用者定案的玩法設計題；條目格式同 [WAIT_USER](../WAIT_USER.md)，做完即刪。

- [planning] z 軸分層 5 題（已照預設動工，使用者可改）：①層數層高，預設 2 層 `[0, 3]` 格（上層須 > 1.5 格才飛越建築）②跨層能否互射，預設可（層差 3 格時射程 6 的武器水平只剩 5.2 格；`cross_fire=false` 即只同層）③哪裡能升降，預設任意處（覺得建築對高層無阻擋意義就改限定升降點，多一條線）④升降方式與耗時，現行＝邊走邊升降（升降期間照常平移，見 [decisions](../workflows/decisions.md)）、每層 1.5 秒、升降中不能開火可被打（`shift_s`、`fire_while_shifting` 可改）⑤是否加 T13–T15 三個測試案例，預設加（完整驗證多跑 > 10 秒就減半 tick）→ 答了我改 `data/` 對應值或交接書
- [planning] 請決定單位粒度：單機（現行）或小隊 → 定了我改 scenario 與選取邏輯
- [planning] 請決定暫停中可否下令的預設（現行＝可，開關 1）→ 定了我改 `data/switches.gd` 預設
