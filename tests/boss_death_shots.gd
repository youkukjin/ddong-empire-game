extends SceneTree
## 보스가 쓰러지는 연출 연속 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/boss_death_shots.gd -- <폴더> [무대번호]
const Save := preload("res://scripts/save_data.gd")
var out := "user://shots"
var st := 3


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		st = int(args[1]) - 1
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://bossdeath_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("stages_open", 10, "survivor")
	Save.set_value("tester_gift_given", true, "gift")
	_main.call_deferred()


func _main() -> void:
	Save.set_survivor_stage(st)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 6:
		await process_frame
	var sv := current_scene
	sv.skip_intro()
	sv.rules.hp = 99999.0
	sv.rules.max_hp = 99999.0
	var b: Dictionary = sv.rules.spawn_enemy("golem", sv.rules.hero + Vector2(0, -240))
	await create_timer(0.8).timeout
	sv.rules.enemies.erase(b)
	for i in 6:
		await create_timer(0.17).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("d%d.png" % i))
	quit()
