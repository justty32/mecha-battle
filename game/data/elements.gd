extends RefCounted
## 元素、道途、階。都是開放清單：多一種元素或道途＝各加一列，不用改程式。數字是佔位，可調。
## elements：vs＝打別種元素的倍率（沒寫＝1）；status＝命中附帶的狀態（可省）；clears＝能解掉帶哪些標籤的狀態（可省）。
## paths：elements＝用哪些元素；home＝產地（說明文字，不是引用）。
##   某途有哪些招不寫在這裡：查 skills.gd 裡 path 是它的列，加招只要加一列。
## ranks：階開的是招的大小，不是招的數量。


static func data() -> Dictionary:
	return {
		"elements": {
			"ice": {"name": "冰", "color": "#9FE8FF", "vs": {"poison": 1.5}, "status": "slow"},
			"fire": {"name": "火", "color": "#FF6A1A", "vs": {"ice": 1.5}, "status": "burning", "clears": ["ice"]},
			"thunder": {"name": "雷", "color": "#8A5CFF", "vs": {"water": 1.5}, "status": "shock"},
			"poison": {"name": "毒", "color": "#B6E000", "vs": {"earth": 1.5}, "status": "corrosion"},
			"water": {"name": "水", "color": "#1F6FE0", "vs": {"fire": 1.5}, "clears": ["fire"]},
			"earth": {"name": "地", "color": "#D9A441", "vs": {"thunder": 1.5}, "clears": ["thunder"]},
		},
		"paths": {
			"frost": {"name": "霜途", "elements": ["ice"], "home": ["冰雪星"]},
			"ember": {"name": "燼途", "elements": ["fire"], "home": ["火山星"]},
			"storm": {"name": "霆途", "elements": ["thunder"], "home": ["風暴站", "深空"]},
			"blight": {"name": "蝕途", "elements": ["poison"], "home": ["毒林星", "暗礁帶"]},
			"tide": {"name": "潮途", "elements": ["water"], "home": ["海底"]},
			"sand": {"name": "砂途", "elements": ["earth"], "home": ["沙漠", "荒岩星"]},
		},
		"ranks": {
			"qi": {"name": "啟", "order": 0},
			"ning": {"name": "凝", "order": 1},
			"yu": {"name": "域", "order": 2},
			"mian": {"name": "冕", "order": 3},
			"ji": {"name": "極", "order": 4},
		},
	}
