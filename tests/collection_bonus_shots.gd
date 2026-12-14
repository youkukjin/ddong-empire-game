extends SceneTree
## 수집 보너스 창 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/collection_bonus_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://cb_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://cb_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for id in ["m_warrior", "m_runner", "m_brute", "b0_bat", "b0_golem", "b0_demon", "r_mutant"]:
		Save.set_value(id, 2, "codex")
	Save.set_value("farts", 99999, "titles")
	Save.set_value("kills", 99999, "titles")
	change_scene_to_file("res://scenes/title/collection_ui.tscn")
	for i in 40:
		await process_frame
	current_scene.call("_show_bonus")
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/bonus.png")
	quit()
