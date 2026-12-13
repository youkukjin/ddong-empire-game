extends SceneTree
## 부적 15가지 창 캡처 (2026-12-13 수집). xvfb-run godot --path . --resolution 720x1280 -s tests/charms15_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://charm15_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://charm15_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for k in ["falls", "kills", "storms", "clears", "farts", "runs", "taken", "minutes", "bosses", "clean"]:
		Save.set_value(k, 999999, "titles")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(0.8).timeout
	current_scene._open_charm("kid")
	await create_timer(1.0).timeout
	await _save("부적-위")
	var sc: ScrollContainer = current_scene.find_child("CharmScroll", true, false)
	sc.scroll_vertical = 700
	await create_timer(0.8).timeout
	await _save("부적-중간")
	sc.scroll_vertical = 5000
	await create_timer(0.8).timeout
	await _save("부적-아래")
	quit()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
