extends Node
## 主場景組裝（契約第 7 節）：建 WorldView／InputController／HUD，每幀推進時鐘與世界、轉送事件。
## 實驗開關值存在 _switches，切換時同步寫進 world.cfg；重開沿用目前開關值。

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const Scenario = preload("res://data/scenario.gd")
const SimWorld = preload("res://sim/sim_world.gd")
const SimClock = preload("res://app/sim_clock.gd")
const WorldView = preload("res://view/world_view.gd")
const InputController = preload("res://view/input_controller.gd")
const Hud = preload("res://view/hud.gd")

var world
var clock
var world_view
var input_controller
var hud
var _switches: Dictionary = {}


func _ready() -> void:
	_switches = Switches.defaults()
	world_view = WorldView.new()
	world_view.name = "WorldView"
	add_child(world_view)
	input_controller = InputController.new()
	input_controller.name = "InputController"
	add_child(input_controller)
	hud = Hud.new()
	hud.name = "HUD"
	add_child(hud)
	restart()


func restart() -> void:
	var defs: Dictionary = Defs.data()
	world = SimWorld.create(defs, _switches, Scenario.data())
	clock = SimClock.create(defs)
	for node in [world_view, input_controller, hud]:
		node.main = self
		node.clock = clock
		node.world = world
	input_controller.world_view = world_view
	hud.world_view = world_view


func toggle_switch(key: String) -> void:
	var spec: Dictionary = Switches.data().get(key, {})
	if spec.is_empty():
		return
	var value = _switches[key]
	if spec.has("values"):
		var values: Array = spec["values"]
		value = values[posmod(values.find(value) + 1, values.size())]
	else:
		value = not bool(value)
	_switches[key] = value
	if world != null:
		world.cfg[key] = value


func _process(delta: float) -> void:
	if world == null or clock == null:
		return
	for i in clock.advance(delta):
		world.step()
	var events: Array = world.take_events()
	if events.is_empty():
		return
	world_view.push_events(events)
	hud.push_events(events)
	if bool(world.cfg.get("auto_pause_on_contact", false)):
		for event in events:
			if event.type == "contact":
				clock.paused = true
				break
