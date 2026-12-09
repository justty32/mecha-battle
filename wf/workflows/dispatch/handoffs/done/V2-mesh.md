# 任務：3D 部件網格與材質快取＋T11（voxel 選配）

> 共同規矩見 [handoffs/README](README.md)（本交接書的一部分）。工人：codex `gpt-6-astra`（不可用依序換 `gpt-6.2-astra`、`gpt-6.1-astra`；codex 完全不能用才改 sonnet 子 agent）。實作領導代跑所有 Godot 指令。前置：V0 已 commit。與 V1 同時跑。

## 背景與唯一目標

佔位美術採「組件化拼裝」：每台機體由 `data/mech_parts.gd` 的部件清單拼成，全用內建基本形狀，網格與材質依鍵快取共用。唯一目標：**寫完 `materials3d`、`mech_builder`（＋選配 `voxel_mesh`）與 T11，`dev/verify.ps1 -Scope view3d` 回 `VERIFY OK (view3d)` 且 T11 為 PASS**。

第一步必讀（只讀這些）：`AGENTS.md`、`wf/WORKFLOWS.md`、`wf/STRUCTURE.md`、`wf/workflows/common/conventions.md`、`wf/workflows/common/code-map.md`、[handoffs/README](README.md)、本檔、[契約附檔](../../planning/plans/2026-12-08-view3d-plan-contracts.md) 第 1–3、5 節、spec 的 [art](../../planning/specs/2026-12-08-view3d-art.md)、[verify](../../planning/specs/2026-12-08-view3d-verify.md) 的 T11 與「待驗證」第 3 項；實檔（唯讀）`game/data/mech_parts.gd`、`game/data/defs3d.gd`、`game/data/defs.gd`、`game/tests/verify.gd`、`game/tests/cases_view.gd`（案例檔寫法範本）。

## 寫死的取捨

1. 只用 BoxMesh、CylinderMesh、PrismMesh、TorusMesh、PlaneMesh 與程式生成的 ArrayMesh；不放任何模型、貼圖、字型檔。
2. 簽名照契約第 5 節。`build()` 根節點縮放 `(radius, height, radius)`，本地 +X＝前方，武器依 `mount_order` 順序掛，掛點不足就不顯示多的。
3. `summary()` 是純資料計算（不建節點），T11 只用它。
4. 材質屬性（關閉深度測試、不受光、半透明、繪製優先序）**是待驗證項**：照你對 Godot 4 StandardMaterial3D 的理解寫，寫不確定的屬性名列在 NOTES，不要自己找方法驗證。
5. `voxel_mesh.gd` 選配：時間或回合不夠就不做，T11 的 voxel 子項跟著省略；做了就以 `mech_parts.gd` 的 `voxel_sample` 為例，頂點數＝外露面數 × 4 寫死在 T11。
6. 常數名用 `Mats`、`Builder`、`Vox`、`D3`、`Parts`，不可與內建型別同名；不在 `_init` 做事。`cases_mesh3d.gd` 不 preload `res://sim/`。

## 工作

1. 寫 `materials3d` → `mech_builder` →（選配）`voxel_mesh` → `tests/cases_mesh3d.gd`。寫完逐檔自查。
2. 寫完即結束本次執行，報告寫「請求代跑 view3d 驗證」。**你起不了 shell，不跑任何指令**；可用 node_repl 讀檔。
3. 領導代跑 `pwsh -NoProfile -File dev/verify.ps1 -Scope view3d`（與 V1 共用 Godot 鎖，排隊），以 `codex exec resume` 交回；**驗證回合 ≤ 3**，用盡仍紅 → BLOCKED。若紅的原因是 V1 的檔（T1 載入失敗或 T9／T10），不算你的回合，領導等 V1 修好再跑。
4. 變紅證明：T11 改壞一個常數看到 FAIL 再改回（算在 3 回合內），寫進 NOTES。
5. `mech_parts.gd` 的資料若讓 T11 無法成立（例如部件超出正規化範圍），**不要改資料檔**，在報告寫明哪一筆、建議值，STATUS 用 NEEDS-USER 以外的 BLOCKED，由領導改。

## 硬性限制

