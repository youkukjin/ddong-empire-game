extends SceneTree
## 보스 고유 스킬 예고 화면 캡처 (창 모드, xvfb):
## xvfb-run godot --path . --resolution 720x1280 -s tests/boss_skill_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://boss_skill_shots"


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
	# [무대, 보스, 파일 이름, 예고 뒤 기다리는 시간]
	for c in [[0, "bat", "1-박쥐-초음파링", 0.5], [0, "golem", "2-골렘-바위쿵", 0.6], [1, "wyrm", "3-드래곤-세갈래숨결", 0.5],
			[3, "captain", "4-무사대장-돌격베기", 0.5], [0, "demon", "5-대마왕-어둠십자", 0.5], [0, "demon", "5b-대마왕-비스듬십자", 1.6],
			[5, "demon", "6-똥드래곤-불꽃별", 0.5], [5, "demon", "6b-똥드래곤-불꽃별-띠", 1.9]]:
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
		r.boss_spawned = true
		var e: Dictionary = r.spawn_enemy(c[1], r.hero + Vector2(0, -360))
		e.speed = 0.0
		e.skill_cd = 0.0
		await create_timer(float(c[3])).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(String(c[2]) + ".png"))
		print("saved ", c[2])
		if out.contains("boss-impact"):    # 터진 직후 3D 임팩트 (예고 시간 + 0.18초)
			await create_timer(maxf(0.0, float(r.BOSS_SKILLS[r.boss_skill_key(c[1])].warn) - float(c[3])) + 0.18).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(String(c[2]) + "-터짐.png"))
	quit()
