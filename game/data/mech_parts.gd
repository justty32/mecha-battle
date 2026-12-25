extends RefCounted
## 機體外型（正規化座標：底 y=0、頂 y=1，水平 |x|、|z| ≤ OVERHANG，前方 +X）；一列一塊，欄位見 view3d/solid3d.gd。
## x、z 乘半徑、y 乘高。mirror＝左右各一塊。武器依 unit.weapons 順序掛到 mount_order，座標以掛點為原點。
## tint 的色名在 defs3d.gd 的 paint；trim＝這台的副色（每台一種）。國色（team）鋪頂面與肩，副色與鐵灰當安靜的面，亮色只給核心與眼。

const OVERHANG := 1.25  # 肩與手可伸出碰撞半徑的倍數；相鄰兩台本來就隔 move.sep_margin
const ARMS := ["arm_r", "arm_l", "back"]


static func data() -> Dictionary:
	return {"frames": _old_frames().merged(_militia()).merged(_riders()).merged(_lords()), "weapons": _weapons()}


static func _old_frames() -> Dictionary:
	return {
		# 偵察：細腿、小身、背上一對長鰭。
		"light": {"trim": "pale", "parts": [
			{"name": "foot", "size": [0.81, 0.06, 0.396], "pos": [0.1, 0.03, 0.42], "tint": "dark", "mirror": true},
			{"name": "shin", "size": [0.381, 0.26, 0.336], "pos": [-0.06, 0.18, 0.42], "tilt": [0, 0, 12], "top": [0.7, 0.8], "mirror": true},
			{"name": "thigh", "size": [0.374, 0.24, 0.314], "pos": [0.02, 0.37, 0.36], "tilt": [0, 0, -14], "tint": "iron", "mirror": true},
			{"name": "hip", "size": [0.6, 0.08, 0.8], "pos": [0.0, 0.47, 0.0], "tint": "dark"},
			{"name": "torso", "size": [0.8, 0.22, 0.9], "pos": [0.05, 0.62, 0.0], "top": [1.1, 1.15]},
			{"name": "chest", "size": [0.16, 0.12, 0.5], "pos": [0.48, 0.63, 0.0], "tint": "trim"},
			{"name": "head", "size": [0.649, 0.09, 0.48], "pos": [0.22, 0.79, 0.0], "top": [0.7, 0.8], "tint": "trim"},
			{"name": "eye", "size": [0.08, 0.034, 0.345], "pos": [0.47, 0.785, 0.0], "tint": "core", "ink": false},
			{"name": "shoulder", "size": [0.5, 0.12, 0.36], "pos": [0.0, 0.71, 0.78], "top": [0.8, 0.7], "mirror": true},
			{"name": "arm", "size": [0.26, 0.2, 0.24], "pos": [0.05, 0.56, 0.82], "tint": "iron", "mirror": true},
			{"name": "fin", "size": [0.55, 0.36, 0.12], "pos": [-0.5, 0.82, 0.34], "top": [0.3, 1.0], "shift": [-0.32, 0.0], "mirror": true},
		], "mounts": {"arm_r": [0.25, 0.52, 0.86], "arm_l": [0.25, 0.52, -0.86], "back": [-0.25, 0.85, 0.0]}, "mount_order": ARMS},
		# 通用機：方身、雙肩甲、背包。
		"medium": {"trim": "pale", "parts": [
			{"name": "foot", "size": [0.864, 0.07, 0.528], "pos": [0.08, 0.035, 0.46], "tint": "dark", "mirror": true},
			{"name": "shin", "size": [0.627, 0.25, 0.515], "pos": [0.0, 0.19, 0.46], "top": [0.75, 0.8], "mirror": true},
			{"name": "thigh", "size": [0.44, 0.14, 0.381], "pos": [0.0, 0.37, 0.38], "tint": "trim", "mirror": true},
			{"name": "hip", "size": [0.62, 0.08, 0.86], "pos": [0.0, 0.46, 0.0], "tint": "dark"},
			{"name": "torso", "size": [0.86, 0.27, 1.05], "pos": [0.0, 0.63, 0.0], "top": [1.08, 1.15]},
			{"name": "chest", "size": [0.16, 0.14, 0.6], "pos": [0.44, 0.65, 0.0], "tint": "trim"},
			{"name": "core", "type": "cyl", "axis": "x", "size": [0.1, 0.07, 0.3], "pos": [0.52, 0.65, 0.0], "tint": "core", "ink": false},
			{"name": "head", "size": [0.566, 0.12, 0.528], "pos": [0.1, 0.84, 0.0], "top": [0.8, 0.85], "tint": "trim"},
			{"name": "eye", "size": [0.08, 0.034, 0.391], "pos": [0.33, 0.845, 0.0], "tint": "core", "ink": false},
			{"name": "shoulder", "size": [0.62, 0.16, 0.42], "pos": [0.0, 0.72, 0.88], "top": [0.85, 0.75], "mirror": true},
			{"name": "arm", "size": [0.34, 0.2, 0.3], "pos": [0.08, 0.54, 0.92], "tint": "iron", "mirror": true},
			{"name": "pack", "size": [0.4, 0.24, 0.8], "pos": [-0.6, 0.68, 0.0], "top": [0.8, 0.8], "tint": "iron"},
			{"name": "stack", "size": [0.22, 0.24, 0.2], "pos": [-0.62, 0.88, 0.3], "tint": "dark", "mirror": true},
		], "mounts": {"arm_r": [0.3, 0.5, 0.94], "arm_l": [0.3, 0.5, -0.94], "back": [-0.3, 0.9, 0.0]}, "mount_order": ARMS},
		# 重裝：寬肩、厚腿、頂上一道橫樑。
		"heavy": {"trim": "pale", "parts": [
			{"name": "foot", "size": [1.026, 0.07, 0.682], "pos": [0.06, 0.035, 0.5], "tint": "dark", "mirror": true},
			{"name": "shin", "size": [0.806, 0.27, 0.65], "pos": [0.0, 0.2, 0.5], "top": [0.75, 0.8], "mirror": true},
			{"name": "knee", "size": [0.2, 0.1, 0.4], "pos": [0.34, 0.31, 0.48], "tint": "trim", "mirror": true},
			{"name": "hip", "size": [0.76, 0.12, 0.96], "pos": [0.0, 0.41, 0.0], "tint": "dark"},
			{"name": "torso", "size": [1.05, 0.31, 1.2], "pos": [0.0, 0.62, 0.0], "top": [1.0, 1.12]},
			{"name": "chest", "size": [0.18, 0.18, 0.66], "pos": [0.54, 0.64, 0.0], "tint": "trim"},
			{"name": "core", "type": "cyl", "axis": "x", "size": [0.1, 0.09, 0.4], "pos": [0.63, 0.64, 0.0], "tint": "core", "ink": false},
			{"name": "head", "size": [0.59, 0.11, 0.552], "pos": [0.2, 0.83, 0.0], "top": [0.8, 0.85], "tint": "trim"},
			{"name": "eye", "size": [0.08, 0.034, 0.414], "pos": [0.44, 0.835, 0.0], "tint": "core", "ink": false},
			{"name": "shoulder", "size": [0.8, 0.22, 0.44], "pos": [0.0, 0.76, 0.99], "top": [0.85, 0.75], "mirror": true},
			{"name": "arm", "size": [0.42, 0.26, 0.34], "pos": [0.08, 0.53, 1.02], "tint": "iron", "mirror": true},
			{"name": "beam", "size": [0.34, 0.08, 1.5], "pos": [-0.35, 0.96, 0.0]},
			{"name": "post", "size": [0.3, 0.2, 0.22], "pos": [-0.35, 0.84, 0.4], "tint": "iron", "mirror": true},
		], "mounts": {"arm_r": [0.3, 0.48, 1.04], "arm_l": [0.3, 0.48, -1.04], "back": [-0.35, 0.85, 0.0]}, "mount_order": ARMS},
	}


