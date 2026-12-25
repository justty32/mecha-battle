extends RefCounted
## T28 靈能、狀態、區域、放招的畫面：3D 數節點、2D 數圖元；資料直接填，不靠模擬算出來。

const SimWorld = preload("res://sim/sim_world.gd")
const Scene3 = preload("res://view3d/world_view3d.gd")
const View2 = preload("res://view/world_view.gd")
const Powers = preload("res://view/draw_powers.gd")
const Feed = preload("res://view/power_feed.gd")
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
		{"spells": view.spells, "tracers": view.tracers, "hud_lines": PackedStringArray()})


## 3D 這一幀的節點數（一個項目一個）。
func _nodes(view: Scene3) -> int:
	view.sync_now(1.0)
	var root: Node = view.get_node_or_null("Powers")
	return 0 if root == null else root.get_child_count()


## 3D 目前最後一個節點的外框（格）。
func _box(view: Scene3) -> AABB:
	return view.get_node("Powers").get_child(-1).mesh.get_aabb()


func _colored(prims: Array, color: Color) -> int:
	return prims.filter(func(p: Dictionary) -> bool: return p.get("stroke") == color or p.get("fill") == color or p.get("color") == color).size()


func _color_case(_ctx: Dictionary, flat: Node2D, _deep: Scene3) -> String:
	var elements: Dictionary = Elements.data().elements
	var cfg: Dictionary = flat.world.cfg
	for want in [
		[Feed.skill_color(cfg, "arc"), Color(elements.thunder.color)], [Feed.skill_color(cfg, "nobody"), Color.WHITE],
		[Feed.status_color(cfg, "slow"), Color(elements.ice.color)], [Feed.status_color(cfg, "suppressed"), Color.WHITE],
		[Feed.zone_color(cfg, _zone(1, Vector2.ZERO)), Color(elements.fire.color)],
		[Feed.zone_color(cfg, {"do": [], "skill": "frost_nail"}), Color(elements.ice.color)],
	]:
		if want[0] != want[1]:
			return "顏色該是 %s，卻是 %s" % [want[1], want[0]]
	return ""


