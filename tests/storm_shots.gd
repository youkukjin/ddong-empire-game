extends SceneTree
## 똥 폭풍 단계 표시를 찍어 보는 도우미예요 (창 모드, 2026-12-04).
## xvfb-run godot --path . --resolution 720x1560 -s tests/storm_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
var out := "user://storm_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://storm_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await create_timer(0.5).timeout
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	sv.rules.endless = true
	sv.rules.boss_spawned = true
	sv.rules._mid_index = sv.rules.MID_BOSSES.size()
	for t in [330.0, 361.0, 421.0, 481.0]:
		sv.rules.time = t
		await create_timer(1.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/storm-%d.png" % [out, int(t)])
		print("저장 ", t, " 단계 ", sv.rules.storm_stage)
	DirAccess.remove_absolute(Save.path)
	quit(0)
