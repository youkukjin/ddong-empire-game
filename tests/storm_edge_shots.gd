extends SceneTree
## 똥폭풍 가장자리 단계별 캡처 (창 모드). 두 번째 인자 long 이면 긴 폰 크기
## xvfb-run godot --path . -s tests/storm_edge_shots.gd -- <폴더> [long]
const Remote := preload("res://scripts/remote_config.gd")
const Save := preload("res://scripts/save_data.gd")
var out := "user://storm_edge_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1 and args[1] == "long":
		root.size = Vector2i(450, 975)
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()

func _main() -> void:
	Save.path = "user://storm_edge_save.cfg"
	DirAccess.remove_absolute(Save.path)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 99999.0
	sv.rules.max_hp = 99999.0
	sv.rules.revive_calm = 9999.0
	for i in 0:
		sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(i * 0.6) * (180.0 + (i % 4) * 40.0))
	for st in [1, 2, 3]:
		sv.rules.time = sv.rules.storm_time() + (st - 1) * 60.0 + 1.0
		for k in 13:
			sv.rules.hp = 99999.0
			sv.rules.invuln = 99.0
			await create_timer(0.2).timeout
		sv.rules.hp = 99999.0
		await _save("stage%d" % st)
	DirAccess.remove_absolute(Save.path)
	quit(0)

func _save(n: String) -> void:
	var sv = current_scene
	sv.rules.choices.clear()
	if sv.overlay_root.has_node("Cards"):
		sv.overlay_root.get_node("Cards").free()
	sv.paused = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)
