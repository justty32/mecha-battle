extends RefCounted
## 戰場規模。加一列＝多一級；數字是佔位，可調（啟示錄級到底幾台還沒定）。
## map＝一區的地圖格數；zones＝分成幾區 [少, 多]；sides＝最多幾方；per_side＝一區裡每方台數 [少, 多]；
## massives＝巨體上限；cam_far＝鏡頭最遠；draw＝畫法：full 每台照畫、instanced 合批。


static func data() -> Dictionary:
	return {
		"scales": {
			"small": {"name": "小衝突", "map": Vector2i(48, 32), "zones": [1, 1], "sides": 3, "per_side": [5, 20], "massives": 0, "cam_far": 60.0, "draw": "full"},
			"medium": {"name": "會戰一角", "map": Vector2i(72, 48), "zones": [1, 3], "sides": 3, "per_side": [20, 60], "massives": 1, "cam_far": 90.0, "draw": "full"},
			"large": {"name": "大會戰", "map": Vector2i(96, 64), "zones": [6, 12], "sides": 4, "per_side": [10, 20], "massives": 1, "cam_far": 120.0, "draw": "full"},
			"apocalypse": {"name": "啟示錄", "map": Vector2i(256, 192), "zones": [3, 5], "sides": 4, "per_side": [15, 300], "massives": 3, "cam_far": 320.0, "draw": "instanced"},
		},
	}
