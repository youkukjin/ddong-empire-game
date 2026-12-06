extends SceneTree
## 레이드 화면 캡처 도우미 (창 모드): xvfb-run godot --path . -s tests/raid_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://raid_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://raid_shot_save.cfg"
	Save.set_value("coins", 25000, "survivor")
	root.size = Vector2i(720, 1280)
	_main.call_deferred()


func _snap(name: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _screen(name: String) -> void:
	change_scene_to_file("res://scenes/survivor/raid_select.tscn")
	await _snap(name)


func _main() -> void:
	await _screen("1-raid-window")
	Save.raid_begin("mutant")
	await _screen("1c-free-used-ad-button")
	Save.raid_begin("mutant")
	Save.raid_begin("mutant")
	await _screen("1d-daily-exhausted")
	Save.raid_end(true, 1.0)
	await _screen("1e-cleared")
	root.size = Vector2i(720, 1560)
	await _screen("1f-long-phone")
	root.size = Vector2i(720, 1280)
	Rules.raid_pick = "octo"
	change_scene_to_file("res://scenes/survivor/raid_select.tscn")
	await _snap("1b-raid-window-octo")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	for i in 30:
		await process_frame
	await _snap("0-title-raid-button")
	Rules.raid_pick = "octo" if OS.get_cmdline_user_args().size() > 1 else "mutant"
	Rules.raid_mode = true
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 10:
		await process_frame
	var s = current_scene
	s.skip_intro()
	for i in 90:
		await process_frame
	s.rules._raid_next = 0.05
	while s.rules.raid_warn_left <= 0.0:
		await process_frame
	for i in 4:
		await process_frame
	await _snap("2-raid-warn")
	for i in 150:
		await process_frame
	await _snap("3-raid-slam")
	quit(0)
