extends SceneTree
## 각성 시작 충격·스킬 나가는 모양 확인: xvfb-run godot --path . -s tests/awaken_wave_shots.gd -- <폴더> [영웅...]
const Save := preload("res://scripts/save_data.gd")
var out := "user://awaken_wave_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred(args.slice(1) if args.size() > 1 else ["prince", "kid", "runny", "gassy", "icy", "rock", "ddongyeon", "ddonggun"])


func _main(heroes: Array) -> void:
	Save.path = "user://awaken_wave_save.cfg"
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 20:
		await process_frame
	var sv = current_scene
	for i in 100:
		if sv != null and sv.has_method("skip_intro"):
			break
		await create_timer(0.1).timeout
		sv = current_scene
	sv.skip_intro()
	for h in heroes:
		sv.rules.set_hero(h)
		sv.rules.hp = 9999.0
		sv.rules.max_hp = 9999.0
		sv.rules.god_left = 30.0
		sv.rules.facing = Vector2(0, 1)
		for i in 14:
			var e: Dictionary = sv.rules.spawn_enemy(["warrior", "runner", "brute"][i % 3], sv.rules.hero + Vector2.from_angle(i * 0.9) * (200.0 + (i % 5) * 80.0))
			e.hp = 99999.0
			e.max_hp = 99999.0
		await create_timer(2.0).timeout
		sv.view3d.on_god_wave(460.0)
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s-wave.png" % h))
		await create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s-skill.png" % h))
		sv.rules.god_left = 0.0
		print("saved ", h)
	DirAccess.remove_absolute(Save.path)
	quit(0)
