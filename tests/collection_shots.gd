extends SceneTree
## 수집 화면(도감 등) 캡처 도우미 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/collection_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://collection_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://collection_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for id in ["m_warrior", "m_runner", "m_brute", "m_archer", "b0_bat", "b0_golem", "b0_wyrm", "b0_captain", "b0_demon", "b5_demon", "r_mutant"]:
		Save.set_value(id, 2 if id != "m_archer" else 1, "codex")
	for id in ["hat_cap", "hat_flower", "shoe_rain", "acc_lollipop", "hat_t1_kid", "glove_t3_kid", "armor_t6_kid"]:
		Save.set_value("eq_own_" + id, true, "survivor")
	Save.set_equipped("hat", "hat_t1_kid", "kid")
	Save.set_equipped("glove", "glove_t3_kid", "kid")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(40)
	await _save("1-처음화면")
	change_scene_to_file("res://scenes/title/collection_ui.tscn")
	await _frames(30)
	await _save("2-도감-위")
	var sc: ScrollContainer = current_scene.find_child("RowScroll", true, false)
	sc.scroll_vertical = 700
	await _frames(20)
	await _save("3-도감-중간")
	sc.scroll_vertical = 2400
	await _frames(20)
	await _save("4-도감-아래")
	var ob: Button = current_scene.find_child("Tab_outfit", true, false)
	ob.pressed.emit()
	await _frames(40)
	await _save("5-옷-위")
	var sc2: ScrollContainer = current_scene.find_child("RowScroll", true, false)
	sc2.scroll_vertical = 600
	await _frames(40)
	await _save("6-옷-아래")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
