extends RefCounted
## T12 只檢查場景對帳與重設；不進場景樹、不驗繪製結果。

const Scene3 = preload("res://view3d/world_view3d.gd")
const Cmds = preload("res://view/commands.gd")
const EMPTY_COUNT: int = 0


func run(name: String, ctx: Dictionary) -> String:
	if name != "T12":
		return "SKIP:非 T12"
	var factory: Variant = load("res://sim/sim_world.gd")
	if factory == null or not factory.can_instantiate():
		return "世界腳本無法載入"
	var view: Scene3 = Scene3.new()
	var result: String = _scene(view, factory, ctx)
	view.free()
	return result


func _scene(view: Scene3, factory: Variant, ctx: Dictionary) -> String:
	var world: Variant = factory.create(ctx["defs"].duplicate(true),
		ctx["switches"].duplicate(true), ctx["scenario"].duplicate(true))
	view.world = world
	if view.is_inside_tree():
		return "測試場景不應進樹"
	view.sync_now(1.0)
	var failure: String = _counts(view, world)
	if not failure.is_empty():
		return "初建：" + failure
	# 預設場景先跑一秒；每次對帳後核對真正的子節點與 id。
	for tick in range(int(world.cfg.tick_hz)):
		world.step()
		view.push_events(world.take_events())
		view.sync_now(0.5)
		failure = _counts(view, world)
		if not failure.is_empty():
			return "推進後：" + failure
	# 以同一世界的公開資料安排近距離交火，由模擬處理真正陣亡與移除。
	var initial_count: int = world.units.size()
	var victim: Variant = world.units[0]
	var enemy: Variant = null
	for unit in world.units:
		if unit.get("team") != victim.get("team"):
			enemy = unit
			break
	if enemy == null:
		return "預設場景缺少敵方"
	world.cfg["enemy_mode"] = "hold"
	victim.hp = 1
	victim.pos = Vector2(world.grid.w, world.grid.h) * 0.5
	enemy.pos = victim.pos + Vector2.RIGHT * float(world.cfg.weapons["melee"]["range"])
	for unit in [victim, enemy]:
		unit.prev_pos = unit.pos
		unit.order = {}
		unit.path.clear()
		unit.path_i = 0
		for weapon in unit.weapons:
			weapon["cd_left"] = 0
	var victim_id: int = int(victim.get("id"))
	var victim_node: WeakRef = weakref(view.get_node("Units/Unit_%d" % victim_id))
	for tick in range(int(world.cfg.tick_hz) * 2):
		world.step()
		view.push_events(world.take_events())
		view.sync_now(1.0)
		failure = _counts(view, world)
		if not failure.is_empty():
			return "交火後：" + failure
		if not world.units_by_id.has(victim_id):
			break
	if world.units.size() >= initial_count or world.units_by_id.has(victim_id):
		return "近距離交火未產生預期陣亡"
	if victim_node.get_ref() != null:
		return "陣亡後仍保留單位節點"
	# 同一 T12 覆蓋 path_epoch 對帳，經共用命令移除既有建築。
	var building_count: int = world.buildings.size()
	if building_count == 0:
		return "預設場景缺少建築"
	var building: Variant = world.buildings[0]
	var building_node: WeakRef = weakref(view.get_node("Buildings/Building_%d" % int(building.get("id"))))
	Cmds.remove_at_cell(world, null, {"paused": false}, building.get("cell"))
	world.step()
	view.sync_now(1.0)
	if world.buildings.size() != building_count - 1 or building_node.get_ref() != null:
		return "移除建築後未重對帳"
	failure = _counts(view, world)
	if not failure.is_empty():
		return "建築變動：" + failure
	view.selection.choose([world.units[0].get("id")])
	view.placement = {"kind": "wall", "cell": Vector2i.ZERO, "ok": true}
	view.box_rect = Rect2(Vector2.ZERO, Vector2.ONE)
	view.push_events([{"type": "shot", "from": victim.pos, "to": enemy.pos}])
	view.sync_now(1.0)
	var old_nodes: Array[WeakRef] = _remember_nodes(view)
	var old_proj: Variant = view.proj
	var replacement: Variant = factory.create(ctx["defs"].duplicate(true),
		ctx["switches"].duplicate(true), ctx["scenario"].duplicate(true))
	view.world = replacement
	if view.counts() != {"units": EMPTY_COUNT, "buildings": EMPTY_COUNT}:
		return "換世界時未立即清表"
	for ref in old_nodes:
		if ref.get_ref() != null:
			return "換世界後仍保留舊節點"
	if not view.selection.ids.is_empty() or not view.tracers.is_empty():
		return "換世界後殘留選取或曳光"
	if not view.placement.is_empty() or view.box_rect.has_area():
		return "換世界後殘留預覽或框選"
	if view.proj == old_proj or view.proj.map_size != Vector2(replacement.grid.w, replacement.grid.h):
		return "換世界後未建立新鏡頭"
	view.sync_now(1.0)
	failure = _counts(view, replacement)
	if not failure.is_empty():
		return "換世界後：" + failure
	view.reset_world()
	if view.counts() != {"units": EMPTY_COUNT, "buildings": EMPTY_COUNT}:
		return "reset_world 未清表"
	view.sync_now(1.0)
	failure = _counts(view, replacement)
	if not failure.is_empty():
		return "重建後：" + failure
	view.world = null
	view.sync_now(1.0)
	if view.counts() != {"units": EMPTY_COUNT, "buildings": EMPTY_COUNT} or view.proj != null:
		return "清除世界後殘留節點或鏡頭"
	return ""


func _counts(view: Scene3, world: Variant) -> String:
	var actual: Dictionary = view.counts()
	if int(actual["units"]) != world.units.size() or int(actual["buildings"]) != world.buildings.size():
		return "節點數 %s 不符單位 %d／建築 %d" % [actual, world.units.size(), world.buildings.size()]
	for entry in [["Units", "Unit", world.units], ["Buildings", "Building", world.buildings]]:
		var container: Node = view.get_node(entry[0])
		var items: Array = entry[2]
		if container.get_child_count() != items.size():
			return "%s 實際子節點數不符" % entry[0]
		for item in items:
			if container.get_node_or_null("%s_%d" % [entry[1], int(item.get("id"))]) == null:
				return "%s 缺少 id %d" % [entry[0], int(item.get("id"))]
	return ""


func _remember_nodes(view: Scene3) -> Array[WeakRef]:
	var refs: Array[WeakRef] = []
	for label in ["Units", "Buildings", "Ground", "Markers"]:
		for child in view.get_node(label).get_children():
			refs.append(weakref(child))
	return refs
