extends SceneTree
## 똥 옷장 화면을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/wardrobe_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")

var out := "user://wardrobe_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://wardrobe_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 1234, "survivor")
	for h in Rules.HEROES:
		Save.set_value("hero_" + String(h), true, "survivor")
	# 몇 개는 산 것·끼운 것으로
	for id in Rules.EQUIP:
		Save.set_value("eq_own_" + String(id), true, "survivor")
		Save.set_value("eq_lv_" + String(id), 2, "survivor")
	# 따로 여는 옷장 화면 (메뉴의 똥 옷장)
	# 칸마다 옷이 3벌씩: 첫 벌(A)과 둘째 벌(B)을 각각 입은 모습
	for pass_i in 3:
		for h in Rules.HEROES:
			for sl in Rules.EQUIP_SLOTS:
				var mine: Array = []
				for eid in Rules.EQUIP:
					if Rules.EQUIP[eid].slot == sl and Rules.EQUIP[eid].hero == String(h):
						mine.append(String(eid))
				if mine.size() > pass_i:
					Save.set_equipped(sl, mine[pass_i], String(h))
			Save.set_survivor_hero(h)
			change_scene_to_file("res://scenes/survivor/wardrobe.tscn")
			await _frames(30)
			await _save("옷장-%s-%s" % [h, "ABC"[pass_i]])
	# 캐릭터 고르기 창 위에 띄운 옷장
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await _frames(30)
	await _save("캐릭터고르기")
	current_scene._open_wardrobe("kid")
	await _frames(30)
	await _save("캐릭터창-옷장-kid")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)
