extends RefCounted
## 戰場環境定義；場景用 scenario.env（缺省 ground）指定，env3d.gd 負責套用。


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
		},
	}
