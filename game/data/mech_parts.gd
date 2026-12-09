extends RefCounted
## 組件化機體外型（正規化座標：整體包圍盒底 y=0、頂 y=1，水平 |x|、|z| <= 1，前方 +X）。
## 根節點再縮放 (radius, height, radius)。武器依 unit.weapons 順序掛到 mount_order。
## voxel_sample 為 voxel 範例（格式見 view3d art spec），目前無消費者（voxel_mesh.gd 為選配、未做）。


static func data() -> Dictionary:
	return {
		"frames": {
			"light": {
				"parts": [
					{"name": "legs", "mesh": {"type": "box", "size": [0.7, 0.5, 0.5]}, "pos": [0.0, 0.25, 0.0], "tint": "dark"},
					{"name": "torso", "mesh": {"type": "box", "size": [0.6, 0.3, 0.7]}, "pos": [0.0, 0.65, 0.0], "tint": "team"},
					{"name": "head", "mesh": {"type": "box", "size": [0.25, 0.2, 0.25]}, "pos": [0.15, 0.9, 0.0], "tint": "light"},
					{"name": "fin", "mesh": {"type": "box", "size": [0.4, 0.1, 0.1]}, "pos": [-0.3, 0.85, 0.0], "tint": "dark"},
				],
				"mounts": {"arm_r": [0.1, 0.65, 0.45], "arm_l": [0.1, 0.65, -0.45], "back": [-0.25, 0.85, 0.0]},
				"mount_order": ["arm_r", "arm_l", "back"],
			},
			"medium": {
				"parts": [
					{"name": "legs", "mesh": {"type": "box", "size": [0.9, 0.45, 0.7]}, "pos": [0.0, 0.225, 0.0], "tint": "dark"},
					{"name": "torso", "mesh": {"type": "box", "size": [0.8, 0.35, 1.0]}, "pos": [0.0, 0.62, 0.0], "tint": "team"},
					{"name": "head", "mesh": {"type": "box", "size": [0.3, 0.2, 0.3]}, "pos": [0.1, 0.9, 0.0], "tint": "light"},
					{"name": "pack", "mesh": {"type": "box", "size": [0.3, 0.3, 0.6]}, "pos": [-0.45, 0.62, 0.0], "tint": "dark"},
				],
				"mounts": {"arm_r": [0.1, 0.62, 0.6], "arm_l": [0.1, 0.62, -0.6], "back": [-0.3, 0.9, 0.0]},
				"mount_order": ["arm_r", "arm_l", "back"],
			},
			"heavy": {
				"parts": [
					{"name": "legs", "mesh": {"type": "box", "size": [1.0, 0.4, 0.9]}, "pos": [0.0, 0.2, 0.0], "tint": "dark"},
					{"name": "torso", "mesh": {"type": "box", "size": [1.0, 0.4, 1.2]}, "pos": [0.0, 0.6, 0.0], "tint": "team"},
					{"name": "head", "mesh": {"type": "box", "size": [0.35, 0.15, 0.35]}, "pos": [0.15, 0.875, 0.0], "tint": "light"},
					{"name": "shoulder_r", "mesh": {"type": "box", "size": [0.4, 0.25, 0.3]}, "pos": [0.0, 0.875, 0.7], "tint": "team"},
					{"name": "shoulder_l", "mesh": {"type": "box", "size": [0.4, 0.25, 0.3]}, "pos": [0.0, 0.875, -0.7], "tint": "team"},
				],
				"mounts": {"arm_r": [0.1, 0.6, 0.75], "arm_l": [0.1, 0.6, -0.75], "back": [-0.35, 0.85, 0.0]},
				"mount_order": ["arm_r", "arm_l", "back"],
			},
		},
		"weapons": {
			"rifle": {"mesh": {"type": "box", "size": [0.9, 0.12, 0.12]}, "pos": [0.35, 0.0, 0.0], "tint": "light"},
			"cannon": {"mesh": {"type": "cyl", "radius": 0.12, "length": 1.3}, "pos": [0.5, 0.0, 0.0], "tint": "dark"},
			"melee": {"mesh": {"type": "prism", "size": [0.7, 0.08, 0.25]}, "pos": [0.3, 0.0, 0.0], "tint": "light"},
		},
		"voxel_sample": {"type": "voxel", "cell": 0.125, "palette": {"a": "team", "b": "dark"},
			"layers": [["aa", "aa"], ["b.", ".."]]},
	}
