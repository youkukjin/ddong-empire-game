extends SceneTree
## 지옥 화면(무대 고르기 난이도 셋, 지옥 판)을 찍어요 (창 모드, 2026-12-13)
## xvfb-run godot --path . --resolution 720x1280 -s tests/hell_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
var out := "user://hell_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://hell_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _snap(name: String, secs := 0.0) -> void:
	await create_timer(secs).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("저장 ", name)


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 5000, "survivor")
	Save.set_value("normal_all_clear", true, "survivor")
	Save.set_value("stages_open", 10, "survivor")
	Save.set_value("hard_all_clear", false, "survivor")
	Save.set_value("hard_stages_open", 10, "survivor")
	change_scene_to_file("res://scenes/title/chapter_select.tscn")
	await _snap("1-어려움-지옥잠김", 0.8)
	Save.set_value("hard_all_clear", true, "survivor")
	Save.set_survivor_hell(true)
	change_scene_to_file("res://scenes/title/chapter_select.tscn")
	await _snap("2-지옥", 0.8)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await create_timer(0.6).timeout
	current_scene.skip_intro()
	var r = current_scene.rules
	for i in 10:
		var a := TAU * i / 10.0
		r.spawn_enemy("warrior", r.hero + Vector2(cos(a), sin(a)) * (170.0 + 60.0 * (i % 3)))
	await _snap("3-지옥-판", 1.2)
	quit()
