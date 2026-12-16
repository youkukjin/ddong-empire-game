extends SceneTree
## 구글 플레이 스토어용 스크린샷 (1080x1920, 한국어):
## LANG=ko_KR.UTF-8 xvfb-run -a godot --path . --resolution 1080x1920 -s tests/store_shots.gd -- <폴더>

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")

var out := "user://store_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://store_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 48210, "survivor")
	Save.set_value("stages_open", 10, "survivor")
	for h in Rules.HEROES:
		Save.set_value("hero_" + String(h), true, "survivor")
	for id in Rules.EQUIP:
		Save.set_value("eq_own_" + String(id), true, "survivor")
	for h in Rules.HEROES:
		for sl in Rules.EQUIP_SLOTS:
			for eid in Rules.EQUIP:
				if Rules.EQUIP[eid].slot == sl and Rules.EQUIP[eid].hero == String(h):
					Save.set_equipped(sl, String(eid), String(h))
					break
	Save.set_survivor_hero("prince")
	await _open("res://scenes/title/title_screen.tscn", 90)
	await _save("01-title")
	await _open("res://scenes/title/chapter_select.tscn", 40)
	await _save("02-stage-select")
	# 전투: 꼬마똥, 1번 무대
	Save.set_survivor_hero("kid")
	Save.set_survivor_stage(0)
	var sv := await _game(["warrior", "runner", "brute"], 70)
	sv.rules.weapons = {"slingshot": 5, "plane": 4, "candy": 4, "marbles": 3}
	sv.rules.facing = Vector2(0, -1)
	await create_timer(3.2).timeout
	await _save("03-battle")
	# 전투: 금똥왕 각성
	Save.set_survivor_hero("prince")
	Save.set_survivor_stage(3)
	sv = await _game(["warrior", "runner", "brute"], 50)
	sv.rules.god_left = 30.0
	sv.rules.facing = Vector2(0, 1)
	await create_timer(1.8).timeout
	sv.view3d.on_god_wave(460.0)
	await create_timer(0.35).timeout
	await _save("04-awaken")
	# 보스
	Save.set_survivor_stage(5)
	sv = await _game([], 0)
	sv.rules.enemies.clear()
	sv.rules.boss_spawned = true
	sv.rules.time = 301.0
	var d: Dictionary = sv.rules.spawn_enemy("demon", sv.rules.hero + Vector2(0, -330))
	d.dash = 99.0
	sv.rules.spawn_enemy("captain", sv.rules.hero + Vector2(-280, 150))
	await create_timer(1.0).timeout
	await _save("05-boss")
	# 메뉴
	await _open("res://scenes/survivor/hero_select.tscn", 60)
	await _save("06-heroes")
	Runes.cheat_fill("prince")
	Save.set_value("coins", 99999, "survivor")
	var sel: Node = current_scene
	sel._open_skills("prince")
	await _frames(40)
	await _save("07-skills")
	await _open("res://scenes/survivor/wardrobe.tscn", 40)
	await _save("08-wardrobe")
	quit()


func _game(kinds: Array, n: int) -> Node:
	var sv := await _open("res://scenes/survivor/survivor.tscn", 5)
	sv.skip_intro()
	sv.rules.hp = 99999.0
	sv.rules.max_hp = 99999.0
	for i in n:
		var e: Dictionary = sv.rules.spawn_enemy(kinds[i % kinds.size()], sv.rules.hero + Vector2.from_angle(i * 0.7) * (220.0 + (i % 9) * 60.0))
		e.hp = 99999.0
		e.max_hp = 99999.0
	return sv


func _open(path: String, wait: int) -> Node:
	paused = false
	change_scene_to_file(path)
	await _frames(wait)
	return current_scene


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