static func _militia() -> Dictionary:
	return {
		# 掘工：駝背的舊工具機，國色只有背殼一塊，前面一只大斗。
		"digger": {"trim": "warn", "parts": [
			{"name": "track", "size": [1.5, 0.16, 0.42], "pos": [0.0, 0.08, 0.62], "top": [0.8, 1.0], "tint": "dark", "mirror": true},
			{"name": "leg", "size": [0.6, 0.2, 0.36], "pos": [0.0, 0.24, 0.56], "tint": "iron", "mirror": true},
			{"name": "hull", "size": [1.15, 0.36, 1.1], "pos": [-0.05, 0.5, 0.0], "top": [0.85, 0.85], "tint": "worn"},
			{"name": "hump", "size": [1.0, 0.3, 1.15], "pos": [-0.28, 0.79, 0.0], "top": [0.65, 0.7], "shift": [0.1, 0.0]},
			{"name": "cab", "size": [0.42, 0.16, 0.6], "pos": [0.42, 0.72, 0.0], "top": [0.7, 0.9], "tint": "iron"},
			{"name": "pane", "size": [0.08, 0.06, 0.42], "pos": [0.61, 0.73, 0.0], "tint": "dark", "ink": false},
			{"name": "arm", "size": [0.8, 0.1, 0.2], "pos": [0.55, 0.36, 0.5], "tilt": [0, 0, -14], "tint": "iron", "mirror": true},
			{"name": "scoop", "size": [0.42, 0.2, 1.4], "pos": [1.0, 0.18, 0.0], "top": [0.6, 1.0], "shift": [-0.08, 0.0], "tint": "worn"},
			{"name": "lip", "size": [0.2, 0.05, 1.45], "pos": [1.12, 0.07, 0.0], "tint": "trim", "ink": false},
			{"name": "pipe", "type": "cyl", "sides": 6, "size": [0.2, 0.22, 0.2], "pos": [-0.55, 0.89, 0.4], "tint": "dark"},
		], "mounts": {"arm_r": [0.35, 0.56, 0.72], "arm_l": [0.35, 0.56, -0.72], "back": [-0.35, 0.85, 0.0]}, "mount_order": ARMS},
		# 炮騾：四腳矮炮座，沒有手。
		"gun_mule": {"trim": "pale", "parts": [
			{"name": "foot_f", "size": [0.5, 0.08, 0.42], "pos": [0.8, 0.04, 0.86], "tint": "dark", "mirror": true},
			{"name": "foot_b", "size": [0.5, 0.08, 0.42], "pos": [-0.8, 0.04, 0.86], "tint": "dark", "mirror": true},
			{"name": "leg_f", "size": [0.36, 0.42, 0.32], "pos": [0.68, 0.29, 0.76], "tilt": [-14, 0, 16], "top": [0.8, 0.8], "tint": "iron", "mirror": true},
			{"name": "leg_b", "size": [0.36, 0.42, 0.32], "pos": [-0.68, 0.29, 0.76], "tilt": [-14, 0, -16], "top": [0.8, 0.8], "tint": "iron", "mirror": true},
			{"name": "hull", "size": [1.5, 0.18, 1.0], "pos": [0.0, 0.42, 0.0], "tint": "worn"},
			{"name": "deck", "size": [1.7, 0.09, 1.2], "pos": [0.0, 0.55, 0.0], "top": [0.9, 0.85]},
			{"name": "yoke", "size": [0.5, 0.26, 0.2], "pos": [-0.05, 0.71, 0.42], "top": [0.6, 1.0], "tint": "iron", "mirror": true},
			{"name": "breech", "size": [0.9, 0.24, 0.56], "pos": [-0.3, 0.76, 0.0], "tint": "trim"},
			{"name": "crate", "size": [0.4, 0.16, 0.6], "pos": [-0.68, 0.67, 0.0], "tint": "worn"},
			{"name": "sight", "size": [0.3, 0.12, 0.2], "pos": [-0.2, 0.94, 0.0], "tint": "dark"},
		], "mounts": {"top": [0.1, 0.76, 0.0], "arm_l": [0.1, 0.5, -0.6]}, "mount_order": ["top", "arm_l"]},
	}


