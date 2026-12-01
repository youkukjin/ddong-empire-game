extends SceneTree
## 밝은 처음 화면과 이어지는 메뉴 화면을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1560 -s tests/title_bright_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")

var out := "user://title_bright_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://title_bright_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.record_chapter_win(1, 3)
	await _scene("res://scenes/title/title_screen.tscn", "1-처음화면", 40)
	await _scene("res://scenes/title/chapter_select.tscn", "2-장고르기", 20)
	await _scene("res://scenes/survivor/hero_select.tscn", "3-캐릭터고르기", 40)
	quit(0)


func _scene(path: String, n: String, frames: int) -> void:
	change_scene_to_file(path)
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("찍음: ", n)
