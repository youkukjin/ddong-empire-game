extends SceneTree
## 게임오버(쓰러짐) 결과 창과 영웅 8명의 사망 그림을 찍어요.
## xvfb-run godot --path . -s tests/death_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
var out := "user://death_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://death_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	for id in ["kid", "runny", "gassy", "icy", "rock", "prince", "ddonggun", "ddongyeon"]:
		change_scene_to_file("res://scenes/survivor/survivor.tscn")
		for i in 5:
			await process_frame
		var sv = current_scene
		sv.skip_intro()
		sv.rules.set_hero(id)
		for i in 3:
			await process_frame
		sv.rules.time = 95.0
		sv.rules.kills = 123
		sv._finish(false)
		await create_timer(2.6).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("death-%s.png" % id))
		print("saved ", id)
	DirAccess.remove_absolute(Save.path)
	quit(0)
