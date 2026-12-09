# Z5 邊走邊升降＋3D 點選本體（已收線）

[handoffs](../README.md)｜[CLAIMS](../../CLAIMS.md)｜[decisions](../../../decisions.md)

使用者目視回報 PageUp／PageDown「感覺都會延遲一段時間才開始運動」，選定**邊走邊升降**；途中調度者追加「3D 點選要點到單位本體」。一條 opus 領導線，程式由 codex `gpt-6-astra` 兩個工人並行寫（檔案不重疊），領導寫死改法、代跑驗證、改 wf 文件、commit。prompt 與報告在 `.local/codex/Z5-a-*`、`Z5-b-*`（不進 git）。

## 範圍與結果

1. **Z5-a 邊走邊升降**（`game/sim/movement.gd`、`orders.gd`、`layers.gd`、`game/tests/cases_layers.gd`）：升降中照常平移，碰撞與尋路用較低層（`path_of` 改 `mini(layer, layer_to)`）；上升立刻開始不停步；MOVE 帶較低層時每 tick 試降，條件＝目標層當下非實心**且**下層有路通往目的地（領導判斷，避免降在牆另一側被困），開始下降即在下層重新尋路；抵達仍不能降照舊停在原層。下令一律 `repath`，待上升時低層無路不清命令。LAYER 命令、不開火、`shift_ticks` 不變。
2. **Z5-b 3D 點選本體**（`game/view3d/pick3d.gd`、`game/tests/cases_view3d.gd`）：`unit_at` 包圍盒求交原本就用實際 3D 位置，問題在地面備援；備援圈改在單位自身高度的水平面判定（高度 0 時與舊式等價），點地面投影不再選到升空單位。框選原本就用腰部 3D 投影，未動。`input3d.gd` 未動。
3. **wf 文件**：z 軸 spec（architecture、sim、lanes、rules、view）與 plan-contracts 同步新規則；decisions 加一列。依調度者更正，`WAIT_USER.md`、`wait-user/visual.md` 未動。

## 完成證據（領導逐條核）

1. `pwsh -NoProfile -File dev/verify.ps1` → `.local/tmp/Z5/verify-r1.log` 末行 `VERIFY OK`，T1–T15 全 PASS（T1 載入 49／缺 0／未建 0），破壞跑 exit=7，`SCRIPT ERROR` 0 筆。
2. 變紅證明：四個程式檔暫換回 HEAD 版、新測試保留 → `.local/tmp/Z5/redproof.log`：`FAIL T10 3D 點選: ground projection selected airborne unit`、`FAIL T13 分層移動: 移動中下令下降，未抵達前高度未開始下降`；之後還原。
3. 基準軌跡 `.local/tmp/Z5/trace.txt` 末行 `TRACE OK ticks=1800`，與 `.local/tmp/Z0/trace-before.txt` hash 比較 `True`。
4. 冒煙 `.local/tmp/Z5/smoke-space-3d.log`：`SMOKE OK view=3d units=12 nodes=12 buildings=28 building_nodes=28 tick=28 scenario=space layers=2`；`smoke-sea-3d.log` 同式 `scenario=sea layers=2`；兩次 exit 0、`SCRIPT ERROR`／`ERROR:` 0 筆。
5. sim 純度指令 0 命中；六檔皆 ≤ 300 行（movement.gd 273）。wf-lint `--strict .`：`TOTAL broken=0 residue=0 oversize=0 biglist=0 querycmd=0 local=0`。
6. 工人：Z5-a、Z5-b 各首跑 1 回合即寫完（約 3 分鐘），goal 有效、未越界、未自跑測試，NOTES 皆「無」。
