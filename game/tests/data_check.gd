extends RefCounted
## 資料表檢查器（T18 用，案例在 cases_data.gd）：data/ 的國家、元素、技能、機體、巨體等表，引用都查得到、負載與輸出不超標。
## 檢查器只認「欄」（SPEC），不認列：加一列元素、道途、技能、國家……不用改這裡；加新欄才在 SPEC 補一格。
## 欄型別：開頭 ? ＝可省；@表＝引用一列、@[]表＝引用多列、@{}表＝鍵是引用值是數字；#字＝只能用 WORDS 裡的字；
##   rows:名＝一串小列，每列照 SPEC[名]；其餘見 _value()。
## 動詞、形狀、數值名、條件是程式要做的事：還沒做的只列進 notes（印成 NOTE T18 行），不算錯。

const FILES := [
	preload("res://data/factions.gd"), preload("res://data/elements.gd"), preload("res://data/statuses.gd"),
	preload("res://data/skills.gd"), preload("res://data/mechs.gd"), preload("res://data/scales.gd"),
	preload("res://data/bodies.gd"),
]
## sim 已經會做的效果字，只有 effects.gd 那一份。
const SUPPORTED: Dictionary = preload("res://sim/effects.gd").WORDS
const WORDS := {
	"stack": ["refresh", "add"], "aim": ["unit", "point", "dir", "self"], "who": ["enemy", "ally", "all", "self"],
	"at": ["aim", "self"], "breaks": ["never", "lord_down"], "draw": ["full", "instanced"],
	"move": ["none", "line", "path"], "dies": ["all_vital", "any_vital"],
}
const SPEC := {
	"polities": {"name": "str"},
	"factions": {"name": "str", "polity": "@polities", "tech": "@[]systems", "paths": "@[]paths", "color": "color", "emblem": "str"},
	"stances": {"name": "str", "hostile": "bool", "shared_win": "bool"},
	"relations": {"stance": "@stances"},
	"elements": {"name": "str", "color": "color", "vs": "?@{}elements", "status": "?@statuses", "clears": "?tags"},
	"paths": {"name": "str", "elements": "@[]elements", "home": "strs"},
	"ranks": {"name": "str", "order": "num"},
	"statuses": {"name": "str", "tags": "strs", "dur_s": "num", "stack": "#stack", "mods": "?mods", "every_s": "?num", "do": "?do",
		"removed_by": "?@[]elements", "break_damage": "?num", "absorb": "?num", "seen_within": "?num"},
	"skills": {"name": "str", "path": "?@paths", "rank": "@ranks", "draw": "num", "cost": "num", "cd_s": "num", "cast_s": "num",
		"range": "num", "min_range": "?num", "aim": "#aim", "parts": "rows:skill_part"},
	"systems": {"name": "str"},
	"tiers": {"name": "str", "core": "grades", "breaks": "#breaks", "threat": "num"},
	"cores": {"name": "str", "grade": "str", "output": "num", "pool": "num", "regen": "num", "paths": "@[]paths"},
	"weapons": {"name": "str", "range": "num", "min_range": "num", "cooldown": "num", "damage": "num", "load": "?num"},
	"frames": {"name": "str", "tier": "@tiers", "system": "@systems", "speed": "num", "hp": "num", "radius": "num", "height": "num",
		"load": "num", "weapons": "@[]weapons"},
	"loadouts": {"name": "str", "frame": "@frames", "core": "?@cores", "weapons": "?@[]weapons", "skills": "@[]skills"},
	"scales": {"name": "str", "map": "v2i", "zones": "pair", "sides": "num", "per_side": "pair", "massives": "num", "cam_far": "num", "draw": "#draw"},
	"bodies": {"name": "str", "size": "v2i", "move": "#move", "speed": "?num", "dies": "#dies", "parts": "rows:body_part"},
	"settlement_kinds": {"name": "str", "body": "@bodies", "mobile": "bool", "pop_cap": "num", "upkeep": "num", "build": "nums"},
}
const ROWS := {
	"skill_part": {"shape": "shape", "at": "?#at", "who": "#who", "if": "?cond", "do": "do"},
	"body_part": {"key": "str", "frame": "@frames", "at": "v2", "vital": "?bool", "shield_by": "?str"},
}
## 設計裡的動詞與參數；不在這裡的動詞只列出、不查參數。
const OPS := {
	"damage": {"amount": "num", "element": "?@elements"}, "status": {"id": "@statuses", "dur_s": "?num"}, "heal": {"amount": "num"},
	"push": {"cells": "num"}, "energy": {"amount": "num"}, "spawn": {"frame": "@frames", "dur_s": "?num"}, "move": {"cells": "num"},
	"zone": {"r": "num", "dur_s": "num", "every_s": "num", "trail_s": "?num", "do": "do"},
}

var _t: Dictionary = {}
var _errors: Array = []
var _notes: Dictionary = {}


static func tables() -> Dictionary:
	var out: Dictionary = {}
	for file in FILES:
		out.merge(file.data())
	return out


