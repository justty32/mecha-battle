extends RefCounted
## 狀態效果。加一列＝多一種；數字是佔位，可調。時間單位秒，距離單位格。
## tags＝標籤（給元素的 clears 對）；dur_s＝預設持續（技能可另寫）；stack＝重複時：refresh 重算時間、add 疊層。
## mods＝改哪些數值 [加, 乘]；every_s＋do＝每隔幾秒做什麼（動詞同 skills.gd）；removed_by＝被哪些元素解（可省）。
## break_damage＝再受這麼多傷就解除；absorb＝先替本體吃掉這麼多傷；seen_within＝離這麼近才瞄得到。
## 「推移」不是狀態，是動詞 push。


static func data() -> Dictionary:
	return {
		"statuses": {
			"slow": {"name": "減速", "tags": ["ice"], "dur_s": 6.0, "stack": "refresh", "mods": {"speed": [0.0, 0.5]}},
			"frozen": {"name": "凍結", "tags": ["ice"], "dur_s": 3.0, "stack": "refresh", "mods": {"speed": [0.0, 0.0], "act": [0.0, 0.0]}, "break_damage": 40},
			"burning": {"name": "燃燒", "tags": ["fire"], "dur_s": 3.0, "stack": "refresh", "every_s": 1.0,
				"do": [{"op": "damage", "amount": 6, "element": "fire"}]},
			"shock": {"name": "連電", "tags": ["thunder"], "dur_s": 6.0, "stack": "refresh", "every_s": 1.0,
				"do": [{"op": "damage", "amount": 6, "element": "thunder", "if": {"ally_within": 2.5}}]},
			"corrosion": {"name": "腐蝕", "tags": ["poison"], "dur_s": 8.0, "stack": "refresh", "mods": {"damage_taken": [0.0, 1.25], "heal_taken": [0.0, 0.0]}},
			"shrouded": {"name": "遮蔽", "tags": ["earth"], "dur_s": 1.0, "stack": "refresh", "seen_within": 2.0},
			"suppressed": {"name": "壓制", "tags": [], "dur_s": 6.0, "stack": "refresh", "mods": {"speed": [0.0, 0.5], "cooldown": [0.0, 1.5]}},
			"stone_plate": {"name": "岩甲", "tags": ["earth"], "dur_s": 12.0, "stack": "refresh", "mods": {"speed": [0.0, 0.8]}, "absorb": 80},
		},
	}
