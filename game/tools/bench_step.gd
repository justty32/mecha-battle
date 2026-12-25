extends RefCounted
## bench.gd 用：在外面照 SimWorld.step 的順序呼叫各系統並分開計時（verify 模式以 digest 證明同結果）。

const EnemyAI = preload("res://sim/enemy_ai.gd")
const Combat = preload("res://sim/combat.gd")
const Objectives = preload("res://sim/objectives.gd")
const Layers = preload("res://sim/layers.gd")
const Separation = preload("res://sim/separation.gd")
const SkillAI = preload("res://sim/skill_ai.gd")
const Skills = preload("res://sim/skills.gd")
const Statuses = preload("res://sim/statuses.gd")
const Zones = preload("res://sim/zones.gd")

const SUBS := ["layers", "gather", "velocity", "velocity_repath", "integrate", "separation", "finish", "muster", "contact", "combat_rest"]


static func ms(since: int) -> float:
	return (Time.get_ticks_usec() - since) / 1000.0


## 與 SimWorld.step 同順序；times 收各系統毫秒。
static func step(world, times: Dictionary, movement, split: bool = false, sabotage: bool = false) -> void:
	var start: int = Time.get_ticks_usec()
	var t: int = start
	if sabotage:
		Combat.step(world)  # 故意弄壞：順序錯（verify 必須變紅）
	EnemyAI.step(world)
	if world.powered:
		SkillAI.step(world)
		Statuses.step(world)
		Skills.step(world)
		Zones.step(world)
	times["ai"] = ms(t)
	t = Time.get_ticks_usec()
	if split:
		_movement_split(world, times, movement)
	else:
		movement.step(world)
	times["movement"] = ms(t)
	if split:
		t = Time.get_ticks_usec()
		world.near.muster(world)
		times["muster"] = ms(t)
		t = Time.get_ticks_usec()
		Combat._detect_contact(world)
		times["contact"] = ms(t)
	t = Time.get_ticks_usec()
	if not sabotage:
		Combat.step(world)
	times["combat"] = ms(t)
	if split:
		t = Time.get_ticks_usec()
		Combat._detect_contact(world)
		times["combat_rest"] = times["combat"] - ms(t) - times["muster"]
	t = Time.get_ticks_usec()
	Objectives.step(world)
	times["objectives"] = ms(t)
	t = Time.get_ticks_usec()
	world.settle()
	times["cleanup"] = ms(t)
	times["total"] = ms(start)


## 與 Movement.step 同順序，逐段計時。
static func _movement_split(world, times: Dictionary, mv) -> void:
	for key in SUBS.slice(0, 7):
		times[key] = 0.0
	var units: Array = world.units
	var near = world.near
	var t: int = Time.get_ticks_usec()
	for unit in units:
		if unit.alive:
			Layers.tick(world, unit)
	times["layers"] = ms(t)
	t = Time.get_ticks_usec()
	near.gather(world)
	times["gather"] = ms(t)
	var velocities := PackedVector2Array()
	velocities.resize(units.size())
	for i in range(units.size()):
		var unit = units[i]
		unit.prev_pos = unit.pos
		if unit.alive and not unit.order.is_empty():
			var before: int = unit.last_repath_tick
			t = Time.get_ticks_usec()
			velocities[i] = mv._velocity(world, unit, i)
			times["velocity" if unit.last_repath_tick == before else "velocity_repath"] += ms(t)
	t = Time.get_ticks_usec()
	mv._advance(world, velocities)
	times["integrate"] = ms(t)
	t = Time.get_ticks_usec()
	Separation.step(world)
	times["separation"] = ms(t)
	t = Time.get_ticks_usec()
	for i in range(units.size()):
		if units[i].alive and not units[i].order.is_empty():
			mv._finish(world, units[i], i)
	times["finish"] = ms(t)
