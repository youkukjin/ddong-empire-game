extends SceneTree
## 각성한 꼬마똥(왕똥)과 똥 왕자를 나란히 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . -s tests/kid_awaken_shots.gd -- <저장할 폴더>
## 서바이버처럼 각성한 꼬마똥은 2배, 왕자는 1배 크기로 세워요.

const Save := preload("res://scripts/save_data.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")

var out := "user://kid_awaken_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()


func _main() -> void:
	var root3d := Node3D.new()
	root.add_child(root3d)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.93, 0.88, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	env.environment.ambient_light_energy = 0.6
	root3d.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root3d.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.72, 0.4)
	ground.material_override = gm
	root3d.add_child(ground)
	var cam := Camera3D.new()
	root3d.add_child(cam)
	# 서바이버처럼 위에서 비스듬히
	cam.position = Vector3(0, 4.2, 7.5)
	cam.look_at(Vector3(0, 1.0, 0))

	# 왼쪽부터: 꼬마똥 / 각성 꼬마똥(2배) / 각성 왕자 / 왕자
	var specs := [["kid", false, 1.0, -3.4], ["kid", true, 2.0, -1.1], ["prince", true, 1.0, 1.5], ["prince", false, 1.0, 3.3]]
	for sp in specs:
		var h: Node3D = HeroModels.make(sp[0])
		h.position = Vector3(sp[3], 0, 0)
		h.scale = Vector3.ONE * 0.62 * float(sp[2])
		root3d.add_child(h)
		var g = HeroModels.gag_of(h)
		if g:
			g.set_process(false)
		if sp[1]:
			h.set("god", true)
	await process_frame
	await process_frame
	await create_timer(0.6).timeout
	await _save("side-by-side")
	# 서바이버 크기 그대로, 각성 꼬마 가까이
	cam.position = Vector3(-1.1, 2.6, 4.6)
	cam.look_at(Vector3(-1.1, 1.3, 0))
	await create_timer(0.3).timeout
	await _save("kid-awaken-close")
	root3d.queue_free()
	# 진짜 서바이버 화면에서 각성한 꼬마똥
	DirAccess.remove_absolute("user://kid_awaken_save.cfg")
	Save.path = "user://kid_awaken_save.cfg"
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("kid")
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	sv.rules.god_left = 30.0
	sv.rules.facing = Vector2(0, 1)
	await create_timer(1.5).timeout
	await _save("in-game-kid-awaken")
	DirAccess.remove_absolute(Save.path)
	quit(0)


func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(n + ".png"))
	print("saved ", n)
