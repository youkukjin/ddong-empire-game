extends SceneTree
## 무대 10곳 × (졸개 무리 / 중간 보스 / 마지막 보스) 캡처 (창 모드, xvfb):
## xvfb-run godot --path . --resolution 720x1280 -s tests/stage_mob_boss_shots.gd -- <폴더> [무대번호들 쉼표]

const Save := preload("res://scripts/save_data.gd")
var out := "user://shots"
var only: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		for s in args[1].split(","):
			only.append(int(s))
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://mobboss_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("stages_open", 10, "survivor")
	Save.set_value("tester_gift_given", true, "gift")
	_main.call_deferred()


func _main() -> void:
	for st in 10:
		if only.size() > 0 and not (st + 1) in only:
			continue
		for mode in ["mob", "mid", "final"]:
			Save.set_survivor_stage(st)
			change_scene_to_file("res://scenes/survivor/survivor.tscn")
			for i in 6:
				await process_frame
			var sv := current_scene
			sv.skip_intro()
			sv.rules.weapons = {"sword": 2}
			sv.rules.hp = 99999.0
			sv.rules.max_hp = 99999.0
			if mode == "mob":
				for i in 40:
					sv.rules.spawn_enemy(["warrior", "runner", "brute"][i % 3], sv.rules.hero + Vector2.from_angle(i * 0.7) * (200.0 + (i % 7) * 50.0))
			elif mode == "mid":
				var k: String = ["bat", "golem", "wyrm", "captain"][st % 4]
				sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2(120, 200))
				sv.rules.spawn_enemy(k, sv.rules.hero + Vector2(0, -260))
			else:
				sv.rules.time = 301.0
				sv.rules.boss_spawned = true
				var d: Dictionary = sv.rules.spawn_enemy("demon", sv.rules.hero + Vector2(0, -300))
				d.dash = 99.0
			await create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("s%02d-%s.png" % [st + 1, mode]))
			print("saved ", st + 1, mode)
	quit()