static func _riders() -> Dictionary:
	return {
		# 制式機：會走的方箱，正方平頂、全對稱、雙肩小炮、白槓。
		"trooper": {"trim": "pale", "parts": [
			{"name": "foot", "size": [0.864, 0.07, 0.55], "pos": [0.08, 0.035, 0.46], "tint": "dark", "mirror": true},
			{"name": "shin", "size": [0.694, 0.25, 0.538], "pos": [0.0, 0.19, 0.46], "top": [0.7, 0.85], "mirror": true},
			{"name": "thigh", "size": [0.462, 0.13, 0.403], "pos": [0.02, 0.37, 0.4], "tint": "trim", "mirror": true},
			{"name": "hip", "size": [0.6, 0.08, 0.84], "pos": [0.0, 0.46, 0.0], "tint": "dark"},
			{"name": "torso", "size": [0.9, 0.28, 1.15], "pos": [0.0, 0.64, 0.0], "top": [1.0, 1.08]},
			{"name": "vent", "size": [0.1, 0.03, 0.26], "pos": [0.45, 0.72, 0.4], "tint": "dark", "ink": false, "mirror": true},
			{"name": "core", "type": "cyl", "axis": "x", "size": [0.1, 0.07, 0.3], "pos": [0.48, 0.63, 0.0], "tint": "core", "ink": false},
			{"name": "head", "size": [0.59, 0.11, 0.552], "pos": [0.08, 0.84, 0.0], "tint": "trim"},
			{"name": "cap", "size": [0.627, 0.04, 0.614], "pos": [0.08, 0.915, 0.0]},
			{"name": "eye", "size": [0.08, 0.034, 0.391], "pos": [0.355, 0.84, 0.0], "tint": "core", "ink": false},
			{"name": "shoulder", "size": [0.6, 0.18, 0.4], "pos": [0.0, 0.7, 0.9], "mirror": true},
			{"name": "bar", "size": [0.1, 0.012, 0.36], "pos": [0.12, 0.792, 0.9], "tint": "trim", "ink": false, "bevel": 0.0, "mirror": true},
			{"name": "bar2", "size": [0.1, 0.012, 0.36], "pos": [-0.12, 0.792, 0.9], "tint": "trim", "ink": false, "bevel": 0.0, "mirror": true},
			{"name": "arm", "size": [0.36, 0.2, 0.32], "pos": [0.08, 0.52, 0.92], "tint": "iron", "mirror": true},
			{"name": "pack", "size": [0.4, 0.3, 0.9], "pos": [-0.62, 0.68, 0.0], "tint": "trim"},
			{"name": "pod", "size": [0.5, 0.1, 0.24], "pos": [-0.5, 0.95, 0.52], "tint": "dark", "mirror": true},
			{"name": "post", "size": [0.2, 0.12, 0.16], "pos": [-0.6, 0.86, 0.52], "tint": "iron", "mirror": true},
		], "mounts": {"arm_r": [0.3, 0.48, 0.94], "arm_l": [0.3, 0.48, -0.94], "back": [-0.35, 0.85, 0.0]}, "mount_order": ARMS},
		# 獵獸機：四足、前重後輕、骨板披在肩上、長尾。
		"hound": {"trim": "bone", "parts": [
			{"name": "paw_f", "size": [0.5, 0.07, 0.36], "pos": [0.62, 0.035, 0.6], "tint": "trim", "mirror": true},
			{"name": "paw_b", "size": [0.46, 0.07, 0.34], "pos": [-0.66, 0.035, 0.5], "tint": "trim", "mirror": true},
			{"name": "leg_f", "size": [0.34, 0.4, 0.3], "pos": [0.52, 0.25, 0.58], "tilt": [0, 0, 12], "top": [1.25, 1.1], "tint": "dark", "mirror": true},
			{"name": "leg_b", "size": [0.3, 0.36, 0.28], "pos": [-0.7, 0.23, 0.48], "tilt": [0, 0, -14], "top": [1.3, 1.1], "tint": "dark", "mirror": true},
			{"name": "belly", "axis": "x", "size": [1.6, 0.24, 0.7], "pos": [-0.08, 0.48, 0.0], "top": [1.3, 1.2], "tint": "dark"},
			{"name": "ring", "size": [0.16, 0.3, 0.84], "pos": [-0.5, 0.49, 0.0]},
			{"name": "mane", "size": [0.95, 0.24, 1.2], "pos": [0.3, 0.67, 0.0], "top": [0.6, 0.5], "shift": [-0.12, 0.0]},
			{"name": "plate", "size": [0.62, 0.08, 0.5], "pos": [0.34, 0.68, 0.56], "tilt": [38, 0, 0], "tint": "trim", "mirror": true},
			{"name": "head", "axis": "x", "size": [0.62, 0.18, 0.5], "pos": [0.92, 0.6, 0.0], "top": [0.6, 0.6], "tint": "trim"},
			{"name": "eye", "size": [0.12, 0.03, 0.42], "pos": [0.88, 0.66, 0.0], "tint": "core", "ink": false},
			{"name": "spine", "size": [0.5, 0.26, 0.14], "pos": [0.0, 0.87, 0.0], "top": [0.1, 0.6], "shift": [-0.3, 0.0], "tint": "trim"},
			{"name": "tail", "axis": "x", "size": [0.7, 0.13, 0.26], "pos": [-0.89, 0.6, 0.0], "tilt": [0, 0, -28], "top": [1.6, 1.5], "tint": "dark"},
		], "mounts": {"jaw": [1.0, 0.5, 0.0], "arm_r": [0.2, 0.5, 0.6]}, "mount_order": ["jaw", "arm_r"]},
		# 侍從：直身長裙、缺角背板、小盾。
		"squire": {"trim": "gold", "parts": [
			{"name": "skirt", "size": [0.98, 0.42, 1.14], "pos": [0.0, 0.23, 0.0], "top": [0.62, 0.6]},
			{"name": "hem", "size": [1.02, 0.04, 1.18], "pos": [0.0, 0.04, 0.0], "tint": "trim", "ink": false},
			{"name": "foot", "size": [0.432, 0.05, 0.396], "pos": [0.42, 0.025, 0.28], "tint": "dark", "mirror": true},
			{"name": "tabard", "size": [0.06, 0.34, 0.3], "pos": [0.4, 0.25, 0.0], "tilt": [0, 0, 7], "tint": "team_dark", "ink": false},
			{"name": "belt", "size": [0.68, 0.04, 0.76], "pos": [0.0, 0.46, 0.0], "tint": "trim"},
			{"name": "torso", "size": [0.62, 0.26, 0.72], "pos": [0.0, 0.61, 0.0], "top": [1.15, 1.35]},
			{"name": "core", "type": "cyl", "sides": 6, "axis": "x", "size": [0.1, 0.07, 0.3], "pos": [0.38, 0.62, 0.0], "tint": "core", "ink": false},
			{"name": "shoulder", "size": [0.54, 0.05, 0.46], "pos": [0.0, 0.755, 0.72], "tint": "trim", "mirror": true},
			{"name": "guard", "size": [0.44, 0.13, 0.36], "pos": [0.0, 0.67, 0.72], "mirror": true},
			{"name": "arm", "size": [0.28, 0.2, 0.26], "pos": [0.08, 0.52, 0.74], "tint": "dark", "mirror": true},
			{"name": "head", "size": [0.496, 0.13, 0.48], "pos": [0.06, 0.84, 0.0]},
			{"name": "eye", "size": [0.06, 0.034, 0.322], "pos": [0.288, 0.85, 0.0], "tint": "core", "ink": false},
			{"name": "slab", "axis": "x", "size": [0.14, 0.5, 0.96], "pos": [-0.46, 0.75, 0.0], "cut": 0.34},
			{"name": "edge", "axis": "x", "size": [0.08, 0.47, 1.06], "pos": [-0.55, 0.74, 0.0], "cut": 0.34, "tint": "trim"},
			{"name": "shield", "axis": "x", "size": [0.12, 0.32, 0.56], "pos": [0.5, 0.44, -0.86], "cut": 0.36, "tint": "trim"},
			{"name": "field", "axis": "x", "size": [0.06, 0.25, 0.4], "pos": [0.58, 0.435, -0.86], "cut": 0.36, "ink": false},
		], "mounts": {"arm_r": [0.3, 0.52, 0.8], "arm_l": [0.62, 0.44, -0.86], "back": [-0.35, 0.85, 0.0]}, "mount_order": ARMS},
	}


