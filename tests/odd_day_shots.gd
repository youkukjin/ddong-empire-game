extends SceneTree
## 오늘의 황당 규칙 화면을 찍어 보는 도우미 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/odd_day_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
const OddDay := preload("res://scripts/odd_day.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://odd_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://odd_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)

func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("stamps", 9, "odd")
	for wd in 7:
		OddDay.fake_weekday = wd
		change_scene_to_file("res://scenes/survivor/odd_select.tscn")
		await _frames(50)
		await _save("rule-%d-%s" % [wd, OddDay.today_rule()])
	for id in ["rain", "slippery", "tiny", "kingfart"]:
		Rules.odd_mode = id
		change_scene_to_file("res://scenes/survivor/survivor.tscn")
		await _frames(30)
		var sc = current_scene
		sc.clear_overlay()
		sc.start_play()
		await create_timer(8.0).timeout
		await _save("play-" + id)
	quit()
