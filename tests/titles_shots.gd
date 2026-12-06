extends SceneTree
## 칭호 미션·처음 메뉴 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/titles_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Titles := preload("res://scripts/titles.gd")
var out := "user://titles_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://titles_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Titles.record_run({"farts": 5200, "kills": 5500, "bosses": 8, "cleared": true, "taken": 3000.0, "time": 400.0})
	Titles.set_equipped("fart2")
	const Daily := preload("res://scripts/daily_missions.gd")
	Daily.record({"farts": 400, "kills": 3000, "bosses": 10, "runs": 1, "minutes": 3})
	for sc in ["chapter_select", "titles_ui", "daily_ui"]:
		change_scene_to_file("res://scenes/title/%s.tscn" % sc)
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(sc + ".png"))
	quit()
