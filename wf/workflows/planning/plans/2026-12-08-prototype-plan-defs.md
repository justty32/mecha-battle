# 原型動工：佔位數值與測試場景（plan 附錄）

[plan](2026-12-08-prototype-plan.md)｜[契約](2026-12-08-prototype-plan-contracts.md)｜[scope spec](../specs/2026-12-08-prototype-architecture-scope.md)

給 L0 寫 `game/data/` 三檔用。**數字只求能跑**（目標：中型對中型約 10–20 秒分勝負），不做平衡；L0 可微調數字，但鍵名一經 commit 就是契約。時間類數值的單位是秒，sim 內換成 tick（`round(秒 × tick_hz)`）。

## defs.gd — `static func data() -> Dictionary`

```
tick_hz = 30            max_ticks_per_frame = 5      speeds = [0.5, 1.0, 2.0]
map_size = Vector2i(48, 32)
frames = {
  light:  {speed 3.0, hp 100, radius 0.30, height 0.6, weapons ["rifle", "melee"]},
  medium: {speed 2.2, hp 160, radius 0.38, height 0.9, weapons ["rifle", "cannon"]},
  heavy:  {speed 1.5, hp 240, radius 0.45, height 1.2, weapons ["cannon", "melee"]} }
weapons = {
  rifle:  {range 6.0,  min_range 0.0, cooldown 0.5, damage 3},
  cannon: {range 10.0, min_range 3.0, cooldown 2.5, damage 24},
  melee:  {range 1.2,  min_range 0.0, cooldown 1.0, damage 12} }
buildings = {
  block: {size Vector2i(2,2), solid true, blocks_fire true,  cover false, height 1.5},
  cover: {size Vector2i(2,1), solid true, blocks_fire false, cover true,  height 0.4},
  wall:  {size Vector2i(1,1), solid true, blocks_fire true,  cover false, height 1.0} }
combat = {cover_mult 0.5, cover_dist 1.5, chase_range 8.0}
suppression = {per_hit 0.15, decay_per_s 0.2, threshold 0.5, speed_mult 0.5, cd_mult 1.5}
move = {waypoint_reach 0.2, arrive_eps 0.15, arrive_occupied 0.6, slow_radius 1.0,
        sep_margin 0.15, push_mover 0.7, push_idle 0.3, stuck_s 1.5, stuck_dist 0.1,
        repath_s 0.5, repath_target_move 1.0, formation_spacing 1.0, segment_sample 0.25,
        max_radius 0.45}
ai = {think_s 0.5}
points = {capture_s 5.0, hold_win_s 20.0}
view = {cell_px 64, theta_step 5, theta_min 20, theta_max 90,
        zoom_min 0.25, zoom_max 3.0, zoom_step 1.1, pan_px_per_s 800, tracer_s 0.1,
        snapshot_size Vector2i(1280, 720), ellipse_points 24,
        presets [{name "tilt45", mode "tilt", theta 45}, {name "tilt60", mode "tilt", theta 60},
                 {name "tilt30", mode "tilt", theta 30}, {name "square", mode "square", ky 1.0, kz 0.5}]}
```

`stuck_s 1.5`＝spec 的 45 tick；`repath_s 0.5`、`think_s 0.5`＝spec 的 15 tick。

## switches.gd — `data()` 每鍵 `{default, label, hotkey}`；`defaults()` 只回鍵 → 預設值

| 熱鍵 | 鍵 | 預設 | 備註 |
|------|----|------|------|
| 1 | `orders_while_paused` | true | |
| 2 | `fire_while_moving` | true | |
| 3 | `auto_chase` | false | 追擊距離＝`combat.chase_range` |
| 4 | `cover_enabled` | true | |
| 5 | `buildings_block_fire` | true | |
| 6 | `suppression_enabled` | false | |
| 7 | `win_mode` | `"annihilate"` | 另有 `values: ["annihilate", "points"]` |
| 8 | `enemy_mode` | `"advance"` | `values: ["advance", "hold", "player"]` |
| 9 | `auto_pause_on_contact` | false | |
| — | `friendly_push` | true | 無熱鍵，只在檔內改 |
| — | `interpolate` | true | 無熱鍵；呈現層用 `alpha()` 內插 |

## scenario.gd — `static func data() -> Dictionary`

`{units: [{team, kind, pos: Vector2}], buildings: [{kind, cell: Vector2i, team: -1}], points: [{pos: Vector2, radius: 2.0}]}`；id 依列出順序編。

- 玩家（team 0）：light (4.5,12.5)、light (4.5,20.5)、medium (6.5,14.5)、medium (6.5,18.5)、heavy (8.5,15.5)、heavy (8.5,17.5)。
- 敵方（team 1）：x 鏡射（`48 - x`）同機種：light (43.5,12.5)、light (43.5,20.5)、medium (41.5,14.5)、medium (41.5,18.5)、heavy (39.5,15.5)、heavy (39.5,17.5)。
- 建築：block 於 (16,10)、(16,20)、(30,10)、(30,20)；cover 於 (20,15)、(26,16)；wall 於 (12,8)、(12,9)、(12,10)、(35,22)、(35,23)、(35,24)。
- 據點：(24.0,8.0)、(24.0,16.0)、(24.0,24.0)，半徑 2.0。

L0 寫完要自查：出生點不在任何建築格內、建築互不重疊且都在界內（寫在 verify 以外的一次性檢查即可，不新增測試條目）。
