extends SceneTree
## 무대 전용 옷(2026-12-13 수집)을 입은 모습 캡처. 영웅 셋 x 첫째/둘째 벌.
## xvfb-run godot --path . --resolution 720x1280 -s tests/theme_outfit_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://theme_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://theme_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for h in Rules.HEROES:
		Save.set_value("hero_" + String(h), true, "survivor")
	for id in Rules.EQUIP:
		Save.set_value("eq_own_" + String(id), true, "survivor")
	for pass_i in 2:
		for h in ["kid", "ddonggun", "prince", "icy"]:
			for sl in Rules.EQUIP_SLOTS:
				var mine: Array = []
				for eid in Rules.EQUIP:
					if Rules.is_theme_outfit(String(eid)) and Rules.EQUIP[eid].slot == sl and Rules.EQUIP[eid].hero == String(h):
						mine.append(String(eid))
				Save.set_equipped(sl, mine[pass_i], String(h))
			Save.set_survivor_hero(h)
			change_scene_to_file("res://scenes/survivor/wardrobe.tscn")
			await _frames(30)
			await _save("무대옷-%s-%d" % [h, pass_i + 1])
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
