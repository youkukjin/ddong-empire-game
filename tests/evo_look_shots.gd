extends SceneTree
## 진화 전후 스킬 모양 비교: xvfb-run godot --path . -s tests/evo_look_shots.gd -- <폴더> [영웅...]
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://evo_look_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred(args.slice(1) if args.size() > 1 else ["prince", "kid", "runny", "gassy", "icy", "rock", "ddongyeon", "ddonggun"])


func _main(heroes: Array) -> void:
	Save.path = "user://evo_look_save.cfg"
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
		for evo in [false, true]:
			var r = sv.rules
			r.set_hero(h)
			r.hp = 9999.0
			r.max_hp = 9999.0
			r.god_left = 0.0
			r.god_gauge = 0.0
			r.enemies.clear()
			r.shots.clear()
			r.weapons = {}
			r.evolved = {}
			for w in Rules.hero_kit(h):
				r.weapons[w] = Rules.MAX_LEVEL
				if evo:
					r.evolved[w] = true
			r.facing = Vector2(0, 1)
			seed(7)
			for i in 18:
				var e: Dictionary = r.spawn_enemy(["warrior", "runner", "brute"][i % 3], r.hero + Vector2.from_angle(i * 0.9) * (200.0 + (i % 5) * 80.0))
				e.hp = 99999.0
				e.max_hp = 99999.0
			await create_timer(1.6).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-%s.png" % [h, "evo" if evo else "normal"]))
			print("saved ", h, evo)
	DirAccess.remove_absolute(Save.path)
	quit(0)
