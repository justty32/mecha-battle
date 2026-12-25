extends SceneTree
## 3D 每幀毫秒與繪製次數（由 dev/bench.sh 3d 在 xvfb 裡啟動）。只量畫、不貼到視窗。
## 用法：--path game --script res://tools/bench3d.gd -- [--map=WxH] [--cap=秒]

const Fixture = preload("res://tools/bench_fixture.gd")
const WorldView3D = preload("res://view3d/world_view3d.gd")
const Mats = preload("res://view3d/materials3d.gd")

const REPS := 3
const WARM := 30
const FRAMES := 90

var _map := Vector2i(128, 96)
var _cap: float = 15.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			var value: String = arg.get_slice("=", 1)
			_map = Vector2i(value.get_slice("x", 0).to_int(), value.get_slice("x", 1).to_int())
		elif arg.begins_with("--cap="):
			_cap = arg.get_slice("=", 1).to_float()
	_run()


static func _median(values: Array) -> float:
	var sorted: Array = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]


func _run() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("BENCH FAIL headless 沒有畫面")
		quit(1)
		return
	var shots_dir: String = ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir().path_join(".local/tmp/bench")
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	for n in [40, 150, 600]:
		for camera in ["default", "fit"]:
			var world = Fixture.battle(n, _map, "contact")
			world.step()  # 第一個 tick 冷卻都是 0：開火最多的一幀
			var events: Array = world.take_events()
			var view = WorldView3D.new()
			root.add_child(view)
			view.clock = {"paused": true, "speed": 1.0, "step_requests": 0, "alpha": 1.0}
			view.world = world
			view.set_process(false)
			view.proj.apply_preset("persp55")
			if camera == "fit":
				var box := Rect2(world.units[0].pos, Vector2.ZERO)
				for unit in world.units:
					box = box.expand(unit.pos)
				view.proj.focus = box.get_center()
				view.proj.distance = maxf(28.0, maxf(box.size.x * 0.9, box.size.y * 1.6))
			view.sync_now(1.0)
			# 要走真的幀：引擎在幀與幀之間才把「先頂著用」的通用著色器換成編好的，只 force_draw 會量到換之前的（慢好幾倍）。
			for frame in range(WARM):
				await process_frame
			var frame_ms: Array = []
			var sync_ms: Array = []
			var gpu_ms: Array = []
			var shot_ms: Array = []
			var done: int = FRAMES
			for rep in range(REPS):
				var sync: float = 0.0
				var draw: float = 0.0
				var gpu: float = 0.0
				var began: int = Time.get_ticks_usec()
				var count: int = 0
				while count < FRAMES and (count == 0 or Time.get_ticks_usec() - began < _cap * 1e6):
					var t: int = Time.get_ticks_usec()
					view.sync_now(1.0)
					var mid: int = Time.get_ticks_usec()
					RenderingServer.force_draw(false)
					draw += (Time.get_ticks_usec() - mid) / 1000.0
					sync += (mid - t) / 1000.0
					gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
					count += 1
				done = mini(done, count)
				sync_ms.append(sync / count)
				frame_ms.append((sync + draw) / count)
				gpu_ms.append(gpu / count)
				var t0: int = Time.get_ticks_usec()
				view.push_events(events)
				shot_ms.append((Time.get_ticks_usec() - t0) / 1000.0)
				if rep < REPS - 1:
					view.tracers.clear()
			# 繪製次數要在主迴圈真的畫過一幀後讀。
			for frame in range(5):
				await process_frame
			await RenderingServer.frame_post_draw
			var calls: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var objects: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
			root.get_texture().get_image().save_png(shots_dir.path_join("3d-%d-%s.png" % [n, camera]))
			# 帶著剛開火的曳光彈再量一次（曳光是逐發畫的）。
			view.sync_now(1.0)
			var t1: int = Time.get_ticks_usec()
			for frame in range(10):
				view.sync_now(1.0)
				RenderingServer.force_draw(false)
			var firing: float = (Time.get_ticks_usec() - t1) / 10000.0
			var meshes: int = view.find_child("Units", true, false).find_children("*", "MeshInstance3D", true, false).size()
			print("BENCH 3D n=%d camera=%s distance=%.0f frame_ms=%.2f sync_ms=%.2f gpu_ms=%.2f draw_calls=%d objects=%d meshes_per_unit=%.1f shots=%d push_events_ms=%.2f firing_frame_ms=%.2f frames=%d%s on %s" % [
				n, camera, view.proj.distance, _median(frame_ms), _median(sync_ms), _median(gpu_ms), calls, objects,
				float(meshes) / n, events.filter(func(e): return e.type == "shot").size(), _median(shot_ms),
				firing, done, " 太慢，已停" if done < FRAMES else "", RenderingServer.get_video_adapter_name()])
			print("BENCH load=%s" % FileAccess.open("/proc/loadavg", FileAccess.READ).get_line())
			root.remove_child(view)
			view.free()
	Mats.clear_cache()
	quit(0)
