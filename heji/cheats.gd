extends RefCounted
## 合集金手指设置，两代共用一份，存在 user://heji_cheats.cfg。
## 面板是唯一真相源：进游戏时同步进各代原有设置，改动时立刻同步。

const PATH := "user://heji_cheats.cfg"
const MULTS := [1, 3, 6, 9]

const DEFAULTS := {
	"xp_mult": 1,
	"gold_mult": 1,
	"food_mult": 1,
	"no_food": false,
	"one_hit": false,
	"free_tactics": false,
	"no_encounter": false,
	"noclip": false,
	"encounter_rate": 1, # 0 低 / 1 正常 / 2 高
	"fast_march": false,
}

static var _cfg: ConfigFile = null
## 金手指/确认框打开时为 true：游戏本体先不吃输入，音乐和画面照常跑。
static var overlay_open := false


static func _load() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(PATH)
	return _cfg


static func get_value(key: String):
	return _load().get_value("cheats", key, DEFAULTS.get(key))


static func set_value(key: String, value) -> void:
	var cfg := _load()
	cfg.set_value("cheats", key, value)
	cfg.save(PATH)


static func mult(key: String) -> int:
	var v := int(get_value(key))
	return v if v in MULTS else 1


static func flag(key: String) -> bool:
	return bool(get_value(key))


static func encounter_rate() -> int:
	return clampi(int(get_value("encounter_rate")), 0, 2)


## 遇敌步数倍率：低=步数拉长少遇敌，高=步数缩短多遇敌。
static func encounter_step_scale() -> float:
	return [2.5, 1.0, 0.4][encounter_rate()]
