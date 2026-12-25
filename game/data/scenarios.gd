extends RefCounted
## 場景名單：--scenario=<名> 查這張表，加一列就多一個場景。沒帶參數用預設場景（不在表裡）。

const Scenario = preload("res://data/scenario.gd")
const ScenarioLayers = preload("res://data/scenario_layers.gd")
const ScenarioSquads = preload("res://data/scenario_squads.gd")
const ScenarioVillage = preload("res://data/scenario_village.gd")


static func table() -> Dictionary:
	return {
		"space": ScenarioLayers.data.bind("space"),
		"sea": ScenarioLayers.data.bind("sea"),
		"squads": ScenarioSquads.data,
		"village": ScenarioVillage.data,
	}


## name 為空字串＝預設場景；其他值須是 table() 的鍵。
static func make(name: String) -> Dictionary:
	if name.is_empty():
		return Scenario.data()
	return table()[name].call()
