extends SceneTree
## 대기 몸짓 중에도 옷이 몸을 따라다니는지 찍어 보는 도우미예요.
## xvfb-run godot --path . --resolution 720x1280 -s tests/idle_gear_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const HM := preload("res://scenes/survivor/hero_models.gd")

var out := "user://idle_gear_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://idle_gear_save.cfg"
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
	cam.look_at_from_position(Vector3(0, 1.9, 8.0), Vector3(0, 1.2, 0), Vector3.UP)
	for h in Rules.HEROES:
		for sl in Rules.EQUIP_SLOTS:
			for eid in Rules.EQUIP:
				if Rules.EQUIP[eid].slot == sl and Rules.EQUIP[eid].hero == String(h):
					Save.set_equipped(sl, String(eid), String(h))
					break
		var hero := HM.make_dressed(String(h))
		root.add_child(hero)
		await _frames(5)
		var gag = HM.gag_of(hero)
		gag._start("idle", gag.IDLE_LEN.get(String(h), 2.0))
		for step in 4:
			await _frames(int(60.0 * gag._act_len * 0.2))
			await _save("%s-%d" % [h, step])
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
