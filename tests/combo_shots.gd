extends SceneTree
## 합체 필살기 화면을 찍어 보는 도우미 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/combo_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
const Combos := preload("res://scripts/combos.gd")
var out := "user://combo_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://combo_shot_save.cfg"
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
	for id in ["kid_candywave", "rock_meteor", "gassy_balloon", "yeon_galaxy", "gun_getgeun", "yeon_blackhole"]:
		var c := Combos.info(id)
		Save.set_value("hero", c.hero, "survivor")
		change_scene_to_file("res://scenes/survivor/survivor.tscn")
		await _frames(30)
		var sc = current_scene
		sc.clear_overlay()
		sc.start_play()
		await _frames(10)
		var r = sc.rules
		r.set_hero(c.hero)    # 아직 안 연 영웅도 시험으로 쓰려고
		r.hp = 1e9
		r.max_hp = 1e9
		for i in 30:
			var e = r.spawn_enemy("warrior" if i % 3 else "brute", r.hero + Vector2.from_angle(i * 0.9) * (150.0 + i * 12.0))
			e.hp = 5000.0
			e.max_hp = 5000.0
		r.weapons = {}
		r.weapons[c.a] = 3
		r.weapons[c.b] = 3
		while r.combo_fired.is_empty():
			await process_frame
		await _frames(3)
		await _save(id + "-1")
		await _frames(8)
		await _save(id + "-2")
		await _frames(10)
		await _save(id + "-3")
	quit()
