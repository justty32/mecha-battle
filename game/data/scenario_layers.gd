extends RefCounted
## 分層測試場景（z 軸）：雙方各 6 台、各 2 台出生在第 1 層；中央據點被第 0 層的牆圍住，
## 要升層越牆、再降回第 0 層才能佔。格式同 scenario.gd，另帶 env、layer_alts、units[].layer。
## 敵方（team 1）為玩家的 x 鏡射：x' = 48 - x。本檔目前只由 --scenario 啟動參數使用。

const Envs = preload("res://data/environments.gd")

const RING_MIN := Vector2i(21, 13)
const RING_MAX := Vector2i(27, 19)


static func data(env: String = "space") -> Dictionary:
	var envs: Dictionary = Envs.data()
	if not envs.has(env) or not envs[env].has("layer_alts"):
		env = "space"
	var buildings: Array = [
		{"kind": "block", "cell": Vector2i(14, 6), "team": -1},
		{"kind": "block", "cell": Vector2i(14, 24), "team": -1},
		{"kind": "block", "cell": Vector2i(32, 6), "team": -1},
		{"kind": "block", "cell": Vector2i(32, 24), "team": -1},
	]
	# 中央圍牆：RING_MIN–RING_MAX 方框的外圈，每格一段 wall，只寫在第 0 層。
	for y in range(RING_MIN.y, RING_MAX.y + 1):
		for x in range(RING_MIN.x, RING_MAX.x + 1):
			if x == RING_MIN.x or x == RING_MAX.x or y == RING_MIN.y or y == RING_MAX.y:
				buildings.append({"kind": "wall", "cell": Vector2i(x, y), "team": -1})
	var result: Dictionary = {
		"env": env,
		"layer_alts": envs[env].layer_alts.duplicate(),
		"units": [
			{"team": 0, "kind": "light", "pos": Vector2(4.5, 12.5), "layer": 1},
			{"team": 0, "kind": "light", "pos": Vector2(4.5, 20.5), "layer": 1},
			{"team": 0, "kind": "medium", "pos": Vector2(6.5, 14.5)},
			{"team": 0, "kind": "medium", "pos": Vector2(6.5, 18.5)},
			{"team": 0, "kind": "heavy", "pos": Vector2(8.5, 15.5)},
			{"team": 0, "kind": "heavy", "pos": Vector2(8.5, 17.5)},
			{"team": 1, "kind": "light", "pos": Vector2(43.5, 12.5), "layer": 1},
			{"team": 1, "kind": "light", "pos": Vector2(43.5, 20.5), "layer": 1},
			{"team": 1, "kind": "medium", "pos": Vector2(41.5, 14.5)},
			{"team": 1, "kind": "medium", "pos": Vector2(41.5, 18.5)},
			{"team": 1, "kind": "heavy", "pos": Vector2(39.5, 15.5)},
			{"team": 1, "kind": "heavy", "pos": Vector2(39.5, 17.5)},
		],
		"buildings": buildings,
		"points": [
			{"pos": Vector2(24.0, 6.0), "radius": 2.0},
			{"pos": Vector2(24.0, 16.0), "radius": 2.0},
			{"pos": Vector2(24.0, 26.0), "radius": 2.0},
		],
	}
	for key: String in ["z_min", "z_max", "max_layers"]:
		if envs[env].has(key):
			result[key] = envs[env][key]
	return result
