extends SceneTree
## 초월 화면(스킬 강화창 Lv50 → ★, 캐릭터 고르기)과 3D 오라를 찍어요 (창 모드, 2026-12-13)
## xvfb-run godot --path . --resolution 720x1280 -s tests/star_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
var out := "user://star_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://star_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _snap(name: String, secs := 0.0) -> void:
	await create_timer(secs).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("저장 ", name)


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 90000, "survivor")
	Save.set_value("hero_lv_kid", 100, "survivor")
	Save.set_value("hstar_kid", 3, "survivor")
	for s in ["marbles", "slingshot", "plane", "squirt", "candy", "rope"]:
		Save.set_value("sk_kid_" + s, 50, "survivor")
	Save.set_value("star_kid_marbles", 2, "survivor")
	Save.set_value("star_kid_slingshot", 5, "survivor")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(0.8).timeout
	await _snap("1-캐릭터고르기")
	current_scene._open_skills("kid")
	await _snap("2-스킬강화창", 0.5)
	current_scene._panel.queue_free()
	Save.set_value("stages_open", 1, "survivor")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await create_timer(0.6).timeout
	current_scene.skip_intro()
	await _snap("3-판-오라", 1.5)
	quit()
