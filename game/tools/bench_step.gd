extends RefCounted
## bench.gd 用：在外面照 SimWorld.step 的順序呼叫各系統並分開計時（verify 模式以 digest 證明同結果）。

const EnemyAI = preload("res://sim/enemy_ai.gd")
const Combat = preload("res://sim/combat.gd")
const Objectives = preload("res://sim/objectives.gd")
const Squads = preload("res://sim/squads.gd")
const Layers = preload("res://sim/layers.gd")
const Separation = preload("res://sim/separation.gd")
const SkillAI = preload("res://sim/skill_ai.gd")
const Skills = preload("res://sim/skills.gd")
const Statuses = preload("res://sim/statuses.gd")
const Zones = preload("res://sim/zones.gd")

const SUBS := ["layers", "velocity", "velocity_repath", "integrate", "push_out", "pairs", "finish", "contact", "combat_rest"]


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
		Combat._detect_contact(world)
		times["contact"] = ms(t)
	t = Time.get_ticks_usec()
	if not sabotage:
		Combat.step(world)
	times["combat"] = ms(t)
	if split:
		t = Time.get_ticks_usec()
		Combat._detect_contact(world)
		times["combat_rest"] = times["combat"] - ms(t)
	t = Time.get_ticks_usec()
	Objectives.step(world)
	times["objectives"] = ms(t)
	t = Time.get_ticks_usec()
	var survivors: Array = []
	for unit in world.units:
		if unit.alive:
			survivors.append(unit)
		else:
			world.units_by_id.erase(unit.id)
			Squads.bury(world, unit)
	world.units = survivors
	for unit in world.units:
		if unit.target_id != 0 and not world.units_by_id.has(unit.target_id):
			if unit.order.get("type", "") == "ATTACK":
				unit.stop()
			else:
				unit.target_id = 0
	world.tick += 1
	times["cleanup"] = ms(t)
	times["total"] = ms(start)


## 與 Movement.step 同順序，逐段計時。
static func _movement_split(world, times: Dictionary, mv) -> void:
	for key in SUBS.slice(0, 7):
		times[key] = 0.0
	var velocities: Dictionary = {}
	var t: int = Time.get_ticks_usec()
	for unit in world.units:
		if unit.alive:
			Layers.tick(world, unit)
	times["layers"] = ms(t)
	for unit in world.units:
		unit.prev_pos = unit.pos
		if unit.alive:
			var before: int = unit.last_repath_tick
			t = Time.get_ticks_usec()
			velocities[unit.id] = mv._velocity(world, unit)
			times["velocity" if unit.last_repath_tick == before else "velocity_repath"] += ms(t)
	t = Time.get_ticks_usec()
	for unit in world.units:
		if not unit.alive:
			continue
		var velocity: Vector2 = velocities[unit.id]
		var next: Vector2 = unit.pos + velocity * world.dt
		if Layers.grid_of(world, unit).segment_clear(unit.pos, next, unit.radius):
			unit.pos = next
		if not velocity.is_zero_approx():
			unit.facing = velocity.angle()
	times["integrate"] = ms(t)
	for _round in range(2):
		t = Time.get_ticks_usec()
		for unit in world.units:
			if unit.alive and not Separation._fixed(unit):
				unit.pos = Layers.grid_of(world, unit).push_out(unit.pos, unit.radius)
		times["push_out"] += ms(t)
		t = Time.get_ticks_usec()
		for i in range(world.units.size()):
			for j in range(i + 1, world.units.size()):
				Separation._resolve_pair(world, world.units[i], world.units[j])
		times["pairs"] += ms(t)
	t = Time.get_ticks_usec()
	for unit in world.units:
		if unit.alive:
			mv._finish(world, unit)
	times["finish"] = ms(t)
