# 3D 呈現層：跨線契約與補缺（計畫附檔）

[計畫](2026-12-08-view3d-plan.md)｜[spec 主檔](../specs/2026-12-08-view3d-architecture.md)｜前一輪契約：[prototype contracts](2026-12-08-prototype-plan-contracts.md)

本檔與 spec 衝突以本檔為準。欄位名（`units`、`buildings`、`grid` 等）照前一輪契約第 4 節。

## 1. 共通規則

- 跨檔一律 `const X = preload("res://…")`；**常數名不可與內建型別同名**（上一輪 `Projection` 出事）：用 `Coords3`、`Rig`、`Pick3`、`Mats`、`Builder`、`Vox`、`D3`、`Parts`、`Envs`、`Cmds`。
- 純函式檔全用 `static func`；有狀態的 `cam_rig.gd` 是 RefCounted，**初始化用 `setup(...)`，不在 `_init` 收參數或做會出錯的事**（`_init` 出錯會掛住）。
- 單位、建築可以是 Object 或 Dictionary：純函式一律用 `u.get("x")` 讀（兩者都有 `get`），`alt` 用 `coords3d.unit_alt(u)`。
- 所有數值取自 `data/defs3d.gd`（0、1、0.5、2 除外）。

## 2. `game/data/defs3d.gd`（V0 寫，`static func data() -> Dictionary`）

```
camera: {fov: 35, pitch_min: 30, pitch_max: 89, dist_min: 8, dist_max: 60,
         zoom_step: 1.1, yaw_speed: 90, pitch_step: 5, pan_speed: 0.8,   # pan＝每秒 distance 的倍數
         order: ["persp55", "ortho55", "ortho-iso", "top"],
         presets: {persp55: {mode: "persp", yaw: 0, pitch: 55, distance: 28},
                   ortho55: {mode: "ortho", yaw: 0, pitch: 55, distance: 28},
                   "ortho-iso": {mode: "ortho", yaw: 45, pitch: 35, distance: 28},
                   top: {mode: "ortho", yaw: 0, pitch: 89, distance: 28}},
         near: 0.1, far: 400}
colors: {team: [<沿用 2D shapes.gd 的兩個 team_color 值>], dark_k: 0.55, light_k: 1.35,
         block: …, cover: …, wall: …, select: 白, dest: …, tracer: …, place_ok: 綠, place_bad: 紅,
         hp_bg: …, hp_fg: …, box: …}
pick: {drag_px: 6, fallback_k: 1.5}
facing_rate: 10.0          # lerp_angle 每秒係數
hp_bar: {w: 28, h: 4, dy: 6}
tracer_w: 0.05
alt_tick: 1.0              # 垂線刻度間距（格）
```

V0 把 2D `shapes.gd` 的陣營色值**複製**到 defs3d（2D 檔不改讀法，免得動快照）。

## 3. 其他資料檔（V0 寫）

- `mech_parts.gd`：格式照 [art](../specs/2026-12-08-view3d-art.md)；`frames` 鍵＝`light`、`medium`、`heavy`（與 `defs.gd` 相同）；每台 4–8 部件；`mount_order` 長度 ≥ 該機在 defs 的武器數（目前 2）；`weapons` 鍵＝`rifle`、`cannon`、`melee`。部件正規化座標須讓整體包圍盒底在 y=0、頂在 y=1、水平 |x|、|z| ≤ 1（T11 依賴）。voxel 範例另放 `"voxel_sample"` 頂層鍵（選配用）。
- `environments.gd`：只填 `ground`，鍵照 [scale](../specs/2026-12-08-view3d-scale.md)。

## 4. 純函式簽名（V1）

`view3d/coords3d.gd`：`to_world(p: Vector2, h := 0.0) -> Vector3`、`to_sim(v: Vector3) -> Vector2`、`yaw_of(facing: float) -> float`（＝`-facing`）、`unit_alt(u) -> float`、`unit_alt_at(u, alpha: float) -> float`（＝`lerpf(prev_alt, alt, alpha)`，z 軸 Z3 追加，見 [z 軸契約第 8 節](2026-12-09-zaxis-plan-contracts.md)）、`unit_pos(u, alpha: float) -> Vector2`（`prev_pos.lerp(pos, alpha)`）、`cell_center(c: Vector2i) -> Vector3`、`building_box(b, cfg) -> AABB`。

`view3d/cam_rig.gd`（RefCounted）：欄位 `focus: Vector2`、`yaw`、`pitch`、`distance`、`fov`、`mode`、`preset`、`map_size: Vector2`；方法 `setup(d3: Dictionary, map_size: Vector2) -> void`、`apply_preset(name: String)`、`cycle_preset() -> String`、`reset()`、`position() -> Vector3`、`transform() -> Transform3D`、`ortho_size() -> float`、`ray(screen: Vector2, viewport: Vector2) -> Dictionary`（`origin`、`dir` 已正規化）、`project(point: Vector3, viewport: Vector2) -> Dictionary`（`pos`、`visible`）、`pan(move: Vector2, dt: float)`、`zoom_at(steps: int, screen: Vector2, viewport: Vector2)`、`rotate_yaw(deg: float)`、`tilt(steps: int)`、`hud_lines() -> PackedStringArray`。

