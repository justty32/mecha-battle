extends RefCounted
## 測試專用的慢版對照：加速前（7ab0371）的原樣，每台比每台。不要跟著 sim/ 改快；規則真的改了才照改。
## 冷卻、索敵與命中依 id 順序結算；死亡立即停火，移除留給 tick 尾端。

const Layers = preload("res://sim/layers.gd")
const Statuses = preload("res://sim/statuses.gd")


static func step(world) -> void:
	for unit in world.units:
		if not unit.alive:
			continue
		unit.suppression = maxf(0.0, unit.suppression - world.cfg.suppression.decay_per_s * world.dt)
		for weapon in unit.weapons:
			weapon.cd_left = maxi(0, int(weapon.cd_left) - 1)
	_detect_contact(world)
	for unit in world.units:
		if not unit.alive:
			continue
		if not unit.statuses.is_empty() and Statuses.blocked(unit):
			continue
		var target = _select_target(world, unit)
		# 指定攻擊的追擊目標由指令保留，不能被臨時索敵覆寫。
		if unit.order.get("type", "") != "ATTACK":
			unit.target_id = target.id if target != null else 0
		if target == null:
			continue
		if Layers.shifting(unit) and not world.cfg.layers.fire_while_shifting:
			continue
		if not world.cfg.fire_while_moving and not unit.pos.is_equal_approx(unit.prev_pos):
			continue
		unit.facing = unit.pos.angle_to_point(target.pos)
		var distance: float = Layers.dist(unit, target)
		var multiplier: float = _cover_multiplier(world, unit.pos, target.pos, Layers.fire_layer(unit, target))
		for weapon in unit.weapons:
			var rule: Dictionary = world.cfg.weapons[weapon.kind]
			if not target.alive:
				break
			if weapon.cd_left > 0 or distance < rule.min_range or distance > rule.range:
				continue
			var cooldown: float = rule.cooldown_ticks
			if world.cfg.suppression_enabled and unit.suppression > world.cfg.suppression.threshold:
				cooldown *= world.cfg.suppression.cd_mult
			if not unit.statuses.is_empty():
				cooldown = Statuses.mod(unit, "cooldown", cooldown)
			weapon.cd_left = maxi(1, roundi(cooldown))
			var shot: Dictionary = {"type": "shot", "from": unit.pos, "to": target.pos, "weapon": weapon.kind}
			if Layers.count(world.cfg) > 1:
				shot["from_alt"] = unit.alt
				shot["to_alt"] = target.alt
			world.events.append(shot)
			hurt(world, target, rule.damage * multiplier)
			if world.cfg.suppression_enabled:
				target.suppression = minf(1.0, target.suppression + world.cfg.suppression.per_hit)


## 扣血的唯一入口（武器、技能、狀態、區域）：扣血、破冰、死亡事件；移除留給 tick 尾端。
static func hurt(world, target, amount: float) -> void:
	if not target.alive:
		return
	target.hp = maxf(0.0, target.hp - amount)
	if target.hp <= 0.0:
		target.alive = false
		world.events.append({"type": "death", "id": target.id})
	elif not target.statuses.is_empty():
		Statuses.on_damage(world, target, amount)


static func visible_enemies(world, unit) -> Array:
	var enemies: Array = []
	for other in world.units:
		if other.alive and world.hostile(unit.team, other.team):
			enemies.append(other)
	return enemies


static func in_range(world, unit, target) -> bool:
	if not Layers.can_engage(world, unit, target):
		return false
	var distance: float = Layers.dist(unit, target)
	for weapon in unit.weapons:
		var rule: Dictionary = world.cfg.weapons[weapon.kind]
		if distance >= rule.min_range and distance <= rule.range:
			return true
	return false


static func fire_clear(world, from: Vector2, to: Vector2, layer: int = 0) -> bool:
	if world.cfg.buildings_block_fire:
		var grid: Variant = world.grids[layer]
		for cell in grid.segment_cells(from, to):
			if grid.blocks_fire.get(cell, false):
				return false
	return true


static func _select_target(world, unit):
	if unit.order.get("type", "") == "ATTACK":
		var ordered = world.units_by_id.get(unit.order.target_id)
		if ordered != null and ordered.alive and in_range(world, unit, ordered) and fire_clear(world, unit.pos, ordered.pos, Layers.fire_layer(unit, ordered)):
			return ordered
	var nearest = null
	var best: float = INF
	for other in visible_enemies(world, unit):
		var distance: float = unit.pos.distance_squared_to(other.pos)
		if distance < best and in_range(world, unit, other) and fire_clear(world, unit.pos, other.pos, Layers.fire_layer(unit, other)):
			nearest = other
			best = distance
	return nearest


static func _cover_multiplier(world, from: Vector2, to: Vector2, layer: int = 0) -> float:
	if world.cfg.cover_enabled:
		var grid: Variant = world.grids[layer]
		for cell in grid.segment_cells(from, to):
			if grid.cover.get(cell, false) and grid.cell_center(cell).distance_to(to) <= world.cfg.combat.cover_dist:
				return world.cfg.combat.cover_mult
	return 1.0


static func _detect_contact(world) -> void:
	# 每個敵人首次進入玩家的任一武器射程時只通知一次。玩家方照場景的 sides，不受 enemy_mode 影響。
	for enemy in world.units:
		if not enemy.alive or world.contacted_enemies.has(enemy.id):
			continue
		for player in world.units:
			if player.alive and world.sides[player.team].control == "player" and world.hostile(player.team, enemy.team) and in_range(world, player, enemy):
				world.contacted_enemies[enemy.id] = true
				world.events.append({"type": "contact", "id": enemy.id})
				break
