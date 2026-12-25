extends RefCounted
## 直接比對按鍵碼；X 為停止（S 保留給鏡頭）。

const Switches = preload("res://data/switches.gd")
const ACTIONS = {
	KEY_SPACE: "pause", KEY_PERIOD: "step", KEY_MINUS: "slower",
	KEY_EQUAL: "faster", KEY_B: "build", KEY_ESCAPE: "cancel",
	KEY_F1: "debug", KEY_F2: "preset", KEY_F3: "occluded",
	KEY_BRACKETLEFT: "angle_down", KEY_BRACKETRIGHT: "angle_up",
	KEY_R: "restart", KEY_X: "stop",
	KEY_F4: "view_toggle", KEY_Q: "rot_left", KEY_E: "rot_right",
	KEY_HOME: "cam_reset", KEY_PAGEUP: "alt_up", KEY_PAGEDOWN: "alt_down",
}
const PAN_LEFT = [KEY_A, KEY_LEFT]
const PAN_RIGHT = [KEY_D, KEY_RIGHT]
const PAN_UP = [KEY_W, KEY_UP]
const PAN_DOWN = [KEY_S, KEY_DOWN]


static func action(code: int) -> String:
	return ACTIONS.get(code, "")


## 數字鍵單按是選招，開關要加 Ctrl。
static func switch_key(code: int, ctrl: bool) -> String:
	if not ctrl:
		return ""
	for key in Switches.data():
		var hotkey: String = Switches.data()[key].hotkey
		if not hotkey.is_empty() and code == hotkey.unicode_at(0):
			return key
	return ""


static func switch_label(hotkey: String) -> String:
	return "Ctrl+" + hotkey


## 數字鍵 1–9 選第幾招（從 0 起）；不是就回 -1。
static func skill_index(code: int, ctrl: bool) -> int:
	return code - KEY_1 if not ctrl and code >= KEY_1 and code <= KEY_9 else -1


## 第幾招顯示的按鍵；沒有數字鍵的是空字串，只能用點的。
static func skill_label(index: int) -> String:
	return str(index + 1) if KEY_1 + index <= KEY_9 else ""
