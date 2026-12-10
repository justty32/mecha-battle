# wait-user／planning — 玩法設計決定（只列 open）

[WAIT_USER](../WAIT_USER.md)

已照預設動工、等使用者定案的玩法設計題；條目格式同 [WAIT_USER](../WAIT_USER.md)，做完即刪。

小隊單位（2026-12-10）已照預設做完第一版，下列 4 題待定；未答前照預設，契約見 [小隊契約](../workflows/planning/plans/2026-12-10-squads-plan-contracts.md)。

- [planning] U1 預設場景要不要改成多台小隊：預設不改（多台小隊只在 `dev\play-squads.cmd`）；改的話 1800 tick 軌跡會變，要你解除「基準不得重錄」才能重錄 → 你選「改」我就改預設場景並重錄基準、記 decisions
- [planning] U2 能不能只選小隊裡的單一台：預設一律選整隊；另一選項是 Alt＋點選只選一台（約多 10 行，單台下令後會脫離隊形）→ 你選了我照做
- [planning] U3 敵 AI 與戰鬥要不要小隊化：預設不做（逐機甲）；做的話敵方一隊一筆移動、可「攻擊敵小隊」並自動換同隊下一台，約再一條線 → 你選做就排 S4
- [planning] U4 被打散的成員要不要自動歸隊、成員是否強制同層：預設都不做（重下移動即重整）；做的話要先拆 `movement.gd`（已 273 行）→ 你選做就併入 S4
