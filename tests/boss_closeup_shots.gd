extends SceneTree
## 보스·레이드 보스 가까이 캡처 (보스 둘레만 잘라 저장): xvfb-run godot --path . --resolution 720x1280 -s tests/boss_closeup_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://shots"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://bosscl_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("stages_open", 10, "survivor")
	Save.set_value("tester_gift_given", true, "gift")
	_main.call_deferred()
func _main() -> void:
	for c in [["raid-mutant", 0, "mutant", true], ["raid-octo", 0, "octo", true], ["bat", 0, "bat", false], ["golem", 1, "golem", false],
			["wyrm", 4, "wyrm", false], ["captain", 3, "captain", false], ["demon", 0, "demon", false], ["dragon", 5, "demon", false]]:
		Save.set_survivor_stage(c[1])
		if c[3]:
			Rules.raid_mode = true
			Rules.raid_pick = c[2]
		change_scene_to_file("res://scenes/survivor/survivor.tscn")
		for i in 6: await process_frame
		var sv := current_scene
		sv.skip_intro()
		sv.rules.hp = 99999.0
		sv.rules.max_hp = 99999.0
		var e: Dictionary
		if c[3]:
			await create_timer(0.6).timeout
			e = sv.rules.raid_boss()
		else:
			e = sv.rules.spawn_enemy(c[2], sv.rules.hero + Vector2(0, -120))
		if e.is_empty():
			print("no boss ", c[0]); continue
		e.speed = 0.0
		e.skill_cd = 999.0
		await create_timer(1.3).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var f: Vector2 = sv.view3d.get_viewport().get_camera_3d().unproject_position(sv.view3d.to3(e.pos) + Vector3(0, 1.0, 0)) if sv.view3d.get_viewport().get_camera_3d() else Vector2(360, 400)
		var r := Rect2i(int(f.x) - 200, int(f.y) - 200, 400, 400).intersection(Rect2i(0, 0, 720, 1280))
		img.get_region(r).save_png(out.path_join(c[0] + ".png"))
		print("saved ", c[0], " ", f)
	quit()
