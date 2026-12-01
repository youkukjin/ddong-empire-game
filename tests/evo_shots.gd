extends SceneTree
## 스킬 진화 순간을 연속으로 찍어요 (창 모드, xvfb).
## godot --path . -s tests/evo_shots.gd -- <저장할 폴더> [캐릭터:무기 ...]

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")

var out := "user://evo"
var pairs: Array = [["prince", "sword"], ["prince", "beam"], ["kid", "slingshot"]]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		pairs = []
		for i in range(1, args.size()):
			pairs.append(String(args[i]).split(":"))
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://evo_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	for p in pairs:
		await _one(p[0], p[1])
	DirAccess.remove_absolute(Save.path)
	quit(0)


func _one(h: String, w: String) -> void:
	paused = false
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero(h)
	sv.rules.weapons = {w: Rules.MAX_LEVEL}
	sv.rules.passives[Rules.WEAPONS[w].pair] = 1
	sv.rules.time = 30.0
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	sv.rules.facing = Vector2(0, 1)
	seed(7)
	for i in 30:
		var e: Dictionary = sv.rules.spawn_enemy(["warrior", "runner", "brute"][i % 3], sv.rules.hero + Vector2.from_angle(i * 0.9) * (170.0 + (i % 6) * 70.0))
		e.hp = 99999.0
		e.max_hp = 99999.0
	await create_timer(0.6).timeout
	sv.rules.choices = sv.rules.make_choices()
	var idx := 0
	for i in sv.rules.choices.size():
		if sv.rules.choices[i].kind == "evolve":
			idx = i
	sv.choose_card(idx)
	var t0 := Time.get_ticks_msec()
	for n in 6:
		await create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(out.path_join("%s-%s-%d.png" % [h, w, n]))
	print("saved ", h, " ", w, " ", Time.get_ticks_msec() - t0, "ms")
