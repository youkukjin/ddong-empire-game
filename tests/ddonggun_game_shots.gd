extends SceneTree
## 똥건 게임 화면 캡처 도우미 (창 모드)
## xvfb-run godot --path . -s tests/ddonggun_game_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://ddonggun_game_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()

func _main() -> void:
	DirAccess.remove_absolute("user://ddonggun_save.cfg")
	Save.path = "user://ddonggun_save.cfg"
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	for i in 10:
		await process_frame
	await create_timer(0.8).timeout
	var hl = current_scene.get_node("HeroList")
	hl.scroll_vertical = 1300
	await create_timer(0.4).timeout
	await _save("hero-select")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("ddonggun")
	sv.rules.weapons = {"headbutt": 3, "dungfly": 3, "pushup": 2, "mob": 2, "tackle": 2, "musclearmor": 2}
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	for i in 30:
		sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(i * 0.6) * (180.0 + (i % 4) * 40.0))
	await create_timer(1.8).timeout
	if sv.overlay_root.has_node("Cards"):
		sv.overlay_root.get_node("Cards").visible = false
	await _save("in-game")
	sv.rules.muscle_lv = {"arm": 2, "leg": 1, "belly": 1, "head": 0}
	await create_timer(0.3).timeout
	await _save("in-game-muscle")
	sv.rules.god_left = 30.0
	await create_timer(1.2).timeout
	await _save("in-game-awaken")
	DirAccess.remove_absolute(Save.path)
	quit(0)

func _save(n: String) -> void:
	if n != "hero-select":
		var sv = current_scene
		sv.rules.choices.clear()
		if sv.overlay_root.has_node("Cards"):
			sv.overlay_root.get_node("Cards").free()
		sv.paused = false
		for i in 3:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)
