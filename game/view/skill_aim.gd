extends RefCounted
## 選招與瞄準的規則（2D、3D 共用，不碰視窗）：列出選取中的招、挑誰放、原因譯成中文。
## 目前這招放在 selection.aim：{skill, caster, target_id, pos, why}，空的＝沒在選。
## caster＝現在按下去會放的那台（0＝沒有）；pos＝游標下的地面，游標不在地圖上就留著上次的。
## spot＝游標指著什麼：{target_id（0＝沒有）, pos}；指著天空沒有 pos，不在地圖上整個是空的。

const Cmds = preload("res://view/commands.gd")
## 原因碼照檢查先後排；從 aim 起是「對誰放」的問題，招本身已經好了。
const REASONS := {
	"paused": "暫停中不收命令", "no_skill": "沒有這招", "unplayable": "還沒做",
	"cooldown": "冷卻中", "energy": "靈能不足", "blocked": "現在動不了",
	"aim": "這裡不能放", "target": "不能對它放", "range": "距離不合", "sight": "看不到目標",
}
const AIM_CODES := ["aim", "target", "range", "sight"]


static func say(code: String) -> String:
	return "" if code == "" else REASONS.get(code, "現在放不了")


## 選招時的一句提示：放得了就教怎麼按，放不了就說原因。
static func hint(world, aim: Dictionary) -> String:
	var skill: Dictionary = world.cfg.skills[aim.skill]
	var text: String = say(aim.why)
	if aim.why == "":
		text = "左鍵放　Shift+左鍵全放　Esc 或右鍵取消"
	elif aim.why == "aim" and skill.aim == "unit":
		text = "點一台機體"
	return "%s：%s" % [skill.name, text]


## 這台的那一招 {id, cd_left}；沒有回空的。
static func _slot(unit, skill_id: String) -> Dictionary:
	var skills: Variant = unit.get("skills")
	for slot in skills if skills is Array else []:
		if slot.id == skill_id:
			return slot
	return {}


static func carriers(world, main, ids: Array, skill_id: String) -> Array:
	return Cmds.controllable_ids(world, main, ids).filter(func(id) -> bool:
		return not _slot(world.units_by_id[id], skill_id).is_empty())


## 選取中所有招，不重複，照單位 id 與各台自己的順序。
static func skill_ids(world, main, ids: Array) -> Array:
	var out: Array = []
	for id in Cmds.controllable_ids(world, main, ids):
		var skills: Variant = world.units_by_id[id].get("skills")
		for slot in skills if skills is Array else []:
			if not out.has(slot.id):
				out.append(slot.id)
	return out


## 圖示列的內容，一招一項：{id, skill, count, ready, why, cd}。
## 還沒有目標，所以只看招好了沒；cd＝全都不能放時最快好的還剩幾秒，沒在冷卻是 0。
static func entries(world, main, ids: Array) -> Array:
	var out: Array = []
	for skill_id in skill_ids(world, main, ids):
		var list: Array = carriers(world, main, ids, skill_id)
		var entry: Dictionary = {"id": skill_id, "skill": world.cfg.skills[skill_id],
			"count": list.size(), "ready": 0, "why": "", "cd": 0.0}
		var shortest: float = INF
		for id in list:
			var unit = world.units_by_id[id]
			var code: String = world.can_cast(id, skill_id, 0, unit.pos)
			if code == "" or code in AIM_CODES:
				entry.ready += 1
				continue
			entry.why = _later(entry.why, code)
			var left: float = _slot(unit, skill_id).cd_left / float(world.cfg.tick_hz)
			if left > 0.0:
				shortest = minf(shortest, left)
		if entry.ready > 0:
			entry.why = ""
		elif shortest < INF:
			entry.cd = shortest
		out.append(entry)
	return out


## 兩個原因留檢查順序較後面的：那台離放得出來最近。
static func _later(a: String, b: String) -> String:
	var order: Array = REASONS.keys()
	return a if order.find(a) > order.find(b) else b


