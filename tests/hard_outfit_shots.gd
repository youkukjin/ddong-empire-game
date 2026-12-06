extends SceneTree
## 어려움 전용 옷·룬 화면을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/hard_outfit_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const RuneUI := preload("res://scenes/survivor/rune_ui.gd")

var out := "user://hard_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://hard_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for h in Rules.HEROES:
		Save.set_value("hero_" + String(h), true, "survivor")
	# 어려움 옷은 영웅마다 5벌 전부 입은 모습 (못 가진 옷은 "어려움에서"로 보이게 첫 영웅은 일부만)
	for id in Rules.EQUIP:
		if Rules.is_hard_outfit(String(id)) and not (Rules.EQUIP[id].hero == "kid" and Rules.EQUIP[id].slot in ["glove", "acc"]):
			Save.set_value("eq_own_" + String(id), true, "survivor")
	for h in Rules.HEROES:
		for sl in Rules.EQUIP_SLOTS:
			for eid in Rules.EQUIP:
				if Rules.is_hard_outfit(String(eid)) and Rules.EQUIP[eid].slot == sl and Rules.EQUIP[eid].hero == String(h) and Save.equip_owned(String(eid)):
					Save.set_equipped(sl, String(eid), String(h))
		Save.set_survivor_hero(h)
		change_scene_to_file("res://scenes/survivor/wardrobe.tscn")
		await _frames(30)
		await _save("옷장-%s-위" % h)
		if h == "kid" or h == "prince":
			var sc: ScrollContainer = current_scene.find_child("RowScroll", true, false)
			sc.scroll_vertical = 100000
			await _frames(6)
			await _save("옷장-%s-아래" % h)
	Save.set_survivor_hero("kid")
	change_scene_to_file("res://scenes/survivor/wardrobe.tscn")
	await _frames(20)
	current_scene._show_odds()
	await _frames(10)
	await _save("옷확률창")
	# 룬
	Save.set_value("rune_split_3h", 1, "survivor")
	Save.set_value("rune_chain_2h", 2, "survivor")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await _frames(30)
	RuneUI.open(current_scene, "bag")
	await _frames(10)
	await _save("룬주머니")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)
