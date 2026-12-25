extends RefCounted
## 戰場環境定義；場景用 scenario.env（缺省 ground）指定，env3d.gd 負責套用。
## layer_alts：各層高度（格，遞增）；長度＝層數，1 層＝現行單層。
## ground：g＝地色、g2＝另一片地的色、vary＝碎面明暗差、facet＝碎面幾格一塊、pebble＝小石的色；apron＝地圖外再鋪幾格、apron_k＝那裡的明度倍率。
## props：掩體與牆的色。cap＝淺色平頂、body／body2＝身體、accent＝窗縫。shade_up／shade_down＝陰影裡剩的光（線性 RGB）。
## neutral＝還沒人佔的據點圈，要和地色分得開。stars＝沒有地面時底下的星點數。
## z_min／z_max／max_layers：場景可選的高度下限、上限與層數上限。


static func data() -> Dictionary:
	return {
		"ground": {
			"has_ground": true,
			"ground": {"g": Color("#8E857B"), "g2": Color("#938A81"), "vary": 0.016, "facet": 2.0, "pebble": Color("#857C78"), "apron": 60.0, "apron_k": 0.93},
			"props": {"cap": Color("#C4BCB0"), "body": Color("#8C7468"), "body2": Color("#6E5E62"), "accent": Color("#4A4652")},
			"grid_color": Color(0.08, 0.08, 0.12, 0.17),
			"neutral": Color("#4C5268"),
			"background": Color("#C9C8DC"),
			"shade_up": Vector3(0.238, 0.248, 0.523), "shade_down": Vector3(0.27, 0.23, 0.22),
			"light": {"pitch": 46.0, "yaw": -40.0, "color": Color("#FFF0DA"), "energy": 0.987, "shadow": true},
			"fog": {"enabled": false, "color": Color(0.7, 0.75, 0.8), "density": 0.0},
			"ref_plane": "ground",
			"height_cue": "shadow",
			"free_height": false,
			"layer_alts": [0.0],
		},
		"space": {
			"has_ground": false,
			"stars": 420,
			"props": {"cap": Color("#A3ADC6"), "body": Color("#5F6C8C"), "body2": Color("#48526E"), "accent": Color("#2C3350")},
			"grid_color": Color(0.6, 0.7, 1.0, 0.16),
			"neutral": Color("#8C9BC0"),
			"background": Color("#141A33"),
			"shade_up": Vector3(0.20, 0.23, 0.46), "shade_down": Vector3(0.20, 0.20, 0.30),
			"light": {"pitch": 46.0, "yaw": -40.0, "color": Color(1.0, 1.0, 1.0), "energy": 0.987, "shadow": true},
			"fog": {"enabled": false, "color": Color(0.0, 0.0, 0.0), "density": 0.0},
			"ref_plane": "grid",
			"height_cue": "stem",
			"free_height": true,
			"layer_alts": [0.0, 3.0],
		},
		"sea": {
			"has_ground": true,
			"ground": {"g": Color("#587E84"), "g2": Color("#5D8489"), "vary": 0.016, "facet": 2.0, "pebble": Color("#6E5C80"), "apron": 60.0, "apron_k": 0.86},
			"props": {"cap": Color("#A2BAB0"), "body": Color("#6E5C80"), "body2": Color("#544A6C"), "accent": Color("#3A5666")},
			"grid_color": Color(0.75, 0.95, 0.95, 0.15),
			"neutral": Color("#C4E0DA"),
			"background": Color("#1E5E7C"),
			"shade_up": Vector3(0.14, 0.27, 0.42), "shade_down": Vector3(0.17, 0.23, 0.26),
			"light": {"pitch": 52.0, "yaw": -40.0, "color": Color("#EAFFF6"), "energy": 0.92, "shadow": true},
			"fog": {"enabled": true, "color": Color("#1E5E7C"), "density": 0.006},
			"ref_plane": "seabed",
			"height_cue": "stem",
			"free_height": true,
			"layer_alts": [0.0, 3.0],
		},
	}
