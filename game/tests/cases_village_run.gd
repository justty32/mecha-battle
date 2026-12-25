extends RefCounted
## T29 村莊整場：兩方都交給 AI 打，招真的放、狀態真的出現，兩次跑結果相同；拿掉招就看得出差別。

const SimWorld = preload("res://sim/sim_world.gd")
const Scenarios = preload("res://data/scenarios.gd")

const LIMIT_S := 120


func run(_name: String, ctx: Dictionary) -> String:
	var first: Dictionary = _battle(ctx, true)
	for team in [0, 1]:
		if not first.casters.has(team):
			return "%d 秒內第 %d 方沒放過招" % [LIMIT_S, team]
	for status_id in ["slow", "frozen", "shock"]:
		if not first.statuses.has(status_id):
			return "整場沒人中過 %s，只有 %s" % [status_id, first.statuses.keys()]
	if first.digest != _battle(ctx, true).digest:
		return "同一場跑兩次結果不同"
	var plain: Dictionary = _battle(ctx, false)
	if not plain.casters.is_empty() or plain.statuses.has("shock"):
		return "拿掉招之後還有人放招"
	return ""


func _battle(ctx: Dictionary, armed: bool) -> Dictionary:
	var scenario: Dictionary = Scenarios.make("village")
	scenario["sides"] = [{"control": "ai"}, {"control": "ai"}]
	if not armed:
		for unit in scenario.units:
			unit["skills"] = []
	var world = SimWorld.create(ctx.defs, ctx.switches, scenario)
	var out: Dictionary = {"casters": {}, "statuses": {}}
	var teams: Dictionary = {}
	for unit in world.units:
		teams[unit.id] = unit.team
	while world.winner == -1 and world.tick < LIMIT_S * int(world.cfg.tick_hz):
		world.step()
		for event in world.take_events():
			if event.type == "skill":
				out.casters[teams[event.id]] = true
		for unit in world.units:
			for status_id in unit.statuses:
				out.statuses[status_id] = true
	out["digest"] = world.digest()
	return out
