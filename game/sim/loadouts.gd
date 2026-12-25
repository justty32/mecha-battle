extends RefCounted
## 機甲新表（data/mechs.gd 等）接進世界：場景單位可寫 loadout（一套配裝），也可直接寫 weapons、core、skills，直接寫的優先。
## 帶不帶得了只看兩個加總：武器 load ≤ 機體 load；技能 draw ≤ 核心 output。沒有「最多幾招」。
## 場景沒用到這些鍵、機體也都是 defs 的：什麼都不做，cfg 一格不多。

const Mechs = preload("res://data/mechs.gd")
const Skills = preload("res://data/skills.gd")
const StatusTable = preload("res://data/statuses.gd")
const Effects = preload("res://sim/effects.gd")

const KEYS: Array = ["loadout", "weapons", "core", "skills"]


## 把新表併進 world.cfg（同名時 cfg 原有的列優先，測試由此塞自己的列），並查過每台與場景自帶的區域。
## 對回 ""，錯回一句指出哪一台的話。要在算武器冷卻 tick 之前叫。
static func install(world, scenario: Dictionary) -> String:
	var spawns: Array = scenario.get("units", [])
	var fresh: bool = not scenario.get("zones", []).is_empty()
	for spawn in spawns:
		if KEYS.any(func(key: String) -> bool: return spawn.has(key)) or not world.cfg.frames.has(spawn.get("kind")):
			fresh = true
	if not fresh:
		return ""
	for tables in [Mechs.data(), Skills.data(), StatusTable.data()]:
		for table in tables:
			if not world.cfg.has(table):
				world.cfg[table] = {}
			world.cfg[table].merge(tables[table])
	for i in range(spawns.size()):
		var wrong: String = _check(world.cfg, spawns[i])
		if wrong != "":
			return "units[%d]：%s" % [i, wrong]
		var row: Dictionary = resolve(world.cfg, spawns[i])
		world.powered = world.powered or row.get("core", "") != ""
	for i in range(scenario.get("zones", []).size()):
		if not Effects.ops_ok(world.cfg, scenario.zones[i].do, "zone"):
			return "zones[%d].do 有還沒做的效果或查不到的狀態" % i
		world.powered = true
	return ""


## 展開 loadout：回新字典，場景的那份不動。沒寫 loadout 就原樣複製。
static func resolve(cfg: Dictionary, spawn: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if spawn.has("loadout"):
		var row: Dictionary = cfg.loadouts[spawn.loadout]
		out = {"kind": row.frame, "core": row.get("core", ""), "skills": row.skills.duplicate()}
		if row.has("weapons"):
			out["weapons"] = row.weapons.duplicate()
	out.merge(spawn, true)
	return out


static func _check(cfg: Dictionary, spawn: Dictionary) -> String:
	if spawn.has("loadout") and not cfg.loadouts.has(spawn.loadout):
		return "沒有配裝「%s」" % str(spawn.loadout)
	var row: Dictionary = resolve(cfg, spawn)
	if not cfg.frames.has(row.get("kind")):
		return "沒有機體「%s」" % str(row.get("kind"))
	var frame: Dictionary = cfg.frames[row.kind]
	var used: float = 0.0
	for id in row.get("weapons", frame.weapons):
		if not cfg.weapons.has(id):
			return "沒有武器「%s」" % str(id)
		used += cfg.weapons[id].get("load", 1)
	if frame.has("load") and used > frame.load:
		return "武器負載 %s 超過機體負載 %s" % [used, frame.load]
	var core: Dictionary = {"output": 0, "paths": []}
	if row.get("core", "") != "":
		if not cfg.cores.has(row.core):
			return "沒有核心「%s」" % str(row.core)
		core = cfg.cores[row.core]
		if frame.has("tier") and not core.grade in cfg.tiers[frame.tier].core:
			return "%s裝不了核心「%s」" % [cfg.tiers[frame.tier].name, core.name]
	var draw: float = 0.0
	var seen: Dictionary = {}
	for id in row.get("skills", []):
		if not cfg.skills.has(id) or seen.has(id):
			return "技能「%s」查不到或重複" % str(id)
		seen[id] = true
		draw += cfg.skills[id].draw
		if not core.paths.is_empty() and cfg.skills[id].has("path") and not cfg.skills[id].path in core.paths:
			return "核心「%s」不收技能「%s」" % [core.name, cfg.skills[id].name]
	if draw > core.output:
		return "技能佔用 %s 超過核心輸出 %s" % [draw, core.output]
	return ""