- **可寫檔案（列舉，共 3＋1 選配）**：`/game/view3d/materials3d.gd`、`/game/view3d/mech_builder.gd`、`/game/tests/cases_mesh3d.gd`；選配 `/game/view3d/voxel_mesh.gd`；上列檔的 `.gd.uid`；`.local/tmp/V2/`；`.local/codex/V2-report.md`。
- **禁區**：其他一切，特別是 `game/view3d/` 的其他檔（V1、V3 的）、`game/data/`（含 `mech_parts.gd`）、`game/view/`、`game/sim/`、`game/app/`、`game/tests/verify.gd`、`dev/`、`wf/`、`AGENTS.md`。
- 不另加測試、不寫自我檢查腳本、不跑 Godot。

## 交付

| 產物 | 路徑 |
|------|------|
| 網格／材質＋案例 | `game/view3d/materials3d.gd`、`mech_builder.gd`、（選配）`voxel_mesh.gd`、`game/tests/cases_mesh3d.gd` |
| 終局報告 | `.local/codex/V2-report.md` |

## 驗收（就這 5 條）

1. 3 個必要檔都在（選配有無寫明），每檔 ≤ 300 行。
2. `Select-String -Path game/view3d/materials3d.gd,game/view3d/mech_builder.gd,game/tests/cases_mesh3d.gd -CaseSensitive -Pattern 'res://sim/|class_name|\.(png|jpg|glb|gltf|obj|tres|res)"|load\("res://assets'` 無輸出（選配檔同查）。
3. 最後一次 `dev/verify.ps1 -Scope view3d` 末行 `VERIFY OK (view3d)`，log 有 `PASS T11`。
4. 終局報告 NOTES 寫明：T11 改壞哪個常數與 FAIL 行；不確定的材質屬性名清單；voxel 做了沒。
5. `git status --short -- game/data game/view game/sim game/app game/tests/verify.gd dev wf AGENTS.md` 無輸出。

**就這 5 條**，不做其他驗證。

## codex 啟動（沿用 2026-12-08 定案，實作領導用）

- 同 [V1](V1-camera.md) 末段，線名換 `V2`（prompt `.local/codex/V2-prompt.md`、輸出 `.local/codex/V2-last.md`）。兩個 codex 行程可同時在；Godot 一次一個。
- 總回合（含首跑）≤ 4。

## 完成證據（2026-12-09 收線，實作領導核）

- 工人：codex `gpt-6-astra`，thread `01a25842-93b1-72f1-a59f-386ba3f7d02d`（首跑＋2 次 `exec resume`，總回合 3／4）；首跑約 2 分鐘寫完 3 檔，goal 有效、未空轉、未越界、未加碼測試。
- 領導代跑 view3d 驗證 3／3 回合（與 V1 同一次跑）。
1. PASS — 必要 3 檔都在：materials3d 109、mech_builder 125、cases_mesh3d 43 行；選配 `voxel_mesh.gd` **未做**（`game/data/mech_parts.gd` 沒有 `voxel_sample` 鍵，契約第 3 節說 V0 會放但實際沒放），T11 voxel 子項省略。
2. PASS — 指定 `Select-String`（`res://sim/|class_name|\.(png|jpg|glb|gltf|obj|tres|res)"|load\("res://assets`）無輸出。
3. PASS — 回合 3 `dev/verify.ps1 -Scope view3d`：`PASS T11 機體網格`、末行 `VERIFY OK (view3d)`，0 個 `SCRIPT ERROR`；log 存 `.local/tmp/V2/verify-final.log`。
4. PASS — 回合 2 把 `EXPECTED_BASE_Y` 改 0.25：`FAIL T11 機體網格: light base y: got 0.0, expected 0.25`、`VERIFY FAIL: 正常跑 exit=3`（`.local/tmp/V2/verify-redproof.log`）；已還原。不確定的材質屬性名：`albedo_color`、`shading_mode`、`transparency`、`no_depth_test`、`render_priority`（及 `SHADING_MODE_UNSHADED`／`TRANSPARENCY_ALPHA`／`RENDER_PRIORITY_MIN/MAX`）——T1 載入成功，代表至少列舉常數存在；屬性實際效果待 V3 冒煙。報告 `.local/codex/V2-report.md`。
5. PASS — 同 V1 第 5 條，禁區只有領導改的 `wf/` 兩檔。

註（給 V3）：`build()` 與 `material()`／`mesh()` 未被任何測試實際執行過（T11 只驗 `summary()`），V3 冒煙是第一次跑到；`material()` 的 `alpha` 選項可傳布林（開透明）或數值（乘上原色 alpha）；快取的網格／材質要當唯讀共用；`summary()` 的 `aabb`／`body_aabb` 含底座前緣三角柱，`parts` 只計資料部件。
