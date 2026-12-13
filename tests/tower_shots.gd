extends SceneTree
## 무한의 탑 화면 캡처 도우미 (창 모드): xvfb-run godot --path . -s tests/tower_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://tower_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://tower_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	root.size = Vector2i(720, 1280)
	_main.call_deferred()


func _snap(name: String, frames := 8) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _main() -> void:
	change_scene_to_file("res://scenes/survivor/tower_select.tscn")
	await _snap("1-tower-window", 20)
	Save.tower_begin()
	Save.tower_end(23, 21)
	change_scene_to_file("res://scenes/survivor/tower_select.tscn")
	await _snap("2-tower-window-record", 20)
	Save.tower_begin()
	Save.tower_begin()
	change_scene_to_file("res://scenes/survivor/tower_select.tscn")
	await _snap("3-tower-window-done", 20)
	root.size = Vector2i(720, 1560)
	change_scene_to_file("res://scenes/survivor/tower_select.tscn")
	await _snap("4-long-phone", 20)
	root.size = Vector2i(720, 1280)
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _snap("0-title", 40)
	Rules.tower_mode = true
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 10:
		await process_frame
	var g = current_scene
	g.skip_intro()
	for i in 240:
		await process_frame
	await _snap("5-play-floor1")
	g.rules.tower_floor = 4
	g.rules.tower_floor_t = Remote.num("tower_floor_sec") - 0.05
	for i in 14:
		await process_frame
	await _snap("6-floor-cleared", 2)
	for i in 90:
		await process_frame
	await _snap("7-boss-floor-5", 20)
	g.rules.tower_floor = 7
	g.rules.tower_floor_t = Remote.num("tower_floor_sec") - 0.05
	g.rules.tower_cond = "fast"
	for i in 200:
		await process_frame
	await _snap("8-floor-cond", 10)
	g.rules.hp = 0.0
	for i in 60:
		await process_frame
	await _snap("9-result", 10)
	quit(0)
