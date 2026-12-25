extends RefCounted
## 巨體（巨獸、城、會動的據點）與聚落種類。加一列＝多一種；數字是佔位，可調。
## bodies：size＝佔幾格；move＝none 不動、line 走直線、path 找路；speed＝每秒幾格（不動可省）；
##   dies＝怎樣算死：all_vital 要害全破、any_vital 破一個就死。
##   parts：key＝代號（同一巨體內不重複）、frame＝當成哪種機體（血與武器查那裡）、at＝掛在底座的哪一格、
##   vital＝是不是要害（可省＝否）、shield_by＝哪個部位先替它擋傷（可省）。
## settlement_kinds：body＝上戰場用哪個巨體；mobile＝能否移動；pop_cap＝人口上限；upkeep＝每月幾粒；
##   build＝造價 cost（粒）與 months，{}＝買不到、只能得到。每座聚落本身是存檔裡的狀態，不在這裡。


static func data() -> Dictionary:
	return {
		"bodies": {
			"ferry_whale": {"name": "渡鯨", "size": Vector2i(12, 6), "move": "line", "speed": 0.3, "dies": "all_vital", "parts": [
				{"key": "vent1", "frame": "whale_vent", "at": Vector2(2, 3), "vital": true},
				{"key": "vent2", "frame": "whale_vent", "at": Vector2(6, 3), "vital": true},
				{"key": "vent3", "frame": "whale_vent", "at": Vector2(10, 3), "vital": true}]},
			"relic_giant": {"name": "千回", "size": Vector2i(6, 6), "move": "path", "speed": 0.4, "dies": "all_vital", "parts": [
				{"key": "leg1", "frame": "giant_leg", "at": Vector2(1, 1)},
				{"key": "leg2", "frame": "giant_leg", "at": Vector2(5, 1)},
				{"key": "leg3", "frame": "giant_leg", "at": Vector2(1, 5)},
				{"key": "leg4", "frame": "giant_leg", "at": Vector2(5, 5)},
				{"key": "back", "frame": "giant_back", "at": Vector2(3, 3), "vital": true}]},
			"dome_half": {"name": "半穹", "size": Vector2i(8, 8), "move": "none", "dies": "all_vital", "parts": [
				{"key": "life", "frame": "life_tower", "at": Vector2(4, 4), "vital": true, "shield_by": "node1"},
				{"key": "node1", "frame": "shield_node", "at": Vector2(1, 1)},
				{"key": "node2", "frame": "shield_node", "at": Vector2(1, 7)},
				{"key": "node3", "frame": "shield_node", "at": Vector2(4, 1)}]},
			"dome_s": {"name": "小穹頂", "size": Vector2i(8, 8), "move": "none", "dies": "all_vital", "parts": [
				{"key": "life1", "frame": "life_tower", "at": Vector2(3, 4), "vital": true, "shield_by": "node1"},
				{"key": "life2", "frame": "life_tower", "at": Vector2(5, 4), "vital": true, "shield_by": "node2"},
				{"key": "node1", "frame": "shield_node", "at": Vector2(1, 1)},
				{"key": "node2", "frame": "shield_node", "at": Vector2(7, 1)},
				{"key": "node3", "frame": "shield_node", "at": Vector2(4, 7)},
				{"key": "gun", "frame": "dome_battery", "at": Vector2(4, 2)}]},
			"walker_city": {"name": "步城", "size": Vector2i(12, 12), "move": "line", "speed": 0.15, "dies": "all_vital", "parts": [
				{"key": "life", "frame": "life_tower", "at": Vector2(6, 6), "vital": true, "shield_by": "node"},
				{"key": "node", "frame": "shield_node", "at": Vector2(6, 3)},
				{"key": "gun1", "frame": "dome_battery", "at": Vector2(10, 4)},
				{"key": "gun2", "frame": "dome_battery", "at": Vector2(10, 8)},
				{"key": "leg1", "frame": "city_leg", "at": Vector2(2, 1)},
				{"key": "leg2", "frame": "city_leg", "at": Vector2(6, 1)},
				{"key": "leg3", "frame": "city_leg", "at": Vector2(10, 1)},
				{"key": "leg4", "frame": "city_leg", "at": Vector2(2, 11)},
				{"key": "leg5", "frame": "city_leg", "at": Vector2(6, 11)},
				{"key": "leg6", "frame": "city_leg", "at": Vector2(10, 11)}]},
			"beast_ark": {"name": "馱城的嶼獸", "size": Vector2i(12, 6), "move": "path", "speed": 0.3, "dies": "any_vital", "parts": [
				{"key": "ring", "frame": "tether_ring", "at": Vector2(11, 3), "vital": true}]},
		},
		"settlement_kinds": {
			"dome_half": {"name": "半穹", "body": "dome_half", "mobile": false, "pop_cap": 250, "upkeep": 100, "build": {"cost": 8300, "months": 12}},
			"dome_s": {"name": "邊境穹頂", "body": "dome_s", "mobile": false, "pop_cap": 800, "upkeep": 100, "build": {"cost": 13000, "months": 36}},
			"walker_city": {"name": "步城", "body": "walker_city", "mobile": true, "pop_cap": 800, "upkeep": 400, "build": {"cost": 43000, "months": 48}},
			"beast_ark": {"name": "馱城", "body": "beast_ark", "mobile": true, "pop_cap": 800, "upkeep": 700, "build": {}},
		},
	}
