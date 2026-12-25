extends RefCounted
## 測試專用：同一個 SimWorld 換上慢版的格與各系統來推進，給 cases_neighbors 與 tools/compare.gd 逐 tick 比 digest。

const SimWorld = preload("res://sim/sim_world.gd")
const RefGrid = preload("res://tests/ref/ref_grid.gd")
const RefMovement = preload("res://tests/ref/ref_movement.gd")
const RefCombat = preload("res://tests/ref/ref_combat.gd")
const RefEnemyAI = preload("res://tests/ref/ref_enemy_ai.gd")
const SkillAI = preload("res://sim/skill_ai.gd")
const Skills = preload("res://sim/skills.gd")
const Statuses = preload("res://sim/statuses.gd")
const Zones = preload("res://sim/zones.gd")
const Objectives = preload("res://sim/objectives.gd")


static func create(defs: Dictionary, switches: Dictionary, scenario: Dictionary):
	var world = SimWorld.create(defs, switches, scenario)
	for k in range(world.grids.size()):
		var slow = RefGrid.new(world.cfg)
		for flags in ["solid", "blocks_fire", "cover", "occupant"]:
			slow.set(flags, world.grids[k].get(flags))
		world.grids[k] = slow
		world.pathfinders[k].grid = slow
	world.grid = world.grids[0]
	return world


## 與 SimWorld.step 同順序，只換掉改快過的三個系統。
static func step(world) -> void:
	RefEnemyAI.step(world)
	if world.powered:
		SkillAI.step(world)
		Statuses.step(world)
		Skills.step(world)
		Zones.step(world)
	RefMovement.step(world)
	RefCombat.step(world)
	Objectives.step(world)
	world.settle()