## 回 {errors: [一行一個], notes: {"動詞 push": [出現在哪]}}。t＝全部的表；defs 的舊機體與舊武器也查得到。
func check(t: Dictionary, defs: Dictionary) -> Dictionary:
	_t = t.duplicate(true)
	_errors = []
	_notes = {}
	for table in SPEC:
		if not t.has(table) or t[table].is_empty():
			_errors.append("表 %s：沒有這張表或是空的" % table)
			_t[table] = {}
	for table in ["frames", "weapons"]:  # 新表沒有的，去 defs 找
		for id in defs[table]:
			if _t[table].has(id):
				_bad("表 %s 列 %s 欄 " % [table, id], "id", "和 defs.gd 的同名")
			_t[table][id] = defs[table][id]
	for table in t:
		if not SPEC.has(table):
			_errors.append("表 %s：檢查器不認得這張表，在 SPEC 補一格" % table)
			continue
		for id in t[table]:
			_fields(SPEC[table], t[table][id], "表 %s 列 %s 欄 " % [table, id], "")
	if _errors.is_empty():  # 欄位都對了才查跨欄的規則，免得型別錯了還去加總
		_relations_rule(t.relations)
		_bodies_rule(t.bodies)
		_load_rule(t)
	return {"errors": _errors, "notes": _notes}


func _bad(where: String, col: String, why: String) -> void:
	_errors.append("%s%s：%s" % [where, col, why])


func _note(kind: String, word: String, where: String, col: String) -> void:
	if word in SUPPORTED[kind]:
		return
	var key: String = "%s %s" % [kind, word]
	if not _notes.has(key):
		_notes[key] = []
	_notes[key].append(where + col)


func _fields(spec: Dictionary, row: Variant, where: String, prefix: String) -> void:
	if typeof(row) != TYPE_DICTIONARY:
		_bad(where, prefix, "整列要是字典")
		return
	for col in row:
		if not spec.has(col):
			_bad(where, prefix + str(col), "不認得的欄")
	for col in spec:
		var type: String = spec[col]
		if row.has(col):
			_value(type.trim_prefix("?"), row[col], where, prefix + col)
		elif not type.begins_with("?"):
			_bad(where, prefix + col, "沒寫")


func _value(type: String, v: Variant, where: String, col: String) -> void:
	if type.begins_with("@[]"):
		if _is(v, TYPE_ARRAY, "清單", where, col):
			for i in v.size():
				_ref(type.substr(3), v[i], where, "%s[%d]" % [col, i])
	elif type.begins_with("@{}"):
		if _is(v, TYPE_DICTIONARY, "字典", where, col):
			for key in v:
				_ref(type.substr(3), key, where, col)
				_value("num", v[key], where, "%s.%s" % [col, key])
	elif type.begins_with("@"):
		_ref(type.substr(1), v, where, col)
	elif type.begins_with("#"):
		if not v in WORDS[type.substr(1)]:
			_bad(where, col, "「%s」不行，只能是 %s" % [v, "、".join(WORDS[type.substr(1)])])
	elif type.begins_with("rows:"):
		if _is(v, TYPE_ARRAY, "清單", where, col):
			if v.is_empty():
				_bad(where, col, "是空的")
			for i in v.size():
				_fields(ROWS[type.substr(5)], v[i], where, "%s[%d]." % [col, i])
	else:
		_plain(type, v, where, col)


func _plain(type: String, v: Variant, where: String, col: String) -> void:
	match type:
		"str":
			if _is(v, TYPE_STRING, "字串", where, col) and v == "":
				_bad(where, col, "是空的")
		"num":
			if not typeof(v) in [TYPE_INT, TYPE_FLOAT] or v < 0:
				_bad(where, col, "要是 0 以上的數字，現在是 %s" % str(v))
		"bool":
			_is(v, TYPE_BOOL, "true／false", where, col)
		"v2":
			_is(v, TYPE_VECTOR2, "Vector2", where, col)
		"v2i":
			_is(v, TYPE_VECTOR2I, "Vector2i", where, col)
		"color":
			if typeof(v) != TYPE_STRING or not Color.html_is_valid(v):
				_bad(where, col, "要是 #RRGGBB，現在是 %s" % str(v))
		"pair":
			if typeof(v) != TYPE_ARRAY or v.size() != 2 or v[0] > v[1]:
				_bad(where, col, "要是 [少, 多]，現在是 %s" % str(v))
		"strs", "tags", "grades":
			if _is(v, TYPE_ARRAY, "清單", where, col):
				for i in v.size():
					_value("str", v[i], where, "%s[%d]" % [col, i])
					if type == "tags" and not _t.statuses.values().any(func(s): return v[i] in s.get("tags", [])):
						_bad(where, "%s[%d]" % [col, i], "沒有狀態帶標籤「%s」" % str(v[i]))
					if type == "grades" and not _t.cores.values().any(func(c): return c.get("grade") == v[i]):
						_bad(where, "%s[%d]" % [col, i], "沒有核心是「%s」級" % str(v[i]))
		"nums":
			if _is(v, TYPE_DICTIONARY, "字典", where, col):
				for key in v:
					_value("num", v[key], where, "%s.%s" % [col, key])
		"mods":
			if _is(v, TYPE_DICTIONARY, "字典", where, col):
				for key in v:
					_note("數值", key, where, col)
					if typeof(v[key]) != TYPE_ARRAY or v[key].size() != 2:
						_bad(where, "%s.%s" % [col, key], "要是 [加, 乘]")
		"cond":
			if _is(v, TYPE_DICTIONARY, "字典", where, col):
				for key in v:
					_note("條件", key, where, col)
					if key == "has_status":
						_ref("statuses", v[key], where, col + ".has_status")
		"shape":
			if not _is(v, TYPE_DICTIONARY, "字典", where, col):
				return
			if v.is_empty():
				_bad(where, col, "是空的")
				return
			_note("形狀", v.keys()[0], where, col)
			_value("nums", v, where, col)
		"do":
			if _is(v, TYPE_ARRAY, "清單", where, col):
				for i in v.size():
					_op(v[i], where, "%s[%d]" % [col, i])