## 選第 index 招；已經是它就收起來。回傳現在是不是在選招。
static func toggle(world, main, selection, index: int) -> bool:
	var list: Array = skill_ids(world, main, selection.ids)
	if index < 0 or index >= list.size():
		return not selection.aim.is_empty()
	if selection.aim.get("skill", "") == list[index]:
		selection.aim = {}
		return false
	var first: int = carriers(world, main, selection.ids, list[index])[0]
	selection.aim = {"skill": list[index], "caster": 0, "target_id": 0,
		"pos": world.units_by_id[first].pos, "why": ""}
	return true


## 照游標重算 selection.aim；選取中沒人有這招就收掉。
static func refresh(world, main, clock, selection, spot: Dictionary) -> void:
	if selection.aim.is_empty():
		return
	var skill_id: String = selection.aim.skill
	if carriers(world, main, selection.ids, skill_id).is_empty():
		selection.aim = {}
		return
	var judged: Dictionary = _judge(world, main, clock, selection.ids, skill_id, spot)
	selection.aim = {"skill": skill_id, "why": judged.why,
		"caster": 0 if judged.casters.is_empty() else judged.casters[0],
		"target_id": spot.get("target_id", 0) if world.cfg.skills[skill_id].aim == "unit" else 0,
		"pos": spot.get("pos", selection.aim.pos)}


## 對著 spot 放：離得最近、放得出的那台；all＝放得出的全部。送出去就離開選招，沒人能放就留著。
static func cast(world, main, clock, selection, spot: Dictionary, all: bool) -> bool:
	refresh(world, main, clock, selection, spot)
	if selection.aim.is_empty():
		return false
	var skill_id: String = selection.aim.skill
	var casters: Array = _judge(world, main, clock, selection.ids, skill_id, spot).casters
	var sent: bool = false
	for id in casters if all else casters.slice(0, 1):
		sent = Cmds.cast(world, clock, id, skill_id, spot) or sent
	if sent:
		selection.aim = {}
	return sent


## {casters：放得出的，近的在前；why：沒人能放的原因}。
static func _judge(world, main, clock, ids: Array, skill_id: String, spot: Dictionary) -> Dictionary:
	if not Cmds.accepts(world, clock, "SKILL"):
		return {"casters": [], "why": "paused"}
	var kind: String = world.cfg.skills[skill_id].aim
	var target_id: int = spot.get("target_id", 0) if kind == "unit" else 0
	var aimed: bool = spot.has("pos")
	match kind:
		"unit": aimed = world.units_by_id.has(target_id)
		"self": aimed = not spot.is_empty()
	var casters: Array = []
	var why: String = ""
	for id in carriers(world, main, ids, skill_id):
		var pos: Vector2 = world.units_by_id[id].pos
		if aimed and kind == "unit":
			pos = world.units_by_id[target_id].pos
		elif aimed and kind != "self":
			pos = spot.pos
		var code: String = world.can_cast(id, skill_id, target_id, pos)
		if not aimed and (code == "" or code in AIM_CODES):
			code = "aim"
		if code == "":
			casters.append(id)
		else:
			why = _later(why, code)
	if casters.is_empty():
		return {"casters": [], "why": why}
	var center: Vector2 = world.units_by_id[target_id].pos if kind == "unit" else spot.get("pos", world.units_by_id[casters[0]].pos)
	casters.sort_custom(func(a: int, b: int) -> bool:
		var da: float = world.units_by_id[a].pos.distance_squared_to(center)
		var db: float = world.units_by_id[b].pos.distance_squared_to(center)
		return da < db or (da == db and a < b))
	return {"casters": casters, "why": ""}


## 有單位死掉後的收拾：沒人有這招就回空的，死掉的施放者與目標歸零。
static func prune(world, ids: Array, aim: Dictionary) -> Dictionary:
	if aim.is_empty() or not ids.any(func(id) -> bool: return not _slot(world.units_by_id[id], aim.skill).is_empty()):
		return {}
	for key in ["caster", "target_id"]:
		if not world.units_by_id.has(aim[key]) or not world.units_by_id[aim[key]].alive:
			aim[key] = 0
	return aim
