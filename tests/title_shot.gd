extends SceneTree
## 처음 화면 제목(앱 이름)만 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1560 -s tests/title_shot.gd -- <저장할 png>

const Save := preload("res://scripts/save_data.gd")

var out := "user://title_shot.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	Save.path = "user://title_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("tester_gift_given", true, "gift")
	_main.call_deferred()


func _main() -> void:
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	DirAccess.remove_absolute(Save.path)
	quit(0)
