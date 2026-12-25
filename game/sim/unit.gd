extends RefCounted
## 現行指令與移動記憶均屬於單位；武器 cd_left 的單位是 tick。

const Loadouts = preload("res://sim/loadouts.gd")

var id: int
var team: int
var kind: String
var pos: Vector2
var prev_pos: Vector2
var layer: int = 0
var layer_to: int = 0
var shift_left: int = 0
var alt: float = 0.0
var prev_alt: float = 0.0
var facing: float = 0.0
var radius: float
var height: float
var hp: float
var max_hp: float
var speed: float
var weapons: Array = []
var order: Dictionary = {}
var path: PackedVector2Array = PackedVector2Array()
var path_i: int = 0
var target_id: int = 0
var suppression: float = 0.0
var alive: bool = true
var stuck_ticks: int = 0
var stuck_distance: float = 0.0
var stuck_retries: int = 0
var path_epoch: int = -1
var goal: Vector2
var last_target_pos: Vector2
var last_repath_tick: int = -1
## 所屬小隊 id：SimWorld.create 建完單位後填寫；0＝未編隊。
var squad_id: int = 0
## 不動單位：不走路、不升降、不被推、不受格子推擠；照常開火挨打，也照樣擋住別人。
var anchored: bool = false
## 所屬巨體 id；0＝獨立單位。目前只記錄，規則還沒有用到。
var host_id: int = 0
## 分級、體系、核心（沒有就是空字串）與靈能；energy_regen 是每 tick。舊機體全空。
var tier: String = ""
var system: String = ""
var core: String = ""
var energy: float = 0.0
var energy_max: float = 0.0
var energy_regen: float = 0.0
## 會的招 [{id, cd_left}]，長度不限；casts＝已付靈能、等生效的 [{skill, target_id, pos, left}]。
var skills: Array = []
var casts: Array = []
## 身上的狀態與算好的數值修正，寫法見 statuses.gd。
var statuses: Dictionary = {}
var mods: Dictionary = {}


func _init(number: int, raw: Dictionary, cfg: Dictionary) -> void:
	var spawn: Dictionary = Loadouts.resolve(cfg, raw)
	id = number
	team = spawn.team
	kind = spawn.kind
	anchored = spawn.get("anchored", false)
	host_id = spawn.get("host_id", 0)
	pos = spawn.pos
	prev_pos = pos
	var alts: Array = cfg.get("layer_alts", [0.0])
	layer = clampi(int(spawn.get("layer", 0)), 0, alts.size() - 1)
	layer_to = layer
	alt = float(alts[layer])
	prev_alt = alt
	goal = pos
	last_target_pos = pos
	var frame: Dictionary = cfg.frames[kind]
	radius = frame.radius
	height = frame.height
	max_hp = frame.hp
	hp = max_hp
	speed = frame.speed
	for weapon_kind in spawn.get("weapons", frame.weapons):
		weapons.append({"kind": weapon_kind, "cd_left": 0})
	tier = frame.get("tier", "")
	system = frame.get("system", "")
	core = spawn.get("core", "")
	if core != "":
		energy_max = cfg.cores[core].pool
		energy = energy_max
		energy_regen = cfg.cores[core].regen / float(cfg.tick_hz)
	for skill_id in spawn.get("skills", []):
		skills.append({"id": skill_id, "cd_left": 0})


## 給 digest 用：新欄全在這裡，加欄只改這行。
func power_state() -> Array:
	return [tier, system, core, energy, energy_max, energy_regen, skills, casts, statuses, mods]


func stop() -> void:
	order = {}
	path = PackedVector2Array()
	path_i = 0
	target_id = 0
	stuck_ticks = 0
	stuck_distance = 0.0
	stuck_retries = 0
	goal = pos
