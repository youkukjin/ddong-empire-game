extends SceneTree
## 무대 고르기 화면 3D 배경을 무대마다 찍어요.
## xvfb-run godot --path . --resolution 720x1280 -s tests/stage_backdrop_shots.gd -- <폴더>

const Save := preload("res://scripts/save_data.gd")
var out := "user://backdrop_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://backdrop_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for i in 10:
		Save.set_survivor_stage(i)
		change_scene_to_file("res://scenes/title/chapter_select.tscn")
		for k in 25:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("stage%02d.png" % (i + 1)))
	quit()
