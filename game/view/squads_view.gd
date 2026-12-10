extends RefCounted
## 小隊的呈現層查詢：view 不得 preload sim，一律以 u.get() 讀欄位、容忍假單位缺鍵。
## squad_id 為 null 或 ≤0 的單位視為不屬任何小隊（原樣保留、各自一組）。


## 把 ids 展開成整隊存活成員（去重、升序）；不屬小隊的 id 原樣保留。
static func expand(world, ids: Array) -> Array:
	var by_id: Dictionary = _by_id(world)
	var out: Array = []
	var wanted: Dictionary = {}
	for id in ids:
		if not by_id.has(id):
			continue
		var sid: int = _squad_of(by_id[id])
		if sid <= 0:
			out.append(id)
		else:
			wanted[sid] = true
	for u in world.units:
		if wanted.has(_squad_of(u)) and _alive(u):
			out.append(int(u.get("id")))
	var seen: Dictionary = {}
	var result: Array = []
	for id in out:
		if not seen.has(id):
			seen[id] = true
			result.append(id)
	result.sort()
	return result


## 只分組輸入的 ids（不展開、不濾死者）；回傳 [{"squad": sid, "ids": [...]}]，依各組最小 id 排序。
static func groups(world, ids: Array) -> Array:
	var by_id: Dictionary = _by_id(world)
	var sorted_ids: Array = ids.duplicate()
	sorted_ids.sort()
	var out: Array = []
	var of_squad: Dictionary = {}
	for id in sorted_ids:
		if not by_id.has(id):
			continue
		var sid: int = _squad_of(by_id[id])
		if sid <= 0:
			out.append({"squad": -1, "ids": [id]})
			continue
		if not of_squad.has(sid):
			var group: Dictionary = {"squad": sid, "ids": []}
			of_squad[sid] = group
			out.append(group)
		of_squad[sid]["ids"].append(id)
	return out


static func _by_id(world) -> Dictionary:
	var by_id: Dictionary = {}
	for u in world.units:
		by_id[int(u.get("id"))] = u
	return by_id


static func _squad_of(unit) -> int:
	var value: Variant = unit.get("squad_id")
	return -1 if value == null else int(value)


static func _alive(unit) -> bool:
	var value: Variant = unit.get("alive")
	return true if value == null else bool(value)
