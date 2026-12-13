extends SceneTree
## 보스 옷 드랍 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/outfit_drop_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://odrop"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://odrop_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("stages_open", 10, "survivor")
	root.size = Vector2i(720, 1280)
	_main.call_deferred()


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))


func _main() -> void:
	Save.set_survivor_hero("prince")
	Save.set_survivor_stage(0)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 6:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 99999.0
	sv.rules.max_hp = 99999.0
	var r = sv.rules
	var ids: Array = []
	for g in [0, 2, 4]:
		for id in r.outfit_pool:
			if r.outfit_grade(String(id)) == g and not ids.has(id):
				ids.append(id)
				break
	var k := 0
	for id in ids:
		var p: Vector2 = r.hero + Vector2(-330 + k * 330, -420)
		r.outfit_drop_fx.append({"pos": p, "grade": r.outfit_grade(String(id))})
		r.items.append({"kind": "outfit", "oid": String(id), "pos": p, "age": 0.0})
		k += 1
	await create_timer(0.15).timeout
	await _shot("1-떨어지는순간")
	await create_timer(1.2).timeout
	await _shot("2-땅에-놓임")
	r.hero = r.items[ids.size() - 1].pos
	await create_timer(0.4).timeout
	await _shot("3-줍는순간")
	quit()