## 沒有新東西的場景：不多節點、不多圖元，不認得的事件照樣不理。
func _still_case(ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	for view in [flat, deep]:
		view.world = SimWorld.create(ctx.defs, ctx.switches, ctx.scenario)
		view.push_events([{"type": "contact"}, {"type": "death", "id": 1}])
	if _nodes(deep) != 0 or deep.get_node_or_null("Powers") != null or not flat.spells.is_empty():
		return "預設場景多了節點或效果"
	for unit in flat.world.units:
		if not Powers.energy_bar(unit, Rect2(0, 0, 10, 2)).is_empty():
			return "舊機體畫了靈能條"
	return "" if (Feed.ground(flat.world, flat.selection, null, 1.0) + Feed.statuses(flat.world, 1.0)).is_empty() else "預設場景多了項目"


func _status_case(_ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	var before: int = _prims(flat).size()
	if _nodes(deep) != 0:
		return "沒有狀態卻有環"
	for view in [flat, deep]:
		view.world.units[1].statuses = SLOW.duplicate(true)
	if _nodes(deep) != 1 or _prims(flat).size() != before + 1:
		return "減速該剛好多一個環：3D %d、2D 多 %d" % [_nodes(deep), _prims(flat).size() - before]
	var small: AABB = _box(deep)
	if small.size.y > 0.01:
		return "只是減速卻有立起來的東西"
	for view in [flat, deep]:
		view.world.units[1].statuses["burning"] = {"left": 9, "hurt": 0.0, "next": 1}
	var items: Array = Feed.statuses(flat.world, 1.0)
	if _nodes(deep) != 2 or _prims(flat).size() != before + 2 or items[0].color == items[1].color or _box(deep).size.x <= small.size.x:
		return "兩個狀態該是兩個不同色、外面比較大的環"
	for view in [flat, deep]:
		view.world.units[1].statuses = {"frozen": {"left": 90, "hurt": 0.0, "next": 0}}
	if _nodes(deep) != 1 or _box(deep).size.y < deep.world.units[1].height or _prims(flat).size() != before + 2:
		return "凍結該有罩住整台的殼"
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
		if _nodes(deep) != left or texts.size() != left:
			return "%d 個區域該有 %d 個圓盤與秒數" % [left, left]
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


## 每列：招、施放者、原因、選取、該有幾圈（射程＋範圍）。
func _aim_case(_ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	for want in [["arc", 1, "", [1], 2], ["arc", 0, "range", [1], 2], ["arc", 0, "range", [1, 2], 2], ["frost_nail", 1, "", [1], 1], ["frost_nail", 0, "aim", [2], 0]]:
		for view in [flat, deep]:
			view.selection.ids = want[3]
			view.selection.aim = {"skill": want[0], "caster": want[1], "target_id": 0, "pos": Vector2(9, 5), "why": want[2]}
		if _nodes(deep) != want[4]:
			return "%s 該有 %d 圈，卻是 %d" % [want, want[4], _nodes(deep)]
		var rings: Array = Feed.ground(flat.world, flat.selection, null, 1.0)
		if not rings.is_empty() and (rings[0].r != flat.world.cfg.skills[want[0]].range or rings[0].ok != (want[2] == "")):
			return "射程圈半徑或放不放得出不對：%s" % rings[0]
		if (_colored(_prims(flat), Powers.BAD) > 0) != (want[2] != "" and want[4] > 0):
			return "放不出去才該偏紅：%s" % [want]
	deep.selection.aim = {}
	return "" if _nodes(deep) == 0 else "不選招了還留著圈"


func _cast_case(ctx: Dictionary, flat: Node2D, deep: Scene3) -> String:
	# 三個形狀；id 4 已被打死、不在世界裡，位置只看 points。
	var chain: Dictionary = {"type": "skill", "id": 1, "skill": "arc", "from": Vector2(5.5, 5.5), "to": Vector2(9.5, 5.5),
		"target_id": 2, "hits": [2, 3, 99], "points": [Vector2(9.5, 5.5), Vector2(11.5, 5.5), Vector2(11.5, 9.5)]}
	for want in [["arc", "chain", 4], ["frost_nail", "target", 2], ["fall_fire", "circle", 1], ["nobody", "target", 2]]:
		var made: Array = Feed.spells_of(flat.world, chain.merged({"skill": want[0]}, true))
		if made.size() != 1 or made[0].shape != want[1] or made[0].points.size() != want[2]:
			return "%s 該是 %s、%d 個點：%s" % [want[0], want[1], want[2], made]
		deep.spells = made
		if _nodes(deep) != 1 or _box(deep).size.length() < 0.5:
			return "%s 在 3D 沒畫出來" % want[0]
	deep.spells = []
	var before: int = _prims(flat).size()
	flat.push_events([chain])
	deep.push_events([chain])
	for i in range(3):
		var bolt: Array = Powers.zigzag(deep.spells[0].points[i], deep.spells[0].points[i + 1])
		var start: Vector3 = bolt[0]
		var side: Vector3 = (bolt[-1] - start).cross(Vector3.UP).normalized()
		var off: Array = bolt.slice(1, -1).map(func(p: Vector3) -> float: return (p - start).dot(side))
		if bolt.size() < 5 or off.min() >= -0.05 or off.max() <= 0.05:
			return "第 %d 段不是鋸齒：%s" % [i, bolt]
	if _nodes(deep) != 1 or _box(deep).size.z < 4.0 or _prims(flat).size() < before + 6:
		return "連鎖沒畫到第三個落點"
	for view in [flat, deep]:
		view._process(0.2)
		if view.spells.size() != 1:
			return "0.2 秒就消失，看不清楚"
		view._process(0.2)
		if not view.spells.is_empty():
			return "0.4 秒後該消失"
	if _nodes(deep) != 0 or _prims(flat).size() != before:
		return "效果結束後留下東西"
	deep.push_events([{"type": "fizzle", "id": 1, "skill": "arc"}, {"type": "fizzle", "id": 99, "skill": "arc"}])
	if deep.spells.size() != 1 or deep.spells[0].shape != "fizzle" or _nodes(deep) != 1:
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
		if not view.spells.is_empty() or not view.selection.aim.is_empty():
			return "重開後留著效果或選招"
	if deep.get_node_or_null("Powers") != null or old.any(func(ref) -> bool: return ref.get_ref() != null):
		return "重開後留著舊節點"
	return "" if _nodes(deep) == 0 else "重開後又長出東西"
