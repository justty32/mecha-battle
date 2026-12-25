extends SceneTree
## 長比對（手動跑）：很多個種子、每個幾百 tick，新版和慢版逐 tick 比 digest 與事件。
## 用法：--headless --path game --script res://tools/compare.gd -- [--from=1] [--seeds=20] [--ticks=300] [--n=0（0＝30–150 輪流）]
## 不同就印 COMPARE FAIL、exit 1。改了 sim 的移動、推擠、戰鬥、索敵、格子之後跑。

const Scenes = preload("res://tests/ref/ref_scenes.gd")


func _init() -> void:
	var want: Dictionary = {"--from": 1, "--seeds": 20, "--ticks": 300, "--n": 0}
	for arg in OS.get_cmdline_user_args():
		want[arg.get_slice("=", 0)] = arg.get_slice("=", 1).to_int()
	var fails: int = 0
	for number in range(want["--from"], want["--from"] + want["--seeds"]):
		var count: int = want["--n"] if want["--n"] > 0 else 30 + number * 37 % 121
		var map := Vector2i(16 + number * 5 % 25, 14 + number * 3 % 15)
		var began: int = Time.get_ticks_msec()
		var wrong: String = Scenes.compare(number, count, map, want["--ticks"])
		fails += 0 if wrong == "" else 1
		print("COMPARE %s seed=%d n=%d map=%dx%d ticks=%d ms=%d %s" % ["OK" if wrong == "" else "FAIL",
			number, count, map.x, map.y, want["--ticks"], Time.get_ticks_msec() - began, wrong])
	print("COMPARE DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)
