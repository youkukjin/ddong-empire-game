extends SceneTree
## 사용자 레벨 화면 캡처 도우미 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/user_level_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
const UserLevel := preload("res://scripts/user_level.gd")
var out := "user://ulv_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://ulv_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("nickname", "도건이", "profile")
	UserLevel.add_xp(1000)
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(40)
	await _save("1-처음화면")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await _frames(30)
	var s = current_scene
	s.rules.kills = 640
	s.rules.time = 300.0
	s.clear_overlay()
	s._finish(false)
	await create_timer(2.1).timeout
	await _save("2-레벨업-축하")
	await create_timer(2.5).timeout
	await _save("3-결과창")
	quit()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
