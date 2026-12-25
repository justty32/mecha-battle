extends RefCounted
## 機甲：體系、級別、核心、新機體、新武器、典型配裝。加一列＝多一種；數字是佔位，可調。
## 一台帶得了多少，只看兩個加總，沒有「最多幾招」：
##   武器 load 加總 ≤ 機體 load；技能 draw 加總 ≤ 核心 output。核心有寫 paths 時，技能的道途要在裡面。
## defs.gd 的舊機體與舊武器不動、不搬過來：舊武器沒寫 load 當 1，舊機體沒寫 load 不檢查。兩邊 id 不可重複。
## tiers：core＝能裝哪些 grade 的核心（[]＝無核）；breaks＝何時潰退；threat＝威脅份量。
## cores：output＝輸出；pool＝靈能槽；regen＝每秒回復；paths＝限哪些道途（[]＝不限）。
## frames：欄位同 defs.gd 的 frames，另加 name、tier、system、load。tier 是 part 的給巨體當部位（bodies.gd）。
## loadouts：一列一套；weapons 可省＝用機體自己的；core 可省＝無核。


static func data() -> Dictionary:
	return {
		"systems": {
			"made": {"name": "製造"},
			"bio": {"name": "生物"},
			"relic": {"name": "特殊"},
		},
		"tiers": {
			"militia": {"name": "民兵機", "core": [], "breaks": "lord_down", "threat": 1},
			"rider": {"name": "普通機", "core": ["minor"], "breaks": "never", "threat": 4},
			"lord": {"name": "主力機", "core": ["minor", "major"], "breaks": "never", "threat": 10},
			"part": {"name": "巨體部位", "core": [], "breaks": "never", "threat": 0},
		},
		"cores": {
			"minor_clean": {"name": "潔淨小核", "grade": "minor", "output": 4, "pool": 100, "regen": 2.0, "paths": []},
			"minor_bio": {"name": "生物小核", "grade": "minor", "output": 4, "pool": 90, "regen": 2.5, "paths": []},
			"major_clean": {"name": "潔淨主核", "grade": "major", "output": 10, "pool": 100, "regen": 2.0, "paths": []},
			"major_bio": {"name": "生物主核", "grade": "major", "output": 11, "pool": 110, "regen": 2.5, "paths": []},
			"relic_frost": {"name": "霜紋祖核", "grade": "major", "output": 14, "pool": 160, "regen": 3.0, "paths": ["frost"]},
			"relic_ember": {"name": "燼紋祖核", "grade": "major", "output": 14, "pool": 160, "regen": 3.0, "paths": ["ember"]},
		},
		"weapons": {
			"great_blade": {"name": "巨刃", "range": 1.6, "min_range": 0.0, "cooldown": 1.5, "damage": 30, "load": 3},
			"dome_gun": {"name": "穹頂巨炮", "range": 16.0, "min_range": 5.0, "cooldown": 12.0, "damage": 80, "load": 6},
		},
		"frames": {
			"digger": {"name": "掘工", "tier": "militia", "system": "made", "speed": 2.0, "hp": 60, "radius": 0.30, "height": 1.4, "load": 2, "weapons": ["rifle"]},
			"gun_mule": {"name": "炮騾", "tier": "militia", "system": "made", "speed": 1.4, "hp": 70, "radius": 0.34, "height": 1.3, "load": 2, "weapons": ["cannon"]},
			"trooper": {"name": "制式機", "tier": "rider", "system": "made", "speed": 2.2, "hp": 160, "radius": 0.38, "height": 1.8, "load": 3, "weapons": ["rifle", "cannon"]},
			"hound": {"name": "獵獸機", "tier": "rider", "system": "bio", "speed": 3.0, "hp": 140, "radius": 0.36, "height": 1.5, "load": 2, "weapons": ["melee"]},
			"squire": {"name": "侍從機", "tier": "rider", "system": "relic", "speed": 2.4, "hp": 150, "radius": 0.36, "height": 1.8, "load": 3, "weapons": ["rifle", "melee"]},
			"standard_lord": {"name": "制式主力", "tier": "lord", "system": "made", "speed": 1.8, "hp": 260, "radius": 0.42, "height": 2.2, "load": 6, "weapons": ["cannon", "rifle", "melee"]},
			"beast_lord": {"name": "獸主力", "tier": "lord", "system": "bio", "speed": 2.6, "hp": 280, "radius": 0.45, "height": 2.0, "load": 5, "weapons": ["great_blade", "melee"]},
			"crest_a": {"name": "紋章機", "tier": "lord", "system": "relic", "speed": 2.2, "hp": 320, "radius": 0.42, "height": 2.2, "load": 7, "weapons": ["great_blade", "cannon"]},
			# 巨體的部位：不會動，掛在 bodies.gd 的底座上。
			"life_tower": {"name": "維生塔", "tier": "part", "system": "made", "speed": 0.0, "hp": 250, "radius": 0.45, "height": 4.0, "load": 0, "weapons": []},
			"shield_node": {"name": "護盾節點", "tier": "part", "system": "made", "speed": 0.0, "hp": 400, "radius": 0.45, "height": 2.0, "load": 0, "weapons": []},
			"dome_battery": {"name": "巨炮座", "tier": "part", "system": "made", "speed": 0.0, "hp": 600, "radius": 0.45, "height": 2.5, "load": 6, "weapons": ["dome_gun"]},
			"city_leg": {"name": "城腿", "tier": "part", "system": "made", "speed": 0.0, "hp": 800, "radius": 0.45, "height": 2.0, "load": 0, "weapons": []},
			"tether_ring": {"name": "拘束環", "tier": "part", "system": "bio", "speed": 0.0, "hp": 1000, "radius": 0.45, "height": 2.0, "load": 0, "weapons": []},
			"whale_vent": {"name": "渡鯨噴口", "tier": "part", "system": "bio", "speed": 0.0, "hp": 500, "radius": 0.45, "height": 2.0, "load": 0, "weapons": []},
			"giant_leg": {"name": "巨機腿", "tier": "part", "system": "relic", "speed": 0.0, "hp": 600, "radius": 0.45, "height": 3.0, "load": 0, "weapons": []},
			"giant_back": {"name": "巨機背艙", "tier": "part", "system": "relic", "speed": 0.0, "hp": 1500, "radius": 0.45, "height": 4.0, "load": 0, "weapons": []},
		},
		"loadouts": {
			"militia_dig": {"name": "民兵", "frame": "digger", "skills": []},
			"militia_mule": {"name": "民兵炮騾", "frame": "gun_mule", "skills": []},
			"squire_frost": {"name": "侍從（霜）", "frame": "squire", "core": "minor_clean", "skills": ["frost_nail"]},
			"squire_storm": {"name": "侍從（霆）", "frame": "squire", "core": "minor_clean", "skills": ["arc"]},
			"trooper_volt": {"name": "鐵律制式（霜霆）", "frame": "trooper", "core": "minor_clean", "skills": ["arc", "frost_nail"]},
			"crest_rime": {"name": "紋章機（霜釘）", "frame": "crest_a", "core": "relic_frost", "skills": ["frost_nail"]},
			"lord_volt": {"name": "律七（霜霆）", "frame": "standard_lord", "core": "major_clean", "skills": ["arc", "frost_nail"]},
			"trooper_ember": {"name": "鐵律制式（燼）", "frame": "trooper", "core": "minor_clean", "skills": ["ember_trail"]},
			"hound_storm": {"name": "雪原獸機（霆）", "frame": "hound", "core": "minor_bio", "skills": ["arc"]},
			"squire_sand": {"name": "侍從（砂）", "frame": "squire", "core": "minor_clean", "skills": ["dust"]},
			"lord_storm": {"name": "律七（霆）", "frame": "standard_lord", "core": "major_clean", "skills": ["arc", "blink"]},
			"lord_tide": {"name": "壓艙石（潮）", "frame": "standard_lord", "core": "major_clean", "weapons": ["cannon", "melee"], "skills": ["surge", "crush"]},
			"lord_blight": {"name": "獸主（蝕）", "frame": "beast_lord", "core": "major_bio", "skills": ["blister", "rot_mire"]},
			"crest_frost": {"name": "紋章機（霜）", "frame": "crest_a", "core": "relic_frost", "skills": ["frost_nail", "frost_domain"]},
			"crest_ember": {"name": "紋章機（燼）", "frame": "crest_a", "core": "relic_ember", "skills": ["ember_trail", "fall_fire"]},
		},
	}
