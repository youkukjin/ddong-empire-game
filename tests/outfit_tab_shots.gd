extends SceneTree
## 수집 '옷' 탭 영웅 미리보기에서 옷이 몸에 붙는지 확인 캡처.
## xvfb-run godot --path . --resolution 720x1560 -s tests/outfit_tab_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://outfit_tab"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://outfit_tab_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for id in Rules.EQUIP:
		Save.set_value("eq_own_" + String(id), true, "survivor")
	for h in Rules.HEROES:
		for sl in Rules.EQUIP_SLOTS:
			for eid in Rules.EQUIP:
				if Rules.EQUIP[eid].slot == sl and Rules.EQUIP[eid].hero == String(h):
					Save.set_equipped(sl, String(eid), String(h))
					break
	change_scene_to_file("res://scenes/title/collection_ui.tscn")
	await _frames(30)
	current_scene._open("outfit")
	await _frames(40)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/outfit.png" % out)
	var sc = null
	if sc:
		sc.scroll_vertical = 600
		await _frames(30)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/outfit2.png" % out)
	quit()


func _find(n: Node, nm: String) -> Node:
	if n.name == nm:
		return n
	for c in n.get_children():
		var r := _find(c, nm)
		if r:
			return r
	return null


func _frames(n: int) -> void:
	for i in n:
		await process_frame
