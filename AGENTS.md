# mecha-battle — AI agent 專案備忘

mecha-battle = **用 Godot 4.7.2（GDScript）製作的 2D 即時戰略遊戲（可暫停）：3D 呈現（3D 視圖為預設；2D 正方格斜俯視保留為除錯視圖，軸對齊、可調仰角）；方格只用於擺放建築等物件與判定位置，機甲以連續座標自由移動，一堆機甲在地圖上作戰；類似超級機器人大戰但為即時制，類似英雄連、戰鎚 40k 靈魂風暴；佔位圖＝程式繪製的幾何**。本檔是最頂層路由器，只指向下一層；細節不寫這裡（分層原則見 [STRUCTURE.md](wf/STRUCTURE.md)）。

## 開場與入口

- 每個 session 先跑 `grep -c '^- \[' wf/SESSION-LOG.md wf/WAIT_USER.md`：非 0 才開 [SESSION-LOG.md](wf/SESSION-LOG.md)（進度）/ [WAIT_USER.md](wf/WAIT_USER.md)（等使用者）。
- **碰原始碼前**：慣例與 code map → [workflows/common/conventions.md](wf/workflows/common/conventions.md)、[workflows/common/code-map.md](wf/workflows/common/code-map.md)；環境與指令 → [workflows/dev-env.md](wf/workflows/dev-env.md)。
- 開場也 `ls inbox/*.md`：有信就先讀（信件軸，見 [workflows/inbox/](wf/workflows/inbox/README.md)）。
- 要開 agent 團隊、決定各層派哪級模型 → 先看 [workflows/team-model.md](wf/workflows/team-model.md)。
<!-- wf-insert:AGENTS -->
- **要你動手做事** → [WORKFLOWS.md](wf/WORKFLOWS.md) 依意圖派發，再讀該工作流入口檔。
- **想看專案結構** → [INDEX.md](wf/INDEX.md)。
- 世界觀（取名、做內容前先讀）→ [world/](wf/world/README.md)。
- 使用者偏好與邊界 → [workflows/common/user.md](wf/workflows/common/user.md)。

## 鐵律（always-on，隨時適用）

1. 重構 / 整理**不改原意**：開發＝行為不變且驗證綠燈（Windows `pwsh -NoProfile -File dev/verify.ps1`、Linux `bash dev/verify.sh`，見 [testing](wf/workflows/testing.md)）；非開發＝原意不變，照 `Done when:` 驗收。
2. **不可逆或對外的動作**（push、刪除、對外送出、動 DB）要有**授權來源**：使用者當場確認，或他親自登記在清單裡（routines / schedule）。都沒有就先問。
3. **條列走資料檔、導航留 md**：給 AI 消化的表／清單 >1 KB 存 `.json`／`.csv`（契約 `wf-table/1`，見 [data-files](wf/workflows/common/data-files.md)），用 `wf/tools/tabledb.py` 讀寫、不整份讀進 context；給人點的導航連結留 md。
4. **具體流程**在各工作流入口檔，不在頂層。

<!-- wf-kernel v0.6 (2026-09-02) -->
