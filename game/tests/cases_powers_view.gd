extends RefCounted
## T28 靈能、狀態、區域、放招的畫面：3D 數節點、2D 數圖元；資料直接填，不靠模擬算出來。

const SimWorld = preload("res://sim/sim_world.gd")
const Scene3 = preload("res://view3d/world_view3d.gd")
const View2 = preload("res://view/world_view.gd")
const Powers = preload("res://view/draw_powers.gd")
const DrawList = preload("res://view/draw_list.gd")
const Elements = preload("res://data/elements.gd")

const CLOCK := {"paused": true, "speed": 1.0, "step_requests": 0, "alpha": 1.0}
const SLOW := {"slow": {"left": 90, "hurt": 0.0, "next": 0}}


func run(_name: String, ctx: Dictionary) -> String:
	for part: Callable in [_color_case, _still_case, _status_case, _zone_case, _energy_case, _aim_case, _cast_case]:
		var flat: Node2D = View2.new()
		var deep: Scene3 = Scene3.new()
		for view in [flat, deep]:
			view.clock = CLOCK
			view.world = _world(ctx)
		var reason: String = part.call(ctx, flat, deep)
		flat.free()
		deep.free()
		if reason != "":
			return reason
	return ""


func _world(ctx: Dictionary):
	var units: Array = [{"team": 0, "kind": "medium", "core": "major_clean", "skills": ["arc", "frost_nail"], "pos": Vector2(5.5, 5.5)}]
	for x in [9.5, 11.5, 13.5]:
		units.append({"team": 1, "kind": "light", "pos": Vector2(x, 5.5)})
	return SimWorld.create(ctx.defs, ctx.switches, {"units": units})


## 2D 這一幀的圖元（右欄不算）。
func _prims(view: Node2D) -> Array:
	return DrawList.build(view.world, CLOCK, view.proj, view.selection,
		{"effects": view.effects, "tracers": view.tracers, "hud_lines": PackedStringArray()})


## 3D 這一幀的圖塊節點；what 是網格類別，空＝全部。
func _nodes(view: Scene3, what: String = "") -> int:
	view.sync_now(1.0)
	var root: Node = view.get_node_or_null("Powers")
	if root == null:
		return 0
	return root.get_children().filter(func(node: Node) -> bool: return what == "" or node.mesh.get_class() == what).size()


func _colored(prims: Array, color: Color) -> int:
	return prims.filter(func(p: Dictionary) -> bool: return p.get("stroke") == color or p.get("fill") == color or p.get("color") == color).size()


func _color_case(_ctx: Dictionary, flat: Node2D, _deep: Scene3) -> String:
	var elements: Dictionary = Elements.data().elements
	var cfg: Dictionary = flat.world.cfg
	for want in [
		[Powers.skill_color(cfg, "arc"), Color(elements.thunder.color)], [Powers.skill_color(cfg, "nobody"), Color.WHITE],
		[Powers.status_color(cfg, "slow"), Color(elements.ice.color)], [Powers.status_color(cfg, "suppressed"), Color.WHITE],
		[Powers.zone_color(cfg, _zone(1, Vector2.ZERO)), Color(elements.fire.color)],
		[Powers.zone_color(cfg, {"do": [], "skill": "frost_nail"}), Color(elements.ice.color)],
	]:
		if want[0] != want[1]:
			return "顏色該是 %s，卻是 %s" % [want[1], want[0]]
	return ""


