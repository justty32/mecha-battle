extends RefCounted
## 3D 呈現層的數值（鏡頭、顏色、點選、HUD）；所有 3D 檔的數值都從這裡取。
## 陣營色的唯一來源（2D、3D 共用）：第 N 方用預設色序第 N 個，場景可逐方覆蓋。

## 預設色序；前兩個是原本的兩色。
const TEAM_COLORS: Array = [Color.DEEP_SKY_BLUE, Color.CORAL, Color("a45cff"), Color("3cb44b"),
	Color("ffd21f"), Color("f032a0"), Color("9a6324"), Color("2f55d4")]

## 目前場景各方的指定色；索引＝team，null＝用預設。
static var _side_colors: Array = []


## sides：場景的 sides 列（可省的 color 鍵為 Color 或 "#rrggbb"）；每次開局都要叫，空陣列＝清掉上一局。
static func set_sides(sides: Array) -> void:
	_side_colors = sides.map(func(side): return Color(side.color) if side.has("color") else null)


## team < 0（中立、無主）回 neutral；超過色序時從第三色起循環，不與前兩方撞色。
static func team_color(team: int) -> Color:
	if team < 0:
		return Color.SLATE_GRAY
	if team < _side_colors.size() and _side_colors[team] != null:
		return _side_colors[team]
	if team < TEAM_COLORS.size():
		return TEAM_COLORS[team]
	return TEAM_COLORS[2 + (team - 2) % (TEAM_COLORS.size() - 2)]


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
		# 靈能、狀態、區域、放招（2D、3D 共用，見 view/draw_powers.gd）；長度是格，招與狀態的顏色不在這裡。
		"powers": {
			"energy_h": 0.6, "energy_bg": Color(0.0, 0.0, 0.0, 0.6), "energy_fg": Color("35d0ff"),  # 高度＝血條的幾倍
			"status_r": 1.75, "status_gap": 0.22, "status_w": 0.12,  # 第一圈＝機體半徑的幾倍（要在選取環外）
			"ice": Color("e8fbff"), "ice_fill": 0.4, "ice_k": 1.2, "ice_w": 0.07,
			"zone_fill": 0.3, "aim_fill": 0.18, "edge_w": 0.1, "label_px": 26, "aim_bad": Color("ff4a3a"),
			"life_s": 0.35, "fade_steps": 6.0, "body_h": 0.5,
			"beam_w": 0.3, "bolt_w": 0.15, "burst_r": 1.0, "wave_w": 0.3,
			"jag": 0.3, "jag_per_cell": 2.0,
			"puff": 0.3, "fizzle": Color("9a9a9a"),
		},
		"squad_pad": 0.3,  # 隊環比最外成員選取環再外擴（格）
	}