static func _lords() -> Dictionary:
	return {
		# 制式主力：白胸大核、雙肩長炮、背後橫樑。
		"standard_lord": {"trim": "pale", "parts": [
			{"name": "foot", "size": [1.08, 0.06, 0.682], "pos": [0.08, 0.03, 0.54], "tint": "dark", "mirror": true},
			{"name": "shin", "size": [0.896, 0.24, 0.672], "pos": [0.0, 0.18, 0.54], "top": [0.65, 0.8], "mirror": true},
			{"name": "knee", "size": [0.24, 0.1, 0.42], "pos": [0.32, 0.3, 0.52], "tint": "trim", "mirror": true},
			{"name": "thigh", "size": [0.506, 0.12, 0.47], "pos": [0.0, 0.35, 0.46], "tint": "trim", "mirror": true},
			{"name": "hip", "size": [0.7, 0.08, 1.0], "pos": [0.0, 0.43, 0.0], "tint": "dark"},
			{"name": "torso", "size": [1.05, 0.29, 1.24], "pos": [0.0, 0.62, 0.0], "top": [1.0, 1.12]},
			{"name": "chest", "size": [0.14, 0.18, 0.62], "pos": [0.54, 0.63, 0.0], "tint": "trim"},
			{"name": "seat", "type": "cyl", "axis": "x", "size": [0.12, 0.13, 0.48], "pos": [0.6, 0.63, 0.0], "tint": "dark", "ink": false},
			{"name": "core", "type": "cyl", "axis": "x", "size": [0.1, 0.08, 0.3], "pos": [0.65, 0.63, 0.0], "tint": "core", "ink": false},
			{"name": "head", "size": [0.543, 0.09, 0.552], "pos": [0.14, 0.82, 0.0], "tint": "trim"},
			{"name": "cap", "size": [0.605, 0.04, 0.637], "pos": [0.14, 0.88, 0.0]},
			{"name": "eye", "size": [0.08, 0.03, 0.391], "pos": [0.392, 0.82, 0.0], "tint": "core", "ink": false},
			{"name": "shoulder", "size": [0.72, 0.2, 0.44], "pos": [0.0, 0.69, 1.0], "mirror": true},
			{"name": "arm", "size": [0.44, 0.2, 0.36], "pos": [0.08, 0.49, 1.02], "tint": "iron", "mirror": true},
			{"name": "gun", "size": [0.7, 0.1, 0.32], "pos": [0.0, 0.86, 0.96], "tint": "trim", "mirror": true},
			{"name": "muzzle", "type": "cyl", "axis": "x", "size": [0.55, 0.07, 0.24], "pos": [0.6, 0.86, 0.96], "tint": "dark", "mirror": true},
			{"name": "pack", "size": [0.4, 0.34, 1.0], "pos": [-0.68, 0.68, 0.0], "tint": "iron"},
			{"name": "beam", "size": [0.26, 0.08, 1.7], "pos": [-0.55, 0.96, 0.0]},
			{"name": "fin", "size": [0.12, 0.16, 0.2], "pos": [-0.55, 0.88, 0.5], "tint": "iron", "mirror": true},
		], "mounts": {"arm_r": [0.34, 0.44, 1.04], "arm_l": [0.34, 0.44, -1.04], "back": [-0.2, 0.36, -1.0]}, "mount_order": ARMS},
		# 獸主力：六足、一大三小骨板、雙角。
		"beast_lord": {"trim": "bone", "parts": [
			{"name": "paw_f", "size": [0.5, 0.06, 0.4], "pos": [0.72, 0.03, 0.82], "tint": "trim", "mirror": true},
			{"name": "paw_m", "size": [0.46, 0.06, 0.4], "pos": [-0.1, 0.03, 0.92], "tint": "trim", "mirror": true},
			{"name": "paw_b", "size": [0.46, 0.06, 0.38], "pos": [-0.86, 0.03, 0.74], "tint": "trim", "mirror": true},
			{"name": "leg_f", "size": [0.36, 0.42, 0.34], "pos": [0.62, 0.265, 0.74], "tilt": [-10, 0, 10], "top": [1.3, 1.2], "tint": "dark", "mirror": true},
			{"name": "leg_m", "size": [0.32, 0.38, 0.32], "pos": [-0.12, 0.245, 0.82], "tilt": [-12, 0, 0], "top": [1.2, 1.2], "tint": "dark", "mirror": true},
			{"name": "leg_b", "size": [0.34, 0.38, 0.32], "pos": [-0.8, 0.245, 0.66], "tilt": [-10, 0, -12], "top": [1.3, 1.2], "tint": "dark", "mirror": true},
			{"name": "body", "axis": "x", "size": [1.9, 0.3, 1.0], "pos": [-0.05, 0.5, 0.0], "top": [1.15, 1.25], "tint": "dark"},
			{"name": "ring_f", "size": [0.2, 0.36, 1.3], "pos": [0.42, 0.52, 0.0]},
			{"name": "ring_b", "size": [0.18, 0.33, 1.16], "pos": [-0.5, 0.5, 0.0]},
			{"name": "hump", "size": [1.2, 0.2, 1.3], "pos": [0.1, 0.72, 0.0], "top": [0.6, 0.55]},
			{"name": "plate", "size": [0.7, 0.34, 0.22], "pos": [0.05, 0.83, 0.0], "top": [0.15, 0.5], "shift": [-0.3, 0.0], "tint": "trim"},
			{"name": "plate2", "size": [0.44, 0.22, 0.2], "pos": [-0.62, 0.71, 0.0], "top": [0.15, 0.5], "shift": [-0.22, 0.0], "tint": "trim"},
			{"name": "pauldron", "size": [0.8, 0.07, 0.56], "pos": [0.42, 0.7, 0.72], "tilt": [34, 0, 0], "tint": "trim", "mirror": true},
			{"name": "head", "axis": "x", "size": [0.6, 0.2, 0.66], "pos": [0.95, 0.53, 0.0], "top": [0.6, 0.65], "tint": "trim"},
			{"name": "eye", "size": [0.1, 0.03, 0.58], "pos": [0.88, 0.6, 0.0], "tint": "core", "ink": false},
			{"name": "horn", "size": [0.18, 0.26, 0.16], "pos": [0.84, 0.74, 0.34], "top": [0.1, 0.1], "shift": [0.24, 0.12], "tint": "trim", "mirror": true},
		], "mounts": {"arm_r": [0.6, 0.42, 0.96], "arm_l": [0.6, 0.42, -0.96], "back": [-0.35, 0.85, 0.0]}, "mount_order": ARMS},
		# 紋章機：一塊立著的碑。平肩、裙甲、高出頭的缺角背板、六角大核。
		"crest_a": {"trim": "gold", "parts": [
			{"name": "foot", "size": [0.929, 0.06, 0.594], "pos": [0.1, 0.03, 0.48], "tint": "trim", "mirror": true},
			{"name": "shin", "size": [0.739, 0.24, 0.582], "pos": [0.0, 0.18, 0.48], "top": [0.7, 0.75], "mirror": true},
			{"name": "thigh", "size": [0.484, 0.12, 0.448], "pos": [0.0, 0.35, 0.42], "tint": "dark", "mirror": true},
			{"name": "skirt", "size": [0.14, 0.24, 0.44], "pos": [0.5, 0.33, 0.0], "tilt": [0, 0, 10], "tint": "team_dark"},
			{"name": "tasset", "size": [0.6, 0.22, 0.14], "pos": [0.0, 0.34, 0.8], "tilt": [-14, 0, 0], "mirror": true},
			{"name": "belt", "size": [0.8, 0.05, 1.1], "pos": [0.0, 0.455, 0.0], "tint": "trim"},
			{"name": "torso", "size": [0.8, 0.25, 0.94], "pos": [0.0, 0.605, 0.0], "top": [1.15, 1.3]},
			{"name": "seat", "type": "cyl", "sides": 6, "axis": "x", "size": [0.12, 0.15, 0.6], "pos": [0.46, 0.61, 0.0], "tint": "trim"},
			{"name": "core", "type": "cyl", "sides": 6, "axis": "x", "size": [0.1, 0.09, 0.36], "pos": [0.53, 0.61, 0.0], "tint": "core", "ink": false},
			{"name": "guard", "size": [0.7, 0.15, 0.5], "pos": [0.0, 0.67, 0.95], "mirror": true},
			{"name": "shoulder", "size": [0.8, 0.035, 0.58], "pos": [0.0, 0.762, 0.95], "tint": "trim", "mirror": true},
			{"name": "arm", "size": [0.36, 0.2, 0.32], "pos": [0.08, 0.5, 0.96], "tint": "dark", "mirror": true},
			{"name": "head", "size": [0.543, 0.12, 0.504], "pos": [0.1, 0.82, 0.0]},
			{"name": "brow", "size": [0.582, 0.025, 0.566], "pos": [0.1, 0.885, 0.0], "tint": "trim"},
			{"name": "eye", "size": [0.06, 0.034, 0.345], "pos": [0.352, 0.825, 0.0], "tint": "core", "ink": false},
			{"name": "slab", "axis": "x", "size": [0.16, 0.58, 1.2], "pos": [-0.52, 0.71, 0.0], "cut": 0.36},
			{"name": "edge", "axis": "x", "size": [0.1, 0.55, 1.32], "pos": [-0.62, 0.695, 0.0], "cut": 0.36, "tint": "trim"},
			{"name": "glyph", "axis": "x", "size": [0.06, 0.02, 0.5], "pos": [-0.42, 0.93, -0.12], "tint": "trim", "ink": false},
		], "mounts": {"arm_r": [0.34, 0.46, 1.0], "arm_l": [0.34, 0.46, -1.0], "back": [-0.35, 0.85, 0.0]}, "mount_order": ARMS},
	}


