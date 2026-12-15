extends SceneTree
## 각성 중 스킬 모양 확인: xvfb-run godot --path . -s tests/awaken_skill_shots.gd -- <폴더> [영웅...]
const Save := preload("res://scripts/save_data.gd")
var out := "user://awaken_skill_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred(args.slice(1) if args.size() > 1 else ["prince", "ddongyeon", "icy"])


func _main(heroes: Array) -> void:
	Save.path = "user://awaken_skill_save.cfg"
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	for h in heroes:
		for god in [false, true]:
			sv.rules.set_hero(h)
			sv.rules.hp = 9999.0
			sv.rules.max_hp = 9999.0
			sv.rules.god_left = 30.0 if god else 0.0
			await create_timer(4.0).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-%s.png" % [h, "god" if god else "normal"]))
			print("saved ", h, god)
	DirAccess.remove_absolute(Save.path)
	quit(0)
