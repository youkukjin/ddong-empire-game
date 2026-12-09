extends SceneTree
## 갑옷이 몸과 겹치지 않는지 찍어 보는 도우미예요.
## xvfb-run godot --path . --resolution 720x1280 -s tests/armor_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const HM := preload("res://scenes/survivor/hero_models.gd")

var out := "user://armor_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://armor_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	for id in Rules.EQUIP:
		Save.set_value("eq_own_" + String(id), true, "survivor")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.75, 0.88, 1.0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 25.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.5, 7.0), Vector3(0, 1.0, 0), Vector3.UP)
	for h in Rules.HEROES:
		for v in ["a", "b"]:
			for sl in Rules.EQUIP_SLOTS:
				Save.set_equipped(sl, "", String(h))
			var eid := "armor_%s_%s" % [h, v]
			if not Rules.EQUIP.has(eid):
				continue
			Save.set_equipped("armor", eid, String(h))
			var hero := HM.make_dressed(String(h))
			root.add_child(hero)
			await _frames(6)
			await _save("%s-%s-front" % [h, v])
			hero.rotation.y = 1.2
			await _frames(3)
			await _save("%s-%s-side" % [h, v])
			hero.queue_free()
			await _frames(3)
	quit()


func _frames(n: int) -> void:
	for i in maxi(n, 1):
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)
