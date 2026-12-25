extends RefCounted
## 分格找鄰居；一律照 world.units 的順序（id 序）給，所以和「每台比每台」逐位元同結果。
##
## 移動用的鄰居表（gather，每 tick 一次）：
##   home＝建表時的位置；兩台的 home 距離 < 半徑和 + slack 就互列為鄰居（slack 至少是避讓看得到的距離）。
##   不漏配對：沒列的兩台 home 至少隔 半徑和 + slack。每台離 home 兩軸各不超過 leash（直線距離不到 slack 的一半），
##   所以現在的距離仍大於半徑和，推擠本來就不會動它們；避讓發生在大家都還在 home 時，看不到的更不會列漏。
##   推擠把誰推出 leash，當場 rehome：以現在位置當新的 home、和全部單位重新比一次，上面那句話就又成立。
##   表只會多不會少，用的人自己再做原來的精確判斷。
##
## 索敵用的各方名冊（muster，戰鬥與 AI 各自要用時建）：每方一個 AStar2D，只借它的「最近點」查詢——
##   引擎內建的整排掃描，同距離取 id 小的，跟原本照 id 序、嚴格小於才換人的選法相同。

## 半徑和之外至少多看這麼遠；推擠位移的餘裕由它來。
const MIN_SLACK: float = 0.5
## leash 對 slack 的比例：要小於 1/(2√2)，兩台各走一條對角線加起來才不到 slack。
const LEASH: float = 0.35
## 保守餘量，遠大於座標的浮點誤差。
const SLIP: float = 0.01

var pos: PackedVector2Array = PackedVector2Array()
var home: PackedVector2Array = PackedVector2Array()
var rad: PackedFloat64Array = PackedFloat64Array()
## 以 home 為中心、兩軸各 room 的方框裡走動不碰建築、不出界、也不超過 leash；負的＝每步都要精確查。
var room: PackedFloat64Array = PackedFloat64Array()
## after[i]＝排在 i 後面的鄰居，升序；before[i]＝排在前面的，around() 用到才排好並補成整圈。
var after: Array = []
var before: Array = []
var whole: PackedByteArray = PackedByteArray()
var slack: float = 0.0
var leash: float = 0.0
## stars[team]＝那一方活著的單位（AStar2D，點號＝單位 id）；foes[team]＝和它敵對的各方。
var stars: Array = []
var foes: Array = []

var _live: PackedByteArray = PackedByteArray()


func gather(world) -> void:
	var units: Array = world.units
	var count: int = units.size()
	pos.resize(count)
	rad.resize(count)
	_live.resize(count)
	whole.resize(count)
	whole.fill(0)
	after.resize(count)
	before.resize(count)
	var top: float = 0.0
	for i in range(count):
		var unit = units[i]
		pos[i] = unit.pos
		rad[i] = unit.radius
		_live[i] = 1 if unit.alive else 0
		top = maxf(top, rad[i])
		after[i] = PackedInt32Array()
		before[i] = PackedInt32Array()
	home = pos.duplicate()
	slack = maxf(MIN_SLACK, world.cfg.move.sep_margin + world.cfg.move.slow_radius)
	leash = slack * LEASH
	var size: float = 2.0 * top + slack + SLIP
	var wide: int = int(world.grid.w / size) + 1
	var tall: int = int(world.grid.h / size) + 1
	# 每格一串：first＝最後放進去的那台，next＝同格的前一台。
	var first := PackedInt32Array()
	first.resize(wide * tall)
	first.fill(-1)
	var next := PackedInt32Array()
	next.resize(count)
	for i in range(count):
		if _live[i] == 0:
			continue
		var at: Vector2 = pos[i]
		var reach: float = rad[i] + slack + SLIP
		var cx: int = clampi(int(at.x / size), 0, wide - 1)
		var cy: int = clampi(int(at.y / size), 0, tall - 1)
		var mine: PackedInt32Array = before[i]
		for y in range(maxi(0, cy - 1), mini(tall, cy + 2)):
			for x in range(maxi(0, cx - 1), mini(wide, cx + 2)):
				var other: int = first[y * wide + x]
				while other >= 0:
					var limit: float = reach + rad[other]
					if at.distance_squared_to(pos[other]) < limit * limit:
						after[other].append(i)
						mine.append(other)
					other = next[other]
		next[i] = first[cy * wide + cx]
		first[cy * wide + cx] = i


## i 的整圈鄰居，升序。只在大家都還在 home 時（避讓那一段）保證完整。
func around(i: int) -> PackedInt32Array:
	var ring: PackedInt32Array = before[i]
	if whole[i] == 0:
		whole[i] = 1
		ring.sort()
		ring.append_array(after[i])
	return ring


## 移到 to（呼叫端已確定走得到）；離開 leash 就重新認鄰居。回傳有沒有重認。
func place(world, i: int, to: Vector2) -> bool:
	pos[i] = to
	var from: Vector2 = home[i]
	if absf(to.x - from.x) <= leash and absf(to.y - from.y) <= leash:
		return false
	_rehome(world, i)
	return true


## 大家剛走完這一步：走得比 leash 遠的（速度特別快）重認鄰居。
func follow(world) -> void:
	for i in range(pos.size()):
		place(world, i, pos[i])


func _rehome(world, i: int) -> void:
	var at: Vector2 = pos[i]
	home[i] = at
	settle_room(world, i)
	var reach: float = rad[i] + slack + SLIP
	var mine: PackedInt32Array = after[i]
	for other in range(pos.size()):
		var limit: float = reach + rad[other]
		if at.distance_squared_to(home[other]) >= limit * limit or other == i or _live[other] == 0:
			continue
		var list: PackedInt32Array = mine if other > i else after[other]
		var value: int = maxi(i, other)
		var spot: int = list.bsearch(value)
		if spot == list.size() or list[spot] != value:
			list.insert(spot, value)


## 走動方框要在升降都決定完之後算（升降會換掉要看的那一層）。
func settle_room(world, i: int) -> void:
	var unit = world.units[i]
	var grid: Variant = world.grids[mini(unit.layer, unit.layer_to)]
	room[i] = minf(leash, grid.room(home[i], rad[i]))


## 各方活著的單位登記進名冊；之後死掉的由查的人跳過。
func muster(world) -> void:
	stars.clear()
	foes.clear()
	for team in range(world.sides.size()):
		stars.append(AStar2D.new())
		foes.append(range(world.sides.size()).filter(func(other: int) -> bool: return world.hostile(team, other)))
	for unit in world.units:
		if unit.alive:
			stars[unit.team].add_point(unit.id, unit.pos)


## 最近的敵人，同距取 id 小；沒有就 null。只能在名冊建好、還沒有人死之前用。
func nearest_foe(world, team: int, from: Vector2):
	var nearest = null
	var best: float = INF
	for side in foes[team]:
		var id: int = stars[side].get_closest_point(from)
		if id < 0:
			continue
		var other = world.units_by_id[id]
		var distance: float = from.distance_squared_to(other.pos)
		if distance < best or (distance == best and id < nearest.id):
			nearest = other
			best = distance
	return nearest
