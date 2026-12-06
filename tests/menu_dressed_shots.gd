extends SceneTree
## 메뉴(처음 화면·캐릭터 고르기)의 영웅이 옷을 입었는지 찍어 봐요.
## xvfb-run godot --path . --resolution 720x1280 -s tests/menu_dressed_shots.gd -- <폴더>

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://menu_dressed"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://menu_dressed_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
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
	Save.set_survivor_hero("kid")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/hero_select.png")
	change_scene_to_file("res://scenes/title/chapter_select.tscn")
	for i in 60:
		await process_frame
	for k in 4:
		for i in 17:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "/title%d.png" % k)
	quit()
