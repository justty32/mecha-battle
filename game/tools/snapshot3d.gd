extends SceneTree
## 3D 截圖入口骨架（由 dev/snapshot3d.ps1 啟動；未授權的方法在 ps1 就被拒絕，不會走到這裡）。
## 流程：依情境建世界 → 建 WorldView3D 掛到 root → 套鏡頭預設 → 等幾幀 → 存圖 → 下一張。
## 「怎麼出圖」只存在於 _save_image()；其餘與出圖方式無關。
## 用法：--path game --script res://tools/snapshot3d.gd -- --out <repo>/.local/snapshots3d --method=window [--wait-frames=N]

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const Scenario = preload("res://data/scenario.gd")
const D3 = preload("res://data/defs3d.gd")
const WorldView3D = preload("res://view3d/world_view3d.gd")
const Mats = preload("res://view3d/materials3d.gd")

const SCENES = ["start", "combat"]

var _output: String = ""
var _method: String = ""
var _wait: int = 0
var _jobs: Array = []
var _view = null
var _left: int = 0
var _fails: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var index: int = 0
	while index < args.size():
		if args[index] == "--out" and index + 1 < args.size():
			index += 1
			_output = args[index]
		elif args[index].begins_with("--method="):
			_method = args[index].trim_prefix("--method=")
		elif args[index].begins_with("--wait-frames="):
			_wait = maxi(1, int(args[index].trim_prefix("--wait-frames=")))
		else:
			push_error("SNAPSHOT3D: unknown argument: " + args[index])
			quit(1)
			return
		index += 1
	var repo: String = ProjectSettings.globalize_path("res://").replace("\\", "/").trim_suffix("/").get_base_dir()
	var expected: String = repo.path_join(".local/snapshots3d").simplify_path()
	_output = _output.replace("\\", "/").simplify_path().trim_suffix("/")
	if _method != "window" or _wait < 1 or _output.to_lower() != expected.to_lower():
		push_error("SNAPSHOT3D: use --out <repo>/.local/snapshots3d --method=window --wait-frames=N")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	for scene in SCENES:
		for preset in D3.data().camera.order:
			_jobs.append({"scene": scene, "preset": preset})
	_next_job()


func _process(_delta: float) -> bool:
	if _view == null:
		return false
	_left -= 1
	if _left > 0:
		return false
	var job: Dictionary = _jobs.pop_front()
	var name: String = "%s-%s" % [job.scene, job.preset]
	if _save_image(_output.path_join(name + ".png")):
		print("SNAPSHOT3D SAVED " + name)
	else:
		_fails += 1
	root.remove_child(_view)
	_view.free()
	_view = null
	_next_job()
	return false


func _next_job() -> void:
	if _jobs.is_empty():
		Mats.clear_cache()
		print("SNAPSHOT3D %s method=%s failures=%d" % ["OK" if _fails == 0 else "FAIL", _method, _fails])
		quit(_fails)
		return
	var job: Dictionary = _jobs[0]
	var defs: Dictionary = Defs.data()
	var world = load("res://sim/sim_world.gd").create(defs, Switches.defaults(), Scenario.data())
	if job.scene == "combat":
		# 與 2D 快照的 combat 同長：推進一段佔領時間，讓雙方接近交戰。
		for tick in range(int(round(defs.tick_hz * defs.points.capture_s))):
			world.step()
		world.take_events()
	_view = WorldView3D.new()
	_view.name = "WorldView3D"
	root.add_child(_view)
	_view.clock = {"paused": true, "speed": 1.0, "step_requests": 0, "alpha": 1.0}
	_view.world = world
	_view.proj.apply_preset(String(job.preset))
	_left = _wait


func _save_image(path: String) -> bool:
	# 唯一與出圖方式有關的一步；目前只有 window 法（需授權）。
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("SNAPSHOT3D: empty viewport image")
		return false
	return image.save_png(path) == OK