func _op(op: Variant, where: String, col: String) -> void:
	if not _is(op, TYPE_DICTIONARY, "字典", where, col):
		return
	if typeof(op.get("op")) != TYPE_STRING:
		_bad(where, col + ".op", "沒寫動詞")
		return
	_note("動詞", op.op, where, col)
	if OPS.has(op.op):
		var spec: Dictionary = {"op": "str", "if": "?cond"}
		spec.merge(OPS[op.op])
		_fields(spec, op, where, col + ".")


func _is(v: Variant, type: int, word: String, where: String, col: String) -> bool:
	if typeof(v) != type:
		_bad(where, col, "要是%s，現在是 %s" % [word, str(v)])
		return false
	return true


func _ref(table: String, id: Variant, where: String, col: String) -> void:
	if not _t[table].has(id):
		_bad(where, col, "表 %s 裡沒有「%s」" % [table, str(id)])


func _relations_rule(relations: Dictionary) -> void:
	for id in relations:
		var pair: PackedStringArray = id.split("|")
		if pair.size() != 2 or pair[0] >= pair[1]:
			_bad("表 relations 列 %s 欄 " % id, "id", "要寫成「甲|乙」，兩個不同的 id 照字母序")
			continue
		for faction in pair:
			_ref("factions", faction, "表 relations 列 %s 欄 " % id, "id")


func _bodies_rule(bodies: Dictionary) -> void:
	for id in bodies:
		var where: String = "表 bodies 列 %s 欄 " % id
		var parts: Array = bodies[id].parts
		var keys: Array = parts.map(func(p): return p.key)
		if not parts.any(func(p): return p.get("vital", false)):
			_bad(where, "parts", "沒有要害，永遠打不死")
		for i in parts.size():
			if keys.find(keys[i]) != i:
				_bad(where, "parts[%d].key" % i, "「%s」重複" % keys[i])
			if parts[i].has("shield_by") and (parts[i].shield_by == keys[i] or not parts[i].shield_by in keys):
				_bad(where, "parts[%d].shield_by" % i, "沒有別的部位叫「%s」" % parts[i].shield_by)
			if not Rect2(Vector2.ZERO, bodies[id].size).has_point(parts[i].at):
				_bad(where, "parts[%d].at" % i, "%s 在底座外" % str(parts[i].at))


## 武器 load 加總 ≤ 機體 load；技能 draw 加總 ≤ 核心 output；核心限道途時技能要在裡面。不數帶了幾個。
func _load_rule(t: Dictionary) -> void:
	for id in t.frames:
		_weapon_load(t.frames[id], t.frames[id].weapons, "表 frames 列 %s 欄 " % id)
	for id in t.loadouts:
		var row: Dictionary = t.loadouts[id]
		var where: String = "表 loadouts 列 %s 欄 " % id
		var frame: Dictionary = _t.frames[row.frame]
		if row.has("weapons"):
			_weapon_load(frame, row.weapons, where)
		var core: Dictionary = _t.cores[row.core] if row.has("core") else {"output": 0, "paths": []}
		if row.has("core") and frame.has("tier") and not core.grade in _t.tiers[frame.tier].core:
			_bad(where, "core", "%s 裝不了「%s」級核心" % [_t.tiers[frame.tier].name, core.grade])
		var draw: float = 0.0
		for i in row.skills.size():
			var skill: Dictionary = _t.skills[row.skills[i]]
			draw += skill.draw
			if not core.paths.is_empty() and skill.has("path") and not skill.path in core.paths:
				_bad(where, "skills[%d]" % i, "核心只收 %s，這招是 %s" % ["、".join(core.paths), skill.path])
		if draw > core.output:
			_bad(where, "skills", "技能佔用 %s 超過核心輸出 %s" % [draw, core.output])


func _weapon_load(frame: Dictionary, weapons: Array, where: String) -> void:
	var used: float = 0.0
	for w in weapons:
		used += _t.weapons[w].get("load", 1)
	if frame.has("load") and used > frame.load:
		_bad(where, "weapons", "武器負載 %s 超過機體負載 %s" % [used, frame.load])