`view3d/pick3d.gd`：`ground(ray) -> {hit, pos}`、`unit_at(ray, units, alpha, d3) -> int`、`units_in_rect(rect: Rect2, units, rig, viewport, alpha) -> Array`、`building_at(ray, buildings, cfg, grid) -> int`、`cell_at(ray, grid) -> {hit, cell}`（內部呼叫 `grid.cell_of`；測試可傳只有 `cell_of` 的假物件）。

## 5. 網格（V2）

`view3d/materials3d.gd`：`mesh(def: Dictionary) -> Mesh`（依 `type`＋尺寸字串快取；`box`／`cyl`／`prism`／`torus`／`plane`；未知→方塊＋一次 `push_warning`）、`material(color: Color, opts := {}) -> StandardMaterial3D`（opts：`unshaded`、`alpha`、`no_depth`、`priority`；依鍵快取）、`clear_cache()`。

`view3d/mech_builder.gd`：`build(kind: String, weapon_kinds: Array, team: int, radius: float, height: float, parts: Dictionary, d3: Dictionary) -> Node3D`（根節點縮放 `(radius, height, radius)`，前方本地 +X，含底座前緣小三角柱）、`summary(kind, weapon_kinds, parts, radius, height) -> Dictionary`：`{parts: int, weapons: [{kind, mount}], aabb: AABB, body_aabb: AABB}`（`body_aabb` 不含武器，T11 驗半寬用它）。

`view3d/voxel_mesh.gd`（選配）：`build_arrays(def: Dictionary, colors: Dictionary) -> Array`。

## 6. `WorldView3D` 接縫（V3）

欄位與 2D `WorldView` 同名：`world`、`clock`、`main`、`proj`（cam_rig）、`selection`、`show_debug`、`show_occluded`（3D＝建築半透明）、`box_rect`、`placement`；方法 `push_events(events)`、`reset_world()`（清表）、`sync_now(alpha)`（對帳＋擺位，T12 直接呼叫）、`counts() -> {units, buildings}`。F2 在 3D＝`proj.cycle_preset()`。

## 7. 共用檔改動（V0）

- `view/commands.gd`：`is_controllable(world, main, unit) -> bool`、`controllable_ids(world, main, ids) -> Array`、`order_right(world, main, ids, target_id: int, ground: Vector2) -> void`（敵＝ATTACK，否則 MOVE；分組與 `orders_while_paused` 把關在此）、`next_build_kind(cfg, kind) -> String`、`place(world, main, kind, cell)`、`remove_at_cell(world, main, cell)`、`stop(world, main, ids)`。實際參數以 2D `input_controller.gd` 現有邏輯為準，可增不可漏；`.submit(` 在 `game/view*` 只出現在本檔。
- `view/keymap.gd`：加 `view_toggle`(F4)、`rot_left`(Q)、`rot_right`(E)、`cam_reset`(Home)、`alt_up`(PageUp)、`alt_down`(PageDown)；`help_lines()` 若已有就補文字。
- `view/projection.gd`：加 `hud_lines()`，輸出與現行 HUD 投影行**逐字相同**；`hud.gd` 改呼叫它。
- `tests/verify.gd`：Scope `view3d`＝T1＋T9–T12；`all`＝T1–T12。T1 另有 view3d 載入清單（下列 13 支）；**清單中尚未存在的檔計為「未建 k」不算失敗**，行尾印 `(載入 n／缺 m／未建 k)`。T9–T12 的案例檔不存在時印 `SKIP Tn 未建`（不算失敗）。T9、T10→`cases_view3d.gd`；T11→`cases_mesh3d.gd`；T12→`cases_scene3d.gd`。
- T1 view3d 清單：`data/defs3d.gd`、`data/mech_parts.gd`、`data/environments.gd`、`view/commands.gd`、`view3d/` 的 coords3d、cam_rig、pick3d、materials3d、mech_builder、world_view3d、env3d、ground3d、markers3d、overlay3d、input3d（voxel_mesh、unit_nodes 為選配：存在才載入）。
- `dev/verify.ps1`：ValidateSet 加 `view3d`，末行 `VERIFY OK (view3d)`。

## 8. 啟動參數與冒煙（V3）

- `main.gd`：`OS.get_cmdline_user_args()` 有 `--view=2d` 建 2D，否則 3D；F4 切換時帶 `selection.ids`。另認 `--smoke-frames=N`：跑 N 幀後印 `SMOKE OK view=<2d|3d> units=<n> nodes=<n>` 並 quit(0)；`--smoke-toggle` 在第 N/3、2N/3 幀各切一次 F4。
- 冒煙指令（領導跑）：`pwsh -NoProfile -File dev/godot.ps1 --headless -- --smoke-frames=120 --smoke-toggle`（參數形式以 `dev/godot.ps1` 現行用法為準）。

## 9. 文件改寫（V3，領導）

`conventions` 的「字面量放 `data/defs.gd`」改成「放 `game/data/`」；`code-map` 加 view3d；`testing` 驗證表加 T9–T12 與 `-Scope view3d`；`wait-user/visual.md` 換成 verify spec 的目視 8 項；前一輪契約補「3D 接縫」一節指到本檔第 6 節。
