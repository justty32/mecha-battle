# P1 待補小項（已收線）

[handoffs](../README.md)｜[CLAIMS](../../CLAIMS.md)

上一輪 SESSION-LOG 續行點留下的待補小項，一條 opus 領導線收掉。程式由 codex 寫（P1-a gpt-6-sol：`hud.gd`、`mech_parts.gd`；P1-b gpt-6-astra：試作腳本），領導代跑驗證、改 wf 文件、commit。prompt 與報告在 `.local/codex/P1-*`、`.local/tmp/trials/codex/P1-b-report.md`（不進 git）。

## 範圍與結果

1. **3D HUD 補 Q／E**：`keymap.gd` 綁 Q→`rot_left`、E→`rot_right`，`input3d.gd` 按住時 `rotate_yaw`；`hud.gd` 3D 分支說明行改為 `Q/E ROTATE HOME RESET`，2D 分支不動。
2. **voxel 範例資料**：契約（view3d plan-contracts 第 39 行）定義 `"voxel_sample"` 頂層鍵、格式照 view3d art spec；照 spec 範例補純資料（5 體素、外露 20 面）。`mech_builder.gd` 不吃 voxel、`voxel_mesh.gd`（選配）未做，所以目前無消費者。
3. **輪子試作 4–5**：`.local/tmp/trials/proj/trials/t4_multimesh.gd`、`t5_anim.gd`，結論進 [08 結果](../../../planning/research/08-wheel-trials.md)。
4. **z 軸啟動檔冒煙**：兩檔即 `dev/godot.ps1 --path <dev>\..\game -- --scenario=space|sea`。以同樣 `--path` 寫法 headless 加 `--smoke-frames=120` 各跑一次（sea 3D 先前沒冒煙過；space 3D 已有 Z4 等價冒煙，仍順手跑）。
5. **wf 文件**：推送措辭對齊 user.md（TEMPLATE.handoff、driving-cli-agents）；兩份舊 spec 加 autoload 解禁註記；roadmap、research README 更新。

## 完成證據（領導逐條核）

1. `pwsh -NoProfile -File dev/verify.ps1` → `.local/tmp/P1/verify-r1.log` 末行 `VERIFY OK`，T1–T15 全 PASS（T1 載入 49／缺 0／未建 0），破壞跑 exit=7，`SCRIPT ERROR` 0 筆。
2. 基準軌跡 `.local/tmp/P1/trace.txt` 末行 `TRACE OK ticks=1800`，與 `.local/tmp/Z0/trace-before.txt` hash 比較 `True`。
3. 冒煙 `.local/tmp/P1/smoke-sea3d.log`：`SMOKE OK view=3d units=12 nodes=12 buildings=28 building_nodes=28 tick=28 scenario=sea layers=2`；`smoke-space3d.log` 同式 `scenario=space layers=2`；兩檔 exit 0、`SCRIPT ERROR`／`ERROR:` 0 筆。
4. 試作 `.local/tmp/trials/results/t4_multimesh-run1.log`、`t5_anim-run1.log`、`t5_anim-run2.log`：exit 0；t5 `seek_ok=true`、`advance_ok=true`，兩次 `rot_hash` 相同；t4 `readback_ok=false`、`buffer_size=0`（dummy 渲染器不保留資料，屬結論不屬失敗）。
5. wf-lint `--strict .`（以真 python 跑）：`TOTAL broken=0 residue=0 oversize=0 biglist=0 querycmd=0 local=0`。
