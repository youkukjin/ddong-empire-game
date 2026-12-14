extends SceneTree
## 원거리 똥·보스 두 번째 스킬 화면 캡처 (창 모드, xvfb):
## xvfb-run godot --path . --resolution 720x1280 -s tests/archer_boss_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://archer_boss_shots"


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
	for c in [[0, "1-원거리-예고-성마당", 0.4], [0, "1b-원거리-탄-성마당", 1.3], [2, "2-원거리-예고-얼음동굴", 0.4], [8, "3-원거리-탄-구름왕국", 1.3]]:
		Save.set_survivor_stage(c[0])
		paused = false
		change_scene_to_file("res://scenes/survivor/survivor.tscn")
		for i in 20:
			await process_frame
		var sv = current_scene
		sv.skip_intro()
		var r = sv.rules
		r.hp = 99999.0
		r.max_hp = 99999.0
		for k in 3:
			var a = r.spawn_enemy("archer", r.hero + Vector2(-380 + k * 380, -420))
			a.speed = 0.0
			a.hp = 1e9
			a.shot_cd = 0.0
		await create_timer(float(c[2])).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(String(c[1]) + ".png"))
		print("saved ", c[1])
	# 보스 두 번째 스킬
	for c in [[0, "bat", "4-박쥐-급강하", 0.5], [0, "golem", "5-골렘-지진줄기", 0.6], [1, "wyrm", "6-드래곤-불덩이비", 0.9],
			[3, "captain", "7-무사대장-회오리베기", 0.5], [0, "demon", "8-대마왕-암흑구슬", 1.0], [5, "demon", "9-똥드래곤-포효파동", 0.5]]:
		Save.set_survivor_stage(c[0])
		paused = false
		change_scene_to_file("res://scenes/survivor/survivor.tscn")
		for i in 20:
			await process_frame
		var sv = current_scene
		sv.skip_intro()
		var r = sv.rules
		r.hp = 99999.0
		r.max_hp = 99999.0
		r.boss_spawned = true
		var e: Dictionary = r.spawn_enemy(c[1], r.hero + Vector2(0, -360))
		e.speed = 0.0
		e.skill_cd = 0.0
		e.skill_n = 1
		await create_timer(float(c[3])).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(String(c[2]) + ".png"))
		print("saved ", c[2])
	quit()
