extends SceneTree
## 절전 모드·프레임 제한 확인. 실행: godot --headless --path . -s tests/power_saver_test.gd
const PowerSaver := preload("res://scripts/power_saver.gd")
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func _init() -> void:
	Save.path = "user://test_power_saver.cfg"
	DirAccess.remove_absolute(Save.path)
	Remote.cache_path = "user://test_power_saver_remote.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	PowerSaver.apply()
	check(not PowerSaver.saver_on() and Engine.max_fps == 60, "처음엔 보통 모드 60프레임")
	PowerSaver.set_saver(true)
	check(PowerSaver.saver_on() and Engine.max_fps == 30, "절전 모드를 켜면 30프레임")
	PowerSaver.set_saver(false)
	check(not PowerSaver.saver_on() and Engine.max_fps == 60, "끄면 다시 60프레임")
	DirAccess.remove_absolute(Save.path)
	quit(1 if fails > 0 else 0)
