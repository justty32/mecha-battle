extends RefCounted
## 技能。加一列＝多一招；數字是佔位，可調。時間單位秒，距離單位格，角度單位度。
## path＝道途（不屬道途的招可省）；rank＝階；draw＝佔核心輸出；cost＝耗靈能；cd_s＝冷卻；cast_s＝前搖；min_range 可省。
## aim＝瞄什麼：unit 單位、point 地點、dir 方向、self 自己。
## parts 依序執行，每個：shape＝形狀（第一個鍵是形狀名）、who＝對誰（enemy、ally、all、self）、
##   at＝以哪裡為準（aim 瞄的地方，預設；self 自己現在的位置）、if＝條件（可省）、do＝效果動詞清單。
## 動詞：damage、status、heal、push、energy、spawn、zone、move；新招是新組合，新動詞才要寫程式。


static func data() -> Dictionary:
	return {
		"skills": {
			"frost_nail": {"name": "霜釘", "path": "frost", "rank": "ning", "draw": 2, "cost": 25, "cd_s": 8.0, "cast_s": 0.0, "range": 6.0, "aim": "unit",
				"parts": [{"shape": {"target": 1}, "who": "enemy", "do": [{"op": "status", "id": "slow"}]}]},
			"frost_domain": {"name": "極寒領域", "path": "frost", "rank": "yu", "draw": 5, "cost": 80, "cd_s": 40.0, "cast_s": 2.0, "range": 6.0, "aim": "point",
				"parts": [{"shape": {"circle": 5.0}, "who": "enemy", "do": [{"op": "zone", "r": 5.0, "dur_s": 10.0, "every_s": 1.0, "do": [
					{"op": "status", "id": "slow", "dur_s": 1.0},
					{"op": "status", "id": "frozen", "dur_s": 3.0, "if": {"stay_s": 4.0}}]}]}]},
			"ember_trail": {"name": "燼痕", "path": "ember", "rank": "ning", "draw": 2, "cost": 30, "cd_s": 12.0, "cast_s": 0.0, "range": 0.0, "aim": "self",
				"parts": [{"shape": {"target": 1}, "who": "enemy", "do": [  # trail_s：開啟後這段時間走過的路都留
					{"op": "zone", "r": 0.5, "dur_s": 6.0, "every_s": 1.0, "trail_s": 6.0, "do": [{"op": "status", "id": "burning"}]}]}]},
			"fall_fire": {"name": "墜火", "path": "ember", "rank": "yu", "draw": 3, "cost": 45, "cd_s": 12.0, "cast_s": 1.5, "range": 10.0, "min_range": 3.0, "aim": "point",
				"parts": [{"shape": {"circle": 2.0}, "who": "all", "do": [
					{"op": "damage", "amount": 60, "element": "fire"},
					{"op": "zone", "r": 2.0, "dur_s": 8.0, "every_s": 1.0, "do": [{"op": "status", "id": "burning"}]}]}]},
			"arc": {"name": "引弧", "path": "storm", "rank": "ning", "draw": 2, "cost": 25, "cd_s": 8.0, "cast_s": 0.0, "range": 6.0, "aim": "unit",
				"parts": [{"shape": {"chain": 1, "r": 2.5}, "who": "enemy", "do": [  # chain：再跳幾台；r：每跳最遠
					{"op": "damage", "amount": 20, "element": "thunder"}, {"op": "status", "id": "shock"}]}]},
			"blink": {"name": "弧躍", "path": "storm", "rank": "yu", "draw": 3, "cost": 35, "cd_s": 12.0, "cast_s": 0.0, "range": 5.0, "aim": "point",
				"parts": [
					{"shape": {"circle": 1.5}, "at": "self", "who": "enemy", "do": [{"op": "damage", "amount": 30, "element": "thunder"}]},
					{"shape": {"target": 1}, "who": "self", "do": [{"op": "move", "cells": 5.0}]},
					{"shape": {"circle": 1.5}, "who": "enemy", "do": [{"op": "damage", "amount": 30, "element": "thunder"}]}]},
			"blister": {"name": "蝕泡", "path": "blight", "rank": "ning", "draw": 2, "cost": 30, "cd_s": 10.0, "cast_s": 0.0, "range": 5.0, "aim": "point",
				"parts": [{"shape": {"circle": 1.5}, "who": "enemy", "do": [
					{"op": "zone", "r": 1.5, "dur_s": 8.0, "every_s": 1.0, "do": [{"op": "status", "id": "corrosion", "dur_s": 1.0}]}]}]},
			"rot_mire": {"name": "腐沼", "path": "blight", "rank": "yu", "draw": 5, "cost": 80, "cd_s": 40.0, "cast_s": 2.0, "range": 6.0, "aim": "point",
				"parts": [
					{"shape": {"circle": 5.0}, "who": "enemy", "do": [
						{"op": "zone", "r": 5.0, "dur_s": 10.0, "every_s": 1.0, "do": [{"op": "status", "id": "corrosion", "dur_s": 1.0}]}]},
					{"shape": {"circle": 5.0}, "who": "ally", "do": [
						{"op": "zone", "r": 5.0, "dur_s": 10.0, "every_s": 1.0, "do": [{"op": "heal", "amount": 4}]}]}]},
			"surge": {"name": "湧推", "path": "tide", "rank": "ning", "draw": 2, "cost": 30, "cd_s": 8.0, "cast_s": 0.0, "range": 3.0, "aim": "dir",
				"parts": [{"shape": {"cone": 90.0, "r": 3.0}, "who": "enemy", "do": [{"op": "push", "cells": 3.0}]}]},
			"crush": {"name": "壓潰", "path": "tide", "rank": "yu", "draw": 3, "cost": 35, "cd_s": 12.0, "cast_s": 1.0, "range": 6.0, "aim": "unit",
				"parts": [{"shape": {"target": 1}, "who": "enemy", "do": [{"op": "status", "id": "suppressed", "dur_s": 6.0}]}]},
			"dust": {"name": "揚沙", "path": "sand", "rank": "ning", "draw": 2, "cost": 25, "cd_s": 10.0, "cast_s": 0.0, "range": 0.0, "aim": "self",
				"parts": [{"shape": {"circle": 2.0}, "who": "all", "do": [
					{"op": "zone", "r": 2.0, "dur_s": 6.0, "every_s": 0.5, "do": [{"op": "status", "id": "shrouded", "dur_s": 0.5}]}]}]},
			"rock_guard": {"name": "岩甲", "path": "sand", "rank": "yu", "draw": 3, "cost": 35, "cd_s": 15.0, "cast_s": 0.0, "range": 5.0, "aim": "unit",
				"parts": [{"shape": {"target": 1}, "who": "ally", "do": [{"op": "status", "id": "stone_plate"}]}]},
		},
	}
