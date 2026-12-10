extends RefCounted
## 所有佔位數值（只求能跑，不做平衡）。鍵名是跨線契約，改名前先對齊各線。
## 時間類數值單位為秒，sim 內換成 tick：round(秒 × tick_hz)。
## 座標單位＝格；距離、半徑、射程皆以格計。


static func data() -> Dictionary:
	return {
		"tick_hz": 30,
		"max_ticks_per_frame": 5,
		"speeds": [0.5, 1.0, 2.0],
		"map_size": Vector2i(48, 32),
		"frames": {
			"light": {"speed": 3.0, "hp": 100, "radius": 0.30, "height": 1.5, "weapons": ["rifle", "melee"]},
			"medium": {"speed": 2.2, "hp": 160, "radius": 0.38, "height": 1.8, "weapons": ["rifle", "cannon"]},
			"heavy": {"speed": 1.5, "hp": 240, "radius": 0.45, "height": 2.2, "weapons": ["cannon", "melee"]},
		},
		"weapons": {
			"rifle": {"range": 6.0, "min_range": 0.0, "cooldown": 0.5, "damage": 3},
			"cannon": {"range": 10.0, "min_range": 3.0, "cooldown": 2.5, "damage": 24},
			"melee": {"range": 1.2, "min_range": 0.0, "cooldown": 1.0, "damage": 12},
		},
		"buildings": {
			"block": {"size": Vector2i(2, 2), "solid": true, "blocks_fire": true, "cover": false, "height": 1.5},
			"cover": {"size": Vector2i(2, 1), "solid": true, "blocks_fire": false, "cover": true, "height": 0.4},
			"wall": {"size": Vector2i(1, 1), "solid": true, "blocks_fire": true, "cover": false, "height": 1.0},
		},
		"combat": {"cover_mult": 0.5, "cover_dist": 1.5, "chase_range": 8.0},
		"suppression": {"per_hit": 0.15, "decay_per_s": 0.2, "threshold": 0.5, "speed_mult": 0.5, "cd_mult": 1.5},
		"move": {
			"waypoint_reach": 0.2,
			"arrive_eps": 0.15,
			"arrive_occupied": 0.6,
			"slow_radius": 1.0,
			"sep_margin": 0.15,
			"push_mover": 0.7,
			"push_idle": 0.3,
			"stuck_s": 1.5,
			"stuck_dist": 0.1,
			"repath_s": 0.5,
			"repath_target_move": 1.0,
			"formation_spacing": 1.0,
			"squad_gap": 1.0,  # 小隊方塊之間額外空隙（格）
			"segment_sample": 0.25,
			"max_radius": 0.45,
		},
		"ai": {"think_s": 0.5},
		"points": {"capture_s": 5.0, "hold_win_s": 20.0},
		# z 軸分層：層數上限、升降秒數、跨層互射、升降中能否開火、可佔點的層。
		"layers": {"max_count": 4, "shift_s": 1.5, "cross_fire": true, "fire_while_shifting": false, "capture_layer": 0},
		"view": {
			"cell_px": 64,
			"theta_step": 5,
			"theta_min": 20,
			"theta_max": 90,
			"zoom_min": 0.25,
			"zoom_max": 3.0,
			"zoom_step": 1.1,
			"pan_px_per_s": 800,
			"tracer_s": 0.1,
			"snapshot_size": Vector2i(1280, 720),
			"ellipse_points": 24,
			"sort_bias": 0.001,
			"verify_eps": 0.001,
			"presets": [
				{"name": "tilt45", "mode": "tilt", "theta": 45},
				{"name": "tilt60", "mode": "tilt", "theta": 60},
				{"name": "tilt30", "mode": "tilt", "theta": 30},
				{"name": "square", "mode": "square", "ky": 1.0, "kz": 0.5},
			],
		},
	}
