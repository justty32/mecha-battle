extends RefCounted
## 國家與關係的開局名冊（星曆 1100 年）。加一列＝多一國，不用改程式；數字與顏色是佔位，可調。
## 真正的現存名單在存檔裡（每列另有 alive、parent）：分裂與新立＝加一列，合併與滅亡＝alive=false。
## polities＝政體；factions＝國家：政體、機甲體系（mechs.gd 的 systems）、道途（elements.gd 的 paths）、主色、紋章形狀代號。
## stances＝關係立場：hostile 打不打、shared_win 贏了算不算一起贏。
## relations＝兩國關係，鍵是「甲|乙」（兩個 id 照字母序）；沒寫＝中立。


static func data() -> Dictionary:
	return {
		"polities": {
			"feudal": {"name": "封建"},
			"nomad": {"name": "遊牧"},
			"freeport": {"name": "自由都市"},
			"modern": {"name": "現代"},
			"utopia": {"name": "烏托邦"},
		},
		"factions": {
			"xuangui": {"name": "玄圭王庭", "polity": "feudal", "tech": ["relic"], "paths": ["frost", "sand"], "color": "#9B4DFF", "emblem": "notched_slab"},
			"shuangji": {"name": "霜脊盟", "polity": "feudal", "tech": ["relic", "bio"], "paths": ["frost", "storm"], "color": "#25C6F0", "emblem": "ridge"},
			"chenyuan": {"name": "沉淵諸城", "polity": "feudal", "tech": ["made", "bio"], "paths": ["tide", "blight"], "color": "#FF8A1F", "emblem": "drop_down"},
			"jinshi": {"name": "燼誓教團", "polity": "feudal", "tech": ["relic"], "paths": ["ember", "sand"], "color": "#E03A3A", "emblem": "triangle_down"},
			"zhuchao": {"name": "逐潮諸帳", "polity": "nomad", "tech": ["bio"], "paths": ["blight", "storm"], "color": "#8CD623", "emblem": "crescent_hook"},
			"shihai": {"name": "拾骸船團", "polity": "nomad", "tech": ["made"], "paths": ["sand", "ember"], "color": "#FFD400", "emblem": "cross"},
			"jiumen": {"name": "九門同盟", "polity": "freeport", "tech": ["made", "bio", "relic"], "paths": ["storm", "tide"], "color": "#F03CB4", "emblem": "gate"},
			"tielv": {"name": "鐵律聯邦", "polity": "modern", "tech": ["made"], "paths": ["storm", "ember"], "color": "#2F6BFF", "emblem": "bars"},
			"lvqiong": {"name": "綠穹共和", "polity": "modern", "tech": ["made"], "paths": ["blight", "tide"], "color": "#14B88A", "emblem": "half_disc"},
			"jingyuan": {"name": "靜園", "polity": "utopia", "tech": ["relic"], "paths": ["frost", "storm"], "color": "#F4F4FF", "emblem": "ring"},
		},
		"stances": {
			"war": {"name": "交戰", "hostile": true, "shared_win": false},
			"feud": {"name": "結怨（還沒開打）", "hostile": false, "shared_win": false},
			"ally": {"name": "同盟", "hostile": false, "shared_win": true},
		},
		"relations": {
			"tielv|xuangui": {"stance": "feud"},  # 砥原
			"chenyuan|lvqiong": {"stance": "feud"},  # 底燈城的下潛權
			"shuangji|zhuchao": {"stance": "feud"},  # 冰嶺獵場
		},
	}