## 沒有新東西的場景：不多節點、不多圖元，不認得的事件照樣不理。
func _still_case(ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	for view in [flat, deep]:
		view.world = SimWorld.create(ctx.defs, ctx.switches, ctx.scenario)
		view.push_events([{"type": "contact"}, {"type": "death", "id": 1}])
	if _nodes(deep) != 0 or deep.get_node_or_null("Powers") != null or not flat.effects.is_empty():
		return "預設場景多了節點或效果"
	for unit in flat.world.units:
		if not Powers.energy_bar(unit, Rect2(0, 0, 10, 2)).is_empty():
			return "舊機體畫了靈能條"
	return "" if (Powers.ground(flat.world, {}, 1.0) + Powers.top(flat.world, [], 1.0)).is_empty() else "預設場景多了圖塊"


func _status_case(_ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	var before: int = _prims(flat).size()
	if _nodes(deep) != 0:
		return "沒有狀態卻有環"
	for view in [flat, deep]:
		view.world.units[1].statuses = SLOW.duplicate(true)
	if _nodes(deep, "TorusMesh") != 1 or _nodes(deep) != 1 or _prims(flat).size() != before + 1:
		return "減速該剛好多一個環：3D %d、2D 多 %d" % [_nodes(deep), _prims(flat).size() - before]
	for view in [flat, deep]:
		view.world.units[1].statuses["burning"] = {"left": 9, "hurt": 0.0, "next": 1}
	var rings: Array = Powers.ground(flat.world, {}, 1.0)
	if _nodes(deep, "TorusMesh") != 2 or rings.size() != 2 or rings[1].r <= rings[0].r or rings[0].color == rings[1].color:
		return "兩個狀態該是兩個不同色、外面比較大的環"
	if _nodes(deep, "BoxMesh") != 0:
		return "只是減速卻畫了冰殼"
	for view in [flat, deep]:
		view.world.units[1].mods = {"act": [0.0, 0.0]}
	if _nodes(deep, "BoxMesh") != 13 or _prims(flat).size() != before + 3:
		return "凍結該多一個冰殼（一塊加十二條稜）：%d" % _nodes(deep, "BoxMesh")
	deep.world.units[1].alive = false
	return "" if _nodes(deep) == 0 else "死了還留著環或冰殼"


func _zone(id: int, pos: Vector2) -> Dictionary:
	return {"id": id, "pos": pos, "r": 2.0, "layer": 0, "team": -1, "owner": 0, "skill": "", "who": "all",
		"left": 31, "every": 30, "next": 0, "do": [{"op": "status", "id": "burning"}], "stay": {}}


func _zone_case(_ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	for view in [flat, deep]:
		view.world.zones = [_zone(1, Vector2(5, 9)), _zone(2, Vector2(12, 9))]
	for left in [2, 1]:
		var texts: Array = _prims(flat).filter(func(p: Dictionary) -> bool: return p.t == "text")
		if _nodes(deep, "CylinderMesh") != left or _nodes(deep, "TorusMesh") != left or texts.size() != left:
			return "%d 個區域該有 %d 個圓盤、邊與秒數" % [left, left]
		if texts[0].text != "2":
			return "剩 31 tick 該進位成 2 秒，卻是 " + texts[0].text
		for view in [flat, deep]:
			view.world.zones.pop_front()
	return "" if _nodes(deep) == 0 else "區域沒了還留著節點"


func _energy_case(_ctx: Dictionary, flat: Node2D, _deep: Scene3) -> String:
	var area: Rect2 = Rect2(10, 10, 40, 5)
	var caster = flat.world.units[0]
	caster.energy = caster.energy_max * 0.25
	var bars: Array = Powers.energy_bar(caster, area)
	if bars.size() != 2 or bars[1].area.size.x != 10.0 or bars[0].area.position.y < area.end.y:
		return "靈能四分之一該是血條下面、四分之一長的條：%s" % str(bars)
	var color: Color = bars[1].color
	if _colored(_prims(flat), color) != 1:
		return "只有一台有靈能，該剛好一條"
	caster.energy_max = 0.0
	return "" if _colored(_prims(flat), color) == 0 else "靈能上限 0 不該有靈能條"


func _aim_case(_ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	var skill_color: Color = Powers.skill_color(flat.world.cfg, "arc")
	for want in [["arc", 1, "", 2, skill_color], ["arc", 1, "range", 2, Color.RED], ["arc", 0, "", 1, skill_color], ["frost_nail", 1, "", 1, Color.WHITE]]:
		deep.selection.aim = {"skill": want[0], "caster": want[1], "target_id": 0, "pos": Vector2(9, 5), "why": want[2]}
		if _nodes(deep, "TorusMesh") != want[3]:
			return "%s 該有 %d 圈，卻是 %d" % [want, want[3], _nodes(deep, "TorusMesh")]
		var color: Color = Powers.ground(deep.world, deep.selection.aim, 1.0)[0].color
		if want[2] != "" and (color.r < 0.8 or color.g > 0.5):
			return "放不出去時該偏紅"
		if want[0] == "arc" and want[2] == "" and Color(color, 1.0) != skill_color:
			return "放得出去時該是招的顏色"
	var ring: Dictionary = Powers.ground(deep.world, deep.selection.aim, 1.0)[0]
	if ring.r != deep.world.cfg.skills.frost_nail.range:
		return "射程圈半徑不對：%s" % ring.r
	deep.selection.aim = {}
	return "" if _nodes(deep) == 0 else "不選招了還留著圈"


func _cast_case(ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	# 火爆這類圓形招還沒有，從原表借墜火看形狀。
	var chain: Dictionary = {"type": "skill", "id": 1, "skill": "arc", "from": Vector2(5.5, 5.5), "to": Vector2(9.5, 5.5), "target_id": 2, "hits": [2, 3, 4, 99]}
	for want in [["arc", "chain"], ["frost_nail", "beam"], ["fall_fire", "ring"]]:
		var made: Array = Powers.effects_of(flat.world, chain.merged({"skill": want[0]}, true))
		if made.size() != 1 or made[0].kind != want[1]:
			return "%s 該畫成 %s：%s" % [want[0], want[1], made]
	var before: int = _prims(flat).size()
	flat.push_events([chain])
	deep.push_events([chain])
	if deep.effects.size() != 1 or deep.effects[0].points.size() != 4:
		return "連鎖該經過施法者與三台，不存在的跳過"
	for i in range(3):
		var bolt: Array = Powers._jagged(deep.effects[0].points[i], deep.effects[0].points[i + 1])
		var middle: Array = bolt.slice(1, -1).map(func(p: Vector3) -> float: return p.z - 5.5)
		if bolt.size() < 4 or middle.min() >= -0.05 or middle.max() <= 0.05:
			return "第 %d 段不是鋸齒：%s" % [i, bolt]
	if _nodes(deep, "BoxMesh") < 6 or _prims(flat).size() < before + 6:
		return "連鎖三台畫得太少"
	for view in [flat, deep]:
		view._process(0.2)
		if view.effects.is_empty():
			return "0.2 秒就消失，看不清楚"
		view._process(0.2)
		if not view.effects.is_empty():
			return "0.4 秒後該消失"
	if _nodes(deep) != 0 or _prims(flat).size() != before:
		return "效果結束後留下東西"
	deep.push_events([{"type": "fizzle", "id": 1, "skill": "arc"}, {"type": "fizzle", "id": 99, "skill": "arc"}])
	if deep.effects.size() != 1 or deep.effects[0].kind != "puff" or _nodes(deep) == 0:
		return "落空該在施法者身上冒一次煙"
	# 重開：狀態、區域、效果、選招全都在場時換世界。
	deep.world.zones = [_zone(1, Vector2(5, 9))]
	deep.world.units[1].statuses = SLOW.duplicate(true)
	flat.push_events([chain])
	for view in [flat, deep]:
		view.selection.aim = {"skill": "arc", "caster": 1, "target_id": 0, "pos": Vector2(9, 5), "why": ""}
	deep.sync_now(1.0)
	var old: Array = deep.get_node("Powers").get_children().map(func(node: Node): return weakref(node))
	for view in [flat, deep]:
		view.world = _world(ctx)
		if not view.effects.is_empty() or not view.selection.aim.is_empty():
			return "重開後留著效果或選招"
	if deep.get_node_or_null("Powers") != null or old.any(func(ref) -> bool: return ref.get_ref() != null):
		return "重開後留著舊節點"
	return "" if _nodes(deep) == 0 else "重開後又長出東西"
