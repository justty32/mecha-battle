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
		# 機體的漆：國色以外都是安靜的中性色；alpha＝自發光量（只有核心與眼）。trim＝每台自己的副色，見 mech_parts.gd。
		"paint": {
			"ink": Color("#17161F"), "pale": Color("#DDE0E8", 0.0), "bone": Color("#DDD2BA", 0.0), "gold": Color("#D6A64C", 0.0),
			"warn": Color("#D9A83E", 0.0), "worn": Color("#A08A70", 0.0), "iron": Color("#747A8A", 0.0), "dark": Color("#2F313E", 0.0),
			"core": Color("#D4F6FF", 1.0),
		},
		"team_k": {"s": 0.88, "v": 0.94, "dark_v": 0.62, "dark_hue": 0.72},  # 國色上機體時收一點；暗部往藍紫偏，不加黑
		"shadow": {"reach": 1.7, "blur": 0.7, "bias": 0.03, "normal_bias": 1.0},  # reach：影子畫到鏡頭距離的幾倍
		"colors": {
			"select": Color.WHITE,
			"dest": Color(1.0, 1.0, 1.0, 0.8),
			"tracer": Color(1.0, 0.9, 0.4),
			"place_ok": Color(0.2, 0.9, 0.3, 0.5),
			"place_bad": Color(0.95, 0.2, 0.2, 0.5),
			"hp_bg": Color(0.0, 0.0, 0.0, 0.6),
			"hp_fg": Color(0.3, 0.95, 0.3),
			"box": Color(1.0, 1.0, 1.0, 0.8),
			"squad": Color(1.0, 1.0, 1.0, 0.5),
		},
		"pick": {"drag_px": 6.0, "fallback_k": 1.5},
		"facing_rate": 10.0,  # lerp_angle 每秒係數
		"hp_bar": {"w": 28.0, "h": 4.0, "dy": 6.0},
		"tracer_w": 0.05,
		"alt_tick": 1.0,  # 垂線刻度間距（格）
		"squad_pad": 0.3,  # 隊環比最外成員選取環再外擴（格）
	}
