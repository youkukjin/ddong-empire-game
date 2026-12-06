extends SceneTree
## 코믹 부적 화면과 3D 연출을 찍어 보는 도우미예요 (창 모드, 2026-12-06).
## xvfb-run godot --path . --resolution 720x1280 -s tests/charms_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Charms := preload("res://scenes/survivor/charms.gd")
var out := "user://charm_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://charm_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _snap(name: String, secs := 0.0) -> void:
	await create_timer(secs).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("저장 ", name)


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 5000, "survivor")
	for h in ["gassy", "icy", "rock", "prince"]:
		Save.set_value("hero_" + h, true, "survivor")
	# 부적 창: 일부만 열린 모습 (미션 진행 중)
	Save.set_value("falls", 12, "titles")
	Save.set_value("kills", 1800, "titles")
	Save.set_value("farts", 1500, "titles")
	Charms.equip("kid", "tissue")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(0.8).timeout
	await _snap("0-캐릭터고르기-부적단추")
	current_scene._open_charm("kid")
	await _snap("1-부적창-일부열림", 0.8)
	current_scene.get_node("CharmUI")._press("freshener")
	await _snap("2-부적창-방향제끼움", 0.3)
	# 모두 열린 모습
	for k in ["falls", "kills", "storms", "clears", "farts", "runs"]:
		Save.set_value(k, 99999, "titles")
	current_scene.get_node("CharmUI").queue_free()
	await create_timer(0.2).timeout
	current_scene._open_charm("kid")
	await _snap("3-부적창-모두열림", 0.8)
	# 판 안 연출
	for pair in [["tissue", "4-휴지한칸"], ["signal", "5-쾌변신호"], ["bidet", "6-비데물줄기"], ["freshener", "7-방향제보호막"], ["plunger", "8-뚫어뻥"]]:
		Charms.equip("kid", pair[0])
		change_scene_to_file("res://scenes/survivor/survivor.tscn")
		await create_timer(0.6).timeout
		var sv = current_scene
		sv.skip_intro()
		var r = sv.rules
		r.facing = Vector2.RIGHT
		for i in 14:
			var a := TAU * i / 14.0
			r.spawn_enemy("warrior", r.hero + Vector2(cos(a), sin(a)) * (150.0 + 60.0 * (i % 3)))
		await create_timer(0.4).timeout
		match pair[0]:
			"tissue":
				r.hp = 0.5
				r.invuln = 0.0
				r.spawn_enemy("warrior", r.hero)
				await _snap("4a-휴지-직전", 0.0)
				await create_timer(0.25).timeout
				await _snap(pair[1], 0.0)
				await _snap("4b-휴지-뒤", 0.4)
			"signal":
				r.time = r.storm_time() - 0.05
				await _snap(pair[1], 0.25)
				await _snap("5b-쾌변-후광유지", 1.2)
			"bidet":
				r._charm_t = 99.0
				await _snap("6a-비데-물줄기", 0.12)
				await _snap(pair[1], 0.12)
				await _snap("6c-비데-뒤", 0.6)
			"freshener":
				await _snap(pair[1], 0.6)
			"plunger":
				await _snap(pair[1], 0.3)
	DirAccess.remove_absolute(Save.path)
	quit(0)
