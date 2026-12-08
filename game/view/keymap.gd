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


static func switch_key(code: int) -> String:
	for key in Switches.data():
		var hotkey: String = Switches.data()[key].hotkey
		if not hotkey.is_empty() and code == hotkey.unicode_at(0):
			return key
	return ""
