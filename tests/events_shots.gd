extends SceneTree
## 이벤트 창 화면을 찍어 보는 도우미 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/events_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
var out := "user://events_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://events_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Remote.cache_path = "user://events_shot_remote.json"
	Remote.reset()
	Remote.apply_text('{"format":1,"switches":{"events":true},"events_open":["open","dl_100k","dl_300k","content"]}')
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(40)
	await _save("1-처음화면")
	Remote.apply_text('{"format":1,"switches":{"events":true},"events_open":["open","dl_100k","dl_300k","content"]}')
	var ui = load("res://scenes/title/events_ui.gd").open(current_scene)
	await _frames(20)
	await _save("2-이벤트창")
	ui._on_claim("dl_100k")
	await create_timer(0.7).timeout
	await _save("3-뻥")
	await create_timer(0.5).timeout
	await _save("4-똥전")
	await create_timer(2.0).timeout
	await _save("5-받음")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
