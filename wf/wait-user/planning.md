# wait-user／planning — 玩法設計決定（只列 open）

[WAIT_USER](../WAIT_USER.md)

已照預設動工、等使用者定案的玩法設計題；條目格式同 [WAIT_USER](../WAIT_USER.md)，做完即刪。

小隊單位（2026-12-10）已照預設做完第一版，下列 4 題待定；未答前照預設，契約見 [小隊契約](../workflows/planning/plans/2026-12-10-squads-plan-contracts.md)。

- [planning] U1 預設場景要不要改成多台小隊：預設不改（多台小隊只在 `dev\play-squads.cmd`）；改的話 1800 tick 軌跡會變，要你解除「基準不得重錄」才能重錄 → 你選「改」我就改預設場景並重錄基準、記 decisions
- [planning] U2 能不能只選小隊裡的單一台：預設一律選整隊；另一選項是 Alt＋點選只選一台（約多 10 行，單台下令後會脫離隊形）→ 你選了我照做
- [planning] U3 敵 AI 與戰鬥要不要小隊化：預設不做（逐機甲）；做的話敵方一隊一筆移動、可「攻擊敵小隊」並自動換同隊下一台，約再一條線 → 你選做就排 S4
- [planning] U4 被打散的成員要不要自動歸隊、成員是否強制同層：預設都不做（重下移動即重整）；做的話要先拆 `movement.gd`（已 273 行）→ 你選做就併入 S4

世界觀與開放資料（2026-12-25），未答前照建議：

- [planning] W1 施法會不會慢慢引來星獸：建議會（逼人打得短）→ [40](../world/drafts/40-beasts.md)
- [planning] W2 有核機甲能不能在艦盾、城盾上撐開洞：建議能（奪船奪城靠它）→ [60](../world/drafts/60-cities.md)
- [planning] W3 玩家能不能做壞事（轟穹頂、殺降）：建議能，名聲與贖金會垮 → [14](../world/drafts/14-war-law.md)
- [planning] W4 大會戰先做一串小仗或一張大圖：建議先一串 → [15](../world/drafts/15-battle-scales.md)
- [planning] W5 第一個劇本：建議砥原（玄圭對鐵律，會裂國）→ [22](../world/drafts/22-fault-lines.md)
- [planning] W6 啟示錄級幾台：建議先以 600 台為目標，量過再加
- [planning] W7 巨獸與城市用同一套「巨體＋可單獨打爆的部位」：建議用，代價是一格一格走
- [planning] W8 分疆裂土先用劇情事件改世界狀態、暫不做大地圖：建議這樣
- [planning] W9 章節 02 §2「普通機甲僅是大型載具」要不要改原文：未答前原文不動、以你後來的話為準
