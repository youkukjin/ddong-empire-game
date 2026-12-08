extends SceneTree
## 금왕관을 먹으면 철퇴가 늘어나 보이는지 찍어요 (2026-12-08)
## godot --path . -s tests/chain_crown_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")


func _initialize() -> void:
	Save.path = "user://gallery_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	var out := "user://chain"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv := current_scene
	sv.skip_intro()
	sv.rules.set_hero("prince")
	sv.rules.weapons = {"chain": 4}
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	for crown in [0, 1, 2]:
		sv.rules.passives["crown"] = crown
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var vis := 0
		for b in sv.view3d._balls:
			if b.visible:
				vis += 1
		print("crown ", crown, " rules ", sv.rules.chain_balls().size(), " visible ", vis)
		root.get_texture().get_image().save_png(out.path_join("crown%d.png" % crown))
	quit(0)
