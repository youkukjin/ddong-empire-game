extends SceneTree
## 똥건 팔 움직임 캡처 도우미: xvfb-run godot --path . -s tests/ddonggun_arm_shots.gd -- <저장할 폴더>
const HeroModels := preload("res://scenes/survivor/hero_models.gd")

func _initialize() -> void:
	var out := "user://ddonggun_arm"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred(out)

func _main(out: String) -> void:
	var r3 := Node3D.new()
	root.add_child(r3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.93, 0.88, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	env.environment.ambient_light_energy = 0.6
	r3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	r3.add_child(sun)
	var cam := Camera3D.new()
	r3.add_child(cam)
	cam.position = Vector3(0, 2.2, 6.0)
	cam.look_at(Vector3(0, 1.3, 0))
	var h: Node3D = HeroModels.make("ddonggun")
	r3.add_child(h)
	var g = HeroModels.gag_of(h)
	if g:
		g.set_process(false)
	for i in 6:
		await create_timer(0.55).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("arm-%d.png" % i))
	quit(0)
