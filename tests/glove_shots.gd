extends SceneTree
## 영웅 8명이 장갑을 낀 손 위치를 가까이서 찍어 보는 도우미예요.
## xvfb-run godot --path . --resolution 1440x900 -s tests/glove_shots.gd -- <저장할 폴더> [h|armor]  (h 면 어려움 장갑, armor 면 갑옷)
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
var out := "user://glove_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()


func _main() -> void:
	var mode := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	var hard := mode == "h"
	var ids := ["kid", "runny", "gassy", "icy", "rock", "prince", "ddonggun", "ddongyeon"]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.98, 0.94, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -20, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	var heroes := {}
	for i in ids.size():
		var hid: String = ids[i]
		var h := HeroModels.make(hid)
		h.position = Vector3((i % 4) * 3.2 - 4.8, 0, (i / 4) * -3.0)
		root.add_child(h)
		heroes[hid] = h
	await _frames(5)
	for hid in ids:
		var gid := "glove_%s_b" % hid
		if hard:
			gid = "glove_h_%s" % hid
		if mode.begins_with("acc"):    # acc0·acc1·acc2 = 영웅의 n번째 목걸이(장신구)
			var Rules = load("res://scenes/survivor/survivor_rules.gd")
			var mine: Array = []
			for eid in Rules.EQUIP:
				if Rules.EQUIP[eid].slot == "acc" and Rules.EQUIP[eid].hero == hid and not Rules.EQUIP[eid].get("hard", false):
					mine.append(String(eid))
			gid = mine[int(mode.substr(3)) % mine.size()]
		if mode == "armor":
			gid = "armor_%s_b" % hid
		HeroModels.apply_gear(heroes[hid], {"equip": [gid]})
	await _frames(20)
	cam.position = Vector3(0, 4.2, 6.2)
	cam.look_at(Vector3(0, 1.0, -1.5))
	await _frames(5)
	await _save("전체-" + ("어려움" if hard else (mode if mode != "" else "일반")))
	# 영웅별 가까이 (손 확대)
	for hid in ids:
		var p: Vector3 = heroes[hid].position
		cam.position = p + Vector3(0, 1.9, 3.6)
		cam.look_at(p + Vector3(0, 1.0, 0))
		await _frames(30)
		await _save("%s-%s" % [hid, "어려움" if hard else "일반"])
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)
