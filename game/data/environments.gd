extends RefCounted
## 戰場環境定義；場景用 scenario.env（缺省 ground）指定，env3d.gd 負責套用。
## layer_alts：各層高度（格，遞增）；長度＝層數，1 層＝現行單層。
## z_min／z_max／max_layers：場景可選的高度下限、上限與層數上限。


static func data() -> Dictionary:
	return {
		"ground": {
			"has_ground": true,
			"ground_color": Color(0.32, 0.36, 0.3),
			"grid_color": Color(1.0, 1.0, 1.0, 0.12),
			"background": Color(0.55, 0.65, 0.75),
			"ambient": Color(0.5, 0.52, 0.55),
			"light": {"pitch": 50.0, "yaw": 30.0, "color": Color(1.0, 0.97, 0.9), "energy": 1.0, "shadow": true},
			"fog": {"enabled": false, "color": Color(0.7, 0.75, 0.8), "density": 0.0},
			"ref_plane": "ground",
			"height_cue": "shadow",
			"free_height": false,
			"layer_alts": [0.0],
		},
		"space": {
			"has_ground": false,
			"ground_color": Color(0.08, 0.08, 0.1),
			"grid_color": Color(0.6, 0.7, 1.0, 0.18),
			"background": Color(0.02, 0.02, 0.04),
			"ambient": Color(0.12, 0.12, 0.15),
			"light": {"pitch": 50.0, "yaw": 30.0, "color": Color(1.0, 1.0, 1.0), "energy": 1.2, "shadow": false},
			"fog": {"enabled": false, "color": Color(0.0, 0.0, 0.0), "density": 0.0},
			"ref_plane": "grid",
			"height_cue": "stem",
			"free_height": true,
			"layer_alts": [0.0, 3.0],
		},
		"sea": {
			"has_ground": true,
			"ground_color": Color(0.2, 0.26, 0.24),
			"grid_color": Color(0.7, 0.9, 0.9, 0.12),
			"background": Color(0.05, 0.22, 0.25),
			"ambient": Color(0.25, 0.32, 0.34),
			"light": {"pitch": 60.0, "yaw": 30.0, "color": Color(0.8, 0.95, 1.0), "energy": 0.8, "shadow": true},
			"fog": {"enabled": true, "color": Color(0.05, 0.25, 0.28), "density": 0.02},
			"ref_plane": "seabed",
			"height_cue": "stem",
			"free_height": true,
			"layer_alts": [0.0, 3.0],
		},
	}
