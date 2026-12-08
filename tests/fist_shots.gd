extends SceneTree
## 근육 주먹 임팩트·아이콘 캡처. xvfb-run godot --path . -s tests/fist_shots.gd -- <폴더> <접두사>
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://fist"
var pre := "x"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: pre = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://fist_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _main() -> void:
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5: await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("prince")
	sv.rules.weapons = {"fist": 5}
	sv.rules.time = 30.0
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	seed(7)
	for i in 24:
		var e: Dictionary = sv.rules.spawn_enemy(["warrior", "runner", "brute"][i % 3], sv.rules.hero + Vector2.from_angle(i * 0.9) * (120.0 + (i % 5) * 50.0))
		e.hp = 99999.0
		e.max_hp = 99999.0
	await create_timer(0.3).timeout
	sv.view3d.on_fist_slam(180.0, false)
	for n in 8:
		await create_timer(0.06).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s-slam-%d.png" % [pre, n]))
	sv.view3d.on_fist_slam(260.0, true)
	for n in 6:
		await create_timer(0.08).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s-evo-%d.png" % [pre, n]))
	quit(0)
