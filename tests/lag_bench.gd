extends SceneTree
## 강화창 열기·강화 누르기 시간(ms)을 재는 도우미: godot --path . -s tests/lag_bench.gd
const Save := preload("res://scripts/save_data.gd")
const Runes := preload("res://scenes/survivor/runes.gd")

func _initialize() -> void:
	Save.path = "user://lag_bench_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _main() -> void:
	Runes.cheat_fill("kid")
	Save.set_value("coins", 99999999, "survivor")
	var t := Time.get_ticks_usec()
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(1.0).timeout
	var sel = current_scene
	t = Time.get_ticks_usec()
	sel._open_skills("kid")
	print("열기 ms: ", (Time.get_ticks_usec() - t) / 1000.0)
	await process_frame
	await process_frame
	var kit: Array = Rules_kit()
	t = Time.get_ticks_usec()
	for i in 10:
		sel._skill_up(String(kit[0]))
	print("강화 10번 ms/번: ", (Time.get_ticks_usec() - t) / 10000.0)
	t = Time.get_ticks_usec()
	for i in 10:
		sel._level_up("kid")
	print("캐릭터 강화 ms/번: ", (Time.get_ticks_usec() - t) / 10000.0)
	t = Time.get_ticks_usec()
	for i in 30:
		await process_frame
	print("프레임 ms: ", (Time.get_ticks_usec() - t) / 30000.0)
	quit()

func Rules_kit() -> Array:
	return load("res://scenes/survivor/survivor_rules.gd").kit_of("kid")
