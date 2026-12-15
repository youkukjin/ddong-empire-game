extends SceneTree
## 별(같은 옷·전설 룬을 또 얻은 별) 화면을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/outfit_star_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")

var out := "user://star_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://star_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 5000, "survivor")
	for h in Rules.HEROES:
		Save.set_value("hero_" + String(h), true, "survivor")
	var n := 0
	for id in Rules.EQUIP:
		if Rules.EQUIP[id].hero == "kid" and not bool(Rules.EQUIP[id].get("retired", false)):
			Save.set_value("eq_own_" + String(id), true, "survivor")
			Save.set_value("eq_dup_" + String(id), [0, 3, 5, 7, 12, 15][n % 6], "survivor")    # 별 없음·노랑·노랑 5·보라·무지개
			n += 1
	Save.set_survivor_hero("kid")
	change_scene_to_file("res://scenes/survivor/wardrobe.tscn")
	await create_timer(1.0).timeout
	await _save("옷장-별")
	Runes.add("L:plane:0", 3)
	Runes.add("L:marbles:1", 7)
	Runes.add("L:slingshot:2", 13)
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(1.0).timeout
	var bag = load("res://scenes/survivor/rune_ui.gd").open(current_scene, "bag")
	await create_timer(0.5).timeout
	for c in bag.find_children("*", "ScrollContainer", true, false):
		c.scroll_vertical = 2740
	await create_timer(0.3).timeout
	await _save("룬가방-별")
	quit()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)
