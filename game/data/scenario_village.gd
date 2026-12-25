extends RefCounted
## 村莊級野戰：每方 1 主力＋4 普通＋10 民兵，建築與據點沿用 scenario.gd。
## 中路偏南一塊場景自帶的霜地：減速，站滿 stay_s 就凍住，繞得開；team −1＝無主，who＝all 不分敵我。
## 數字是佔位，可調。敵方的位置是玩家的 x 鏡射。

const Scenario = preload("res://data/scenario.gd")
const MIRROR_X := 48.0

const PLAYER := {"lord": "crest_rime", "riders": ["squire_frost", "squire_storm", "squire_frost", "squire_storm"]}
const ENEMY := {"lord": "lord_volt", "riders": ["trooper_volt", "hound_storm", "trooper_volt", "hound_storm"]}
## 民兵兩隊的 y；每隊最後一台是炮騾。
const MILITIA := {"A": [8.5, 9.5, 10.5, 11.5, 12.5], "B": [19.5, 20.5, 21.5, 22.5, 23.5]}


static func data() -> Dictionary:
	var result: Dictionary = Scenario.data()
	result.units = _side(0, PLAYER) + _side(1, ENEMY)
	result["zones"] = [{"pos": Vector2(24.0, 20.0), "r": 2.5, "dur_s": 600.0, "every_s": 0.5, "team": -1, "who": "all", "do": [
		{"op": "status", "id": "slow", "dur_s": 0.5},
		{"op": "status", "id": "frozen", "dur_s": 2.0, "if": {"stay_s": 3.0}}]}]
	return result


static func _side(team: int, kit: Dictionary) -> Array:
	var units: Array = [_unit(team, kit.lord, 5.5, 16.5)]
	for i in range(kit.riders.size()):
		units.append(_unit(team, kit.riders[i], 8.5, 13.5 + i, "R"))
	for squad in MILITIA:
		for y in MILITIA[squad]:
			units.append(_unit(team, "militia_mule" if y == MILITIA[squad].back() else "militia_dig", 10.5, y, squad))
	return units


static func _unit(team: int, loadout: String, x: float, y: float, squad: String = "") -> Dictionary:
	var unit: Dictionary = {"team": team, "loadout": loadout, "pos": Vector2(x if team == 0 else MIRROR_X - x, y)}
	if squad != "":
		unit["squad"] = squad
	return unit