static func _weapons() -> Dictionary:
	return {
		"rifle": [
			{"name": "stock", "size": [0.8, 0.07, 0.2], "pos": [0.1, 0.0, 0.0], "tint": "pale"},
			{"name": "barrel", "size": [0.6, 0.035, 0.11], "pos": [0.72, 0.005, 0.0], "tint": "dark"},
		],
		"cannon": [
			{"name": "breech", "type": "cyl", "axis": "x", "size": [0.6, 0.12, 0.42], "pos": [0.0, 0.0, 0.0], "tint": "iron"},
			{"name": "barrel", "type": "cyl", "axis": "x", "size": [1.2, 0.075, 0.27], "pos": [0.8, 0.0, 0.0], "tint": "dark"},
			{"name": "brake", "type": "cyl", "axis": "x", "size": [0.3, 0.1, 0.36], "pos": [1.4, 0.0, 0.0], "tint": "pale"},
		],
		"melee": [
			{"name": "grip", "size": [0.3, 0.05, 0.16], "pos": [0.0, 0.0, 0.0], "tint": "dark"},
			{"name": "blade", "axis": "x", "size": [0.9, 0.09, 0.1], "pos": [0.55, 0.01, 0.0], "top": [0.15, 0.4], "tint": "pale"},
		],
		"great_blade": [
			{"name": "grip", "axis": "x", "size": [0.5, 0.045, 0.16], "pos": [0.05, 0.02, 0.0], "tint": "dark"},
			{"name": "cross", "size": [0.14, 0.12, 0.34], "pos": [0.32, 0.03, 0.0], "tint": "gold"},
			{"name": "blade", "axis": "x", "size": [1.7, 0.13, 0.14], "pos": [1.15, 0.05, 0.0], "tilt": [0, 0, 10], "top": [0.2, 0.4], "tint": "pale"},
		],
	}
