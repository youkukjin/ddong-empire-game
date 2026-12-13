extends SceneTree
## 결과창 옷 3D 그림 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/outfit_chip_shots.gd -- <폴더>
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const RI := preload("res://scenes/survivor/result_items.gd")


func _initialize() -> void:
	root.size = Vector2i(720, 1280)
	_main.call_deferred()


func _main() -> void:
	var out := "user://oc"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var ids: Array = []
	for sl in ["hat", "glove", "shoe", "armor", "acc"]:
		for id in Rules.EQUIP:
			if Rules.EQUIP[id].slot == sl and Rules.EQUIP[id].hero == "prince" and not ids.has(id):
				ids.append(String(id))
				break
	var bg := ColorRect.new()
	bg.color = Color(0.95, 0.9, 0.85)
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	var node := RI.make(RI.entries([], ids, {}, {}, {}), 600.0, 700.0)
	node.position = Vector2(10, 100)
	root.add_child(node)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("outfit-chips.png"))
	quit()
