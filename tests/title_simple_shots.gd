extends SceneTree
## 단순해진 첫 화면과 설정 창 캡처 도우미
## xvfb-run godot --path . --resolution 720x1560 -s tests/title_simple_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://title_simple_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://title_simple_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	for i in 40:
		await process_frame
	await _shot("1-처음화면")
	current_scene.call("_open_settings")
	for i in 5:
		await process_frame
	await _shot("2-설정창")
	quit(0)

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
