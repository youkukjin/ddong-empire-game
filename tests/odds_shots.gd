extends SceneTree
## 옷 확률 창 캡처 도우미: xvfb-run godot --path . --resolution 720x1280 -s tests/odds_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://odds_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://odds_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	change_scene_to_file("res://scenes/survivor/wardrobe.tscn")
	for i in 30:
		await process_frame
	current_scene._show_odds()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("odds.png"))
	quit()
