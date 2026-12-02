extends SceneTree
## 똥건 3D 시안 캡처 도우미 (창 모드)
## xvfb-run godot --path . -s tests/ddonggun_shots.gd -- <저장할 폴더>
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
var out := "user://ddonggun_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()

func _main() -> void:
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
	cam.position = Vector3(0, 8.0, 10.5)
	cam.look_at(Vector3(0, 0.3, -0.5))
	var ids := ["kid", "runny", "gassy", "icy", "rock", "prince", "ddonggun"]
	var names := ["쪼꼬미", "쌩쌩이", "뿌웅이", "꽁꽁이", "우직돌", "금똥왕", "똥건"]
	for i in ids.size():
		var h: Node3D = HeroModels.make(ids[i])
		var col := i % 4 if i < 4 else i - 4
		var rowz := -3.5 if i < 4 else 2.5
		var xo := -3.3 + col * 2.2 if i < 4 else -2.2 + col * 2.2
		h.position = Vector3(xo, 0, rowz)
		h.scale = Vector3.ONE * 0.9
		var lb := Label3D.new()
		lb.text = names[i]
		lb.font_size = 72
		lb.pixel_size = 0.006
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.position = Vector3(xo, -0.35, rowz + 0.8)
		r3.add_child(lb)
		r3.add_child(h)
		var g = HeroModels.gag_of(h)
		if g:
			g.set_process(false)
	for i in 4:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("ddonggun-compare.png"))
	for n in r3.get_children():
		if n is Node3D and n.position.x > -1 and n.position.x < 1:
			pass
	cam.position = Vector3(0, 2.0, 4.8)
	cam.look_at(Vector3(0, 1.3, 0))
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("ddonggun-close.png"))
	quit(0)
