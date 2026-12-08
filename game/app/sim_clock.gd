extends RefCounted
## 建立方式：SimClock.create(defs)。advance 只回 tick 數，不持有世界。

var paused: bool = false
var speed: float = 1.0
var accum: float = 0.0
var step_requests: int = 0
var dt: float
var max_ticks_per_frame: int


static func create(defs: Dictionary):
	var clock = new()
	clock.dt = 1.0 / float(defs.tick_hz)
	clock.max_ticks_per_frame = defs.max_ticks_per_frame
	return clock


func advance(frame_delta: float) -> int:
	if paused:
		var requested: int = maxi(0, step_requests)
		step_requests = 0
		return requested
	step_requests = 0
	if not is_finite(frame_delta) or frame_delta < 0.0 or not is_finite(speed) or speed < 0.0:
		return 0
	accum += frame_delta * speed
	var exact_ticks: float = accum / dt
	var rounded_ticks: int = roundi(exact_ticks)
	var ticks: int = rounded_ticks if is_equal_approx(exact_ticks, float(rounded_ticks)) else floori(exact_ticks)
	if ticks > max_ticks_per_frame:
		accum = 0.0
		return max_ticks_per_frame
	accum = maxf(0.0, accum - ticks * dt)
	return ticks


func alpha() -> float:
	return clampf(accum / dt, 0.0, 1.0)
