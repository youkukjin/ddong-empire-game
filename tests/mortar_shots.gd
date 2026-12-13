extends SceneTree
## 포격 똥(범위 공격 원거리) 화면 캡처 (창 모드, xvfb):
## xvfb-run godot --path . --resolution 720x1280 -s tests/mortar_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://mortar_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://boss_skill_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("stages_open", 10, "survivor")
	root.size = Vector2i(720, 1280)
	_main.call_deferred()


func _main() -> void:
	# 원거리 똥: [무대, 파일, 예고 뒤 기다리는 시간]
	for c in [[0, "m1-포격-예고-성마당", 0.5], [0, "m1b-포격-터짐-성마당", 1.75], [2, "m2-포격-예고-얼음동굴", 0.5], [8, "m3-포격-예고-구름왕국", 0.5]]:
		Save.set_survivor_stage(c[0])
		paused = false
		change_scene_to_file("res://scenes/survivor/survivor.tscn")
		for i in 6:
			await process_frame
		var sv = current_scene
		sv.skip_intro()
		var r = sv.rules
		r.hp = 99999.0
		r.max_hp = 99999.0
		for k in 3:
			var a = r.spawn_enemy("mortar", r.hero + Vector2(-380 + k * 380, -420))
			a.speed = 0.0
			a.hp = 1e9
			a.shot_cd = 0.0
		await create_timer(float(c[2])).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(String(c[1]) + ".png"))
		print("saved ", c[1])
	quit()
