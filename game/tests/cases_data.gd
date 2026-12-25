extends RefCounted
## T18 資料表：真的表要全過；記憶體裡加新列照樣過；沒支援的動詞只列出；弄壞一格要指得出表、列、欄。
## 檢查器在 data_check.gd。還沒支援的效果字印成 NOTE T18 行（在 verify 的 log 裡），不算錯。

const DataCheck = preload("res://tests/data_check.gd")


func run(name: String, ctx: Dictionary) -> String:
	if name != "T18":
		return "未知案例：" + name
	var real: Dictionary = DataCheck.tables()
	var res: Dictionary = DataCheck.new().check(real, ctx.defs)
	for word in res.notes:
		print("NOTE T18 尚未支援的%s：%d 處，頭一處 %s" % [word, res.notes[word].size(), res.notes[word][0]])
	if not res.errors.is_empty():
		return "%d 處：%s" % [res.errors.size(), "｜".join(res.errors)]
	for reason in [_open_case(real, ctx.defs), _verb_case(real, ctx.defs), _bad_case(real, ctx.defs)]:
		if reason != "":
			return reason
	return ""


## 開放清單：在記憶體裡加四種新元素、新道途、新技能，再加新國家與帶 40 招的配裝，檢查器照樣過。
func _open_case(real: Dictionary, defs: Dictionary) -> String:
	var t: Dictionary = real.duplicate(true)
	for id in ["wind", "light", "dark", "wood"]:
		t.elements[id] = {"name": id, "color": "#9DF5CF", "vs": {"earth": 1.5}, "status": "slow", "clears": ["fire"]}
		t.paths[id + "_path"] = {"name": id, "elements": [id], "home": ["新星"]}
		var skill: Dictionary = t.skills.fall_fire.duplicate(true)
		skill.path = id + "_path"
		skill.parts[0].do[0].element = id
		t.skills[id + "_shot"] = skill
	t.factions["rebels"] = {"name": "新國", "polity": "feudal", "tech": ["made"], "paths": ["wind_path", "wood_path"], "color": "#000000", "emblem": "x"}
	t.relations["rebels|xuangui"] = {"stance": "war"}
	t.cores["huge"] = {"name": "巨核", "grade": "major", "output": 40 * t.skills.wind_shot.draw, "pool": 1, "regen": 1, "paths": []}
	var many: Array = []
	many.resize(40)
	many.fill("wind_shot")
	t.loadouts["many"] = {"name": "四十招", "frame": "crest_a", "core": "huge", "skills": many}
	var errors: Array = DataCheck.new().check(t, defs).errors
	if not errors.is_empty():
		return "加新列後不該有錯：" + "｜".join(errors)
	t.skills.wood_shot.parts[0].do[0].element = "wod"  # 新列也真的有被查到
	return _expect(t, defs, "表 skills 列 wood_shot 欄 parts[0].do[0].element：", "新列")


func _verb_case(real: Dictionary, defs: Dictionary) -> String:
	var t: Dictionary = real.duplicate(true)
	t.skills.arc.parts[0].do.append({"op": "stop_time", "how": 3})
	var res: Dictionary = DataCheck.new().check(t, defs)
	if not res.errors.is_empty() or res.notes.get("動詞 stop_time") != ["表 skills 列 arc 欄 parts[0].do[2]"]:
		return "沒支援的動詞應只列出：errors=%s notes=%s" % [res.errors, res.notes.get("動詞 stop_time")]
	return ""


## 每列弄壞一格 [表, 列, 欄, 壞值, 訊息裡該指出的欄]，錯誤訊息必須指到那張表那一列那一欄。
func _bad_case(real: Dictionary, defs: Dictionary) -> String:
	for bad in [
		["factions", "tielv", "paths", ["strom"], "paths[0]"], ["factions", "tielv", "color", "blue", "color"],
		["relations", "tielv|xuangui", "stance", "hate", "stance"], ["elements", "ice", "vs", {"posion": 2}, "vs"],
		["elements", "fire", "clears", ["icy"], "clears[0]"], ["paths", "frost", "elements", ["snow"], "elements[0]"],
		["statuses", "burning", "do", [{"op": "damage", "amount": 1, "element": "fier"}], "do[0].element"],
		["skills", "arc", "rank", "xx", "rank"], ["skills", "arc", "aim", "sky", "aim"],
		["skills", "arc", "parts", [{"shape": {"target": 1}, "who": "enemy", "do": [{"op": "zone", "r": 1, "dur_s": 1, "every_s": 1,
			"do": [{"op": "status", "id": "slwo"}]}]}], "parts[0].do[0].do[0].id"],
		["tiers", "lord", "core", ["mega"], "core[0]"], ["cores", "relic_frost", "paths", ["fros"], "paths[0]"],
		["frames", "digger", "weapons", ["dome_gun"], "weapons"], ["frames", "digger", "weapons", ["rifel"], "weapons[0]"],
		["frames", "digger", "max_skills", 2, "max_skills"], ["loadouts", "militia_dig", "core", "minor_clean", "core"],
		["loadouts", "crest_frost", "skills", ["arc"], "skills[0]"], ["loadouts", "militia_dig", "skills", ["arc"], "skills"],
		["loadouts", "trooper_ember", "skills", ["fall_fire", "fall_fire"], "skills"], ["loadouts", "militia_dig", "weapons", ["dome_gun"], "weapons"],
		["scales", "small", "per_side", [9, 2], "per_side"], ["settlement_kinds", "dome_s", "body", "dome_x", "body"],
		["bodies", "dome_half", "parts", [{"key": "a", "frame": "life_towr", "at": Vector2(1, 1), "vital": true}], "parts[0].frame"],
		["bodies", "dome_half", "parts", [{"key": "a", "frame": "life_tower", "at": Vector2(99, 1), "vital": true}], "parts[0].at"],
	]:
		var t: Dictionary = real.duplicate(true)
		t[bad[0]][bad[1]][bad[2]] = bad[3]
		var reason: String = _expect(t, defs, "表 %s 列 %s 欄 %s：" % [bad[0], bad[1], bad[4]], str(bad))
		if reason != "":
			return reason
	return ""


func _expect(t: Dictionary, defs: Dictionary, head: String, what: String) -> String:
	var errors: Array = DataCheck.new().check(t, defs).errors
	if errors.size() == 1 and errors[0].begins_with(head):
		return ""
	return "弄壞 %s，該只報一行「%s」，卻報 %s" % [what, head, str(errors)]
