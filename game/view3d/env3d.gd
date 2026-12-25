extends RefCounted
## 只套用環境資料；光源與環境節點由場景持有。

const Envs = preload("res://data/environments.gd")
const Mats = preload("res://view3d/materials3d.gd")


static func definition(cfg: Dictionary) -> Dictionary:
	var definitions: Dictionary = Envs.data()
	return definitions.get(str(cfg.get("env", "ground")), definitions["ground"])


static func apply(light: DirectionalLight3D, backdrop: WorldEnvironment,
		definition: Dictionary, d3: Dictionary) -> void:
	var lighting: Dictionary = definition["light"]
	light.rotation_degrees = Vector3(-float(lighting["pitch"]), float(lighting["yaw"]), 0.0)
	light.light_color = lighting["color"]
	light.light_energy = float(lighting["energy"])
	light.shadow_enabled = bool(lighting["shadow"])
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_fade_start = 1.0
	light.shadow_blur = float(d3["shadow"]["blur"])
	light.shadow_bias = float(d3["shadow"]["bias"])
	light.shadow_normal_bias = float(d3["shadow"]["normal_bias"])
	Mats.set_shade(definition["shade_up"], definition["shade_down"], [1.0, 0.5])
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = definition["background"]
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var fog: Dictionary = definition["fog"]
	environment.fog_enabled = bool(fog["enabled"])
	environment.fog_light_color = fog["color"]
	environment.fog_density = float(fog["density"])
	backdrop.environment = environment
