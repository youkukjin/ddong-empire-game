extends SceneTree
## 옷 세트 화면 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/set_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://set_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://set_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for h in Rules.HEROES:
		Save.set_value("hero_" + String(h), true, "survivor")
	for id in Rules.EQUIP:
		Save.set_value("eq_own_" + String(id), true, "survivor")
	for h in ["runny", "prince"]:
		var pcs: Array = Rules.OUTFIT_SETS[Rules.set_of_hero(h)].pieces
		for n in [3, 5]:
			for i in pcs.size():
				Save.set_equipped(String(Rules.EQUIP[pcs[i]].slot), pcs[i] if i < n else "", h)
			Save.set_survivor_hero(h)
			change_scene_to_file("res://scenes/survivor/wardrobe.tscn")
			for i in 30:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("세트-%s-%d벌.png" % [h, n]))
	quit()
