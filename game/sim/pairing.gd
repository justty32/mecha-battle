extends RefCounted
## 貪婪配對：反覆取「全部剩下的組合裡最近的一對」，同距離先取前面的人、再取前面的位子。
## 與三層迴圈逐對重找的結果完全相同，但每人只記住自己最近的空位，被搶走才重找。


## 回傳依配成先後排的 [人的索引, 位子的索引, 人, 位子, …]；人或位子用完就停。
static func greedy(people: PackedVector2Array, places: PackedVector2Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	if people.is_empty() or places.is_empty():
		return out
	# 空位名冊：最近點查詢同距離取點號小的，正好是前面的位子。
	var free := AStar2D.new()
	free.reserve_space(maxi(places.size(), 1))
	for j in range(places.size()):
		free.add_point(j, places[j])
	# 每人一列 (−距離平方, −索引, 位子)，排好後最後一列就是要先配的那一對。
	# 位子只會變少，所以記著的距離只會偏小不會偏大：拿到最小的那列、位子還空著，它就是真的最近。
	var queue := PackedVector3Array()
	for i in range(people.size()):
		queue.append(_wish(free, people, places, i))
	queue.sort()
	while not queue.is_empty() and free.get_point_count() > 0:
		var top: Vector3 = queue[queue.size() - 1]
		queue.resize(queue.size() - 1)
		var person: int = int(-top.y)
		var place: int = int(top.z)
		if free.has_point(place):
			out.append(person)
			out.append(place)
			free.remove_point(place)
		else:
			var wish: Vector3 = _wish(free, people, places, person)
			queue.insert(queue.bsearch(wish), wish)
	return out


static func _wish(free: AStar2D, people: PackedVector2Array, places: PackedVector2Array, i: int) -> Vector3:
	var place: int = free.get_closest_point(people[i])
	return Vector3(-people[i].distance_squared_to(places[place]), -i, place)
