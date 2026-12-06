extends SceneTree
## 개그 캡처 도우미 (창 모드): xvfb-run godot --path . --resolution 720x1280 -s tests/gags_shots.gd -- <저장 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://gags_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://gags_shots_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("stages_open", 10, "survivor")
	for h in ["gassy", "icy", "rock", "prince", "ddonggun", "ddongyeon"]:
		Save.set_value("hero_" + h, true, "survivor")
	root.size = Vector2i(720, 1280)
	_main.call_deferred()


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)


func _open(hero: String) -> Node:
	Save.set_survivor_hero(hero)
	Save.set_survivor_stage(0)
	paused = false
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 6:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 99999.0
	sv.rules.max_hp = 99999.0
	return sv


func _main() -> void:
	# 1) 영웅마다 쓰러짐 (끝 모습)
	for h in ["kid", "runny", "gassy", "icy", "rock", "prince", "ddonggun", "ddongyeon"]:
		var sv = await _open(h)
		await create_timer(0.3).timeout
		sv.view3d.gag_lose()
		await create_timer(1.1).timeout
		await _shot("1-쓰러짐-" + h)
	# 2) 졸개: 방귀에 맞아 뱅글
	var sv2 = await _open("gassy")
	var r = sv2.rules
	for i in 14:
		var e: Dictionary = r.spawn_enemy("brute" if i % 3 == 0 else "warrior", r.hero + Vector2.from_angle(i * 0.45) * (90.0 + (i % 3) * 30.0))
		e.speed = 0.0
		e.hp = 99999.0
	await create_timer(0.3).timeout
	r.fart_blast()
	for e in r.enemies:
		if e.has("spin_t"):
			e.hat_off = true
			e.hat_pop = true
	await create_timer(0.35).timeout
	await _shot("2-졸개-뱅글")
	# 3) 보스 한마디
	var sv3 = await _open("prince")
	var b: Dictionary = sv3.rules.spawn_enemy("golem", sv3.rules.hero + Vector2(0, -330))
	b.speed = 0.0
	sv3._on_event({"type": "boss", "enemy": b, "text": "바위 똥 골렘: 쿵... 나 변비야..."})
	await create_timer(1.55).timeout
	await _shot("3-보스-한마디")
	# 4) 레벨업 카드 + 영웅 한마디
	var sv4 = await _open("icy")
	sv4.rules.xp = sv4.rules.xp_needed()
	await create_timer(0.8).timeout
	await _shot("4-레벨업-한마디")
	# 5) 전설 옷 상자
	var sv5 = await _open("rock")
	sv5.view3d.on_outfit_drop(sv5.rules.hero + Vector2(0, -160), 4)
	await create_timer(0.25).timeout
	await _shot("5-전설상자-터짐")
	# 6) 결과 창 칭호
	var sv6 = await _open("ddonggun")
	sv6._fart_n = 3000
	sv6.rules.kills = 412
	sv6._finish(false)
	await create_timer(2.2).timeout
	await _shot("6-결과-칭호")
	quit()
