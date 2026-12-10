extends RefCounted
## 3D 呈現層的數值（鏡頭、顏色、點選、HUD）；所有 3D 檔的數值都從這裡取。
## 陣營色複製自 2D shapes.gd 的 team_color（2D 不改讀法）。


static func data() -> Dictionary:
	return {
		"camera": {
			"fov": 35.0, "pitch_min": 30.0, "pitch_max": 89.0,
			"dist_min": 8.0, "dist_max": 60.0,
			"zoom_step": 1.1, "yaw_speed": 90.0, "pitch_step": 5.0,
			"pan_speed": 0.8,  # 每秒移動 distance 的倍數
			"order": ["persp55", "ortho55", "ortho-iso", "top"],
			"presets": {
				"persp55": {"mode": "persp", "yaw": 0.0, "pitch": 55.0, "distance": 28.0},
				"ortho55": {"mode": "ortho", "yaw": 0.0, "pitch": 55.0, "distance": 28.0},
				"ortho-iso": {"mode": "ortho", "yaw": 45.0, "pitch": 35.0, "distance": 28.0},
				"top": {"mode": "ortho", "yaw": 0.0, "pitch": 89.0, "distance": 28.0},
			},
			"near": 0.1, "far": 400.0,
		},
		"colors": {
			"team": [Color.DEEP_SKY_BLUE, Color.CORAL],
			"neutral": Color.SLATE_GRAY,
			"dark_k": 0.55, "light_k": 1.35,
			"block": Color(0.45, 0.45, 0.5),
			"cover": Color(0.55, 0.5, 0.35),
			"wall": Color(0.6, 0.6, 0.65),
			"select": Color.WHITE,
			"dest": Color(1.0, 1.0, 1.0, 0.6),
			"tracer": Color(1.0, 0.9, 0.4),
			"place_ok": Color(0.2, 0.9, 0.3, 0.5),
			"place_bad": Color(0.95, 0.2, 0.2, 0.5),
			"hp_bg": Color(0.0, 0.0, 0.0, 0.6),
			"hp_fg": Color(0.3, 0.95, 0.3),
			"box": Color(1.0, 1.0, 1.0, 0.8),
			"squad": Color(1.0, 1.0, 1.0, 0.35),
		},
		"pick": {"drag_px": 6.0, "fallback_k": 1.5},
		"facing_rate": 10.0,  # lerp_angle 每秒係數
		"hp_bar": {"w": 28.0, "h": 4.0, "dy": 6.0},
		"tracer_w": 0.05,
		"alt_tick": 1.0,  # 垂線刻度間距（格）
		"squad_pad": 0.3,  # 隊環比最外成員選取環再外擴（格）
	}
