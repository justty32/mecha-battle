extends RefCounted
## 玩法實驗開關。data()：鍵 → {default, label, hotkey}，列舉型另有 values。
## hotkey 為數字鍵字串 "1"–"9"；"" ＝無熱鍵（只在本檔改預設值）。
## defaults()：鍵 → 預設值（建世界時與 defs 合併成 cfg，兩者鍵不重疊）。


static func data() -> Dictionary:
	return {
		"orders_while_paused": {"default": true, "label": "暫停中可下令", "hotkey": "1"},
		"fire_while_moving": {"default": true, "label": "移動中可開火", "hotkey": "2"},
		"auto_chase": {"default": false, "label": "自動追擊", "hotkey": "3"},
		"cover_enabled": {"default": true, "label": "掩護減傷", "hotkey": "4"},
		"buildings_block_fire": {"default": true, "label": "建築擋火線", "hotkey": "5"},
		"suppression_enabled": {"default": false, "label": "壓制", "hotkey": "6"},
		"win_mode": {"default": "annihilate", "label": "勝利條件", "hotkey": "7", "values": ["annihilate", "points"]},
		"enemy_mode": {"default": "advance", "label": "敵方行為", "hotkey": "8", "values": ["advance", "hold", "player"]},
		"auto_pause_on_contact": {"default": false, "label": "接敵自動暫停", "hotkey": "9"},
		"friendly_push": {"default": true, "label": "友軍互推", "hotkey": ""},
		"interpolate": {"default": true, "label": "畫面內插", "hotkey": ""},
	}


static func defaults() -> Dictionary:
	var out: Dictionary = {}
	var d: Dictionary = data()
	for k in d:
		out[k] = d[k]["default"]
	return out
