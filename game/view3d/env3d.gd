extends RefCounted
## 只套用環境資料；光源與環境節點由場景持有。

const Envs = preload("res://data/environments.gd")


static func definition(cfg: Dictionary) -> Dictionary:
	var definitions: Dictionary = Envs.data()
	return definitions.get(str(cfg.get("env", "ground")), definitions["ground"])


static func apply(light: DirectionalLight3D, backdrop: WorldEnvironment,
		definition: Dictionary) -> void:
	var lighting: Dictionary = definition["light"]
	light.rotation_degrees = Vector3(-float(lighting["pitch"]), float(lighting["yaw"]), 0.0)
	light.light_color = lighting["color"]
	light.light_energy = float(lighting["energy"])
	light.shadow_enabled = bool(lighting["shadow"])
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = definition["background"]
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = definition["ambient"]
	environment.ambient_light_energy = 1.0
	var fog: Dictionary = definition["fog"]
	environment.fog_enabled = bool(fog["enabled"])
	environment.fog_light_color = fog["color"]
	environment.fog_density = float(fog["density"])
	backdrop.environment = environment
