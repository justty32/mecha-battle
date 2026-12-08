extends RefCounted
## 測試場景：雙方出生位置與機種、建築、據點。id 由 SimWorld.create 依列出順序從 1 起編。
## 單位 pos 為格座標（Vector2，格中心＝整數＋0.5）；建築 cell 為左上格（Vector2i）。
## 敵方（team 1）為玩家的 x 鏡射：x' = 48 - x。


static func data() -> Dictionary:
	return {
		"units": [
			{"team": 0, "kind": "light", "pos": Vector2(4.5, 12.5)},
			{"team": 0, "kind": "light", "pos": Vector2(4.5, 20.5)},
			{"team": 0, "kind": "medium", "pos": Vector2(6.5, 14.5)},
			{"team": 0, "kind": "medium", "pos": Vector2(6.5, 18.5)},
			{"team": 0, "kind": "heavy", "pos": Vector2(8.5, 15.5)},
			{"team": 0, "kind": "heavy", "pos": Vector2(8.5, 17.5)},
			{"team": 1, "kind": "light", "pos": Vector2(43.5, 12.5)},
			{"team": 1, "kind": "light", "pos": Vector2(43.5, 20.5)},
			{"team": 1, "kind": "medium", "pos": Vector2(41.5, 14.5)},
			{"team": 1, "kind": "medium", "pos": Vector2(41.5, 18.5)},
			{"team": 1, "kind": "heavy", "pos": Vector2(39.5, 15.5)},
			{"team": 1, "kind": "heavy", "pos": Vector2(39.5, 17.5)},
		],
		"buildings": [
			{"kind": "block", "cell": Vector2i(16, 10), "team": -1},
			{"kind": "block", "cell": Vector2i(16, 20), "team": -1},
			{"kind": "block", "cell": Vector2i(30, 10), "team": -1},
			{"kind": "block", "cell": Vector2i(30, 20), "team": -1},
			{"kind": "cover", "cell": Vector2i(20, 15), "team": -1},
			{"kind": "cover", "cell": Vector2i(26, 16), "team": -1},
			{"kind": "wall", "cell": Vector2i(12, 8), "team": -1},
			{"kind": "wall", "cell": Vector2i(12, 9), "team": -1},
			{"kind": "wall", "cell": Vector2i(12, 10), "team": -1},
			{"kind": "wall", "cell": Vector2i(35, 22), "team": -1},
			{"kind": "wall", "cell": Vector2i(35, 23), "team": -1},
			{"kind": "wall", "cell": Vector2i(35, 24), "team": -1},
		],
		"points": [
			{"pos": Vector2(24.0, 8.0), "radius": 2.0},
			{"pos": Vector2(24.0, 16.0), "radius": 2.0},
			{"pos": Vector2(24.0, 24.0), "radius": 2.0},
		],
	}
