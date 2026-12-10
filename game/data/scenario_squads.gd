extends RefCounted
## 小隊測試場景：沿用 scenario.gd 的建築與據點，只換 units；單層、無 env。
## units[].squad＝小隊標籤（int 或非空 String；同陣營同標籤＝同隊；缺鍵＝自成一隊）。
## 敵方（team 1）為玩家的 x 鏡射：x' = MIRROR_X - x，同標籤（陣營不同故各自成隊）。
const Scenario = preload("res://data/scenario.gd")
const MIRROR_X := 48.0


static func data() -> Dictionary:
	var mine: Array = [
		{"team": 0, "kind": "light", "pos": Vector2(4.5, 11.5), "squad": "A"},
		{"team": 0, "kind": "light", "pos": Vector2(5.5, 11.5), "squad": "A"},
		{"team": 0, "kind": "light", "pos": Vector2(4.5, 12.5), "squad": "A"},
		{"team": 0, "kind": "medium", "pos": Vector2(6.5, 15.5), "squad": "B"},
		{"team": 0, "kind": "medium", "pos": Vector2(6.5, 16.5), "squad": "B"},
		{"team": 0, "kind": "heavy", "pos": Vector2(8.5, 16.5), "squad": "C"},
		{"team": 0, "kind": "heavy", "pos": Vector2(4.5, 20.5), "squad": "D"},
		{"team": 0, "kind": "light", "pos": Vector2(5.5, 20.5), "squad": "D"},
		{"team": 0, "kind": "medium", "pos": Vector2(8.5, 13.5)},
	]
	var units: Array = mine.duplicate(true)
	for p in mine:
		var mirrored: Dictionary = p.duplicate(true)
		mirrored.team = 1
		mirrored.pos = Vector2(MIRROR_X - p.pos.x, p.pos.y)
		units.append(mirrored)
	var result: Dictionary = Scenario.data()
	result.units = units
	return result
