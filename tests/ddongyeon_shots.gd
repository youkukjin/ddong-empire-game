extends SceneTree
## 똥연(외계 똥) 캡처 도우미 (창 모드)
## xvfb-run godot --path . --resolution 720x1280 -s tests/ddongyeon_shots.gd -- <저장 폴더> <models|icons|skills|game|idle>
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const Icon3D := preload("res://scenes/survivor/icon3d.gd")
const Save := preload("res://scripts/save_data.gd")
const SKILLS := ["saber", "ufo", "satellite", "stardust", "psychic", "gravity"]
var out := "user://ddongyeon_shots"
var mode := "models"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	if a.size() > 1:
		mode = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()

func _main() -> void:
	match mode:
		"models":
			await _models()
		"icons":
			await _icons()
		"skills":
			await _skills()
		"game":
			await _game()
		"idle":
			await _idle()
	quit(0)

func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)

func _stage3d(bg: Color) -> Array:
	var r3 := Node3D.new()
	root.add_child(r3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = bg
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	env.environment.ambient_light_energy = 0.6
	r3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	r3.add_child(sun)
	var cam := Camera3D.new()
	r3.add_child(cam)
	return [r3, cam]

func _models() -> void:
	var st := _stage3d(Color(0.25, 0.16, 0.45))
	var r3: Node3D = st[0]
	var cam: Camera3D = st[1]
	var ids := ["prince", "ddonggun", "ddongyeon"]
	var names := ["금똥왕", "똥건", "똥연"]
	for i in ids.size():
		var h: Node3D = HeroModels.make(ids[i])
		h.position = Vector3(-2.6 + i * 2.6, 0, 0)
		var lb := Label3D.new()
		lb.text = names[i]
		lb.font_size = 72
		lb.pixel_size = 0.006
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.position = Vector3(h.position.x, -0.4, 0.8)
		r3.add_child(lb)
		r3.add_child(h)
		var g = HeroModels.gag_of(h)
		if g:
			g.set_process(false)
	cam.position = Vector3(0, 3.4, 9.5)
	cam.look_at(Vector3(0, 1.2, 0))
	for i in 5:
		await process_frame
	await create_timer(0.4).timeout
	await _save("compare")
	for n in r3.get_children():
		if n is Node3D and not (n is Label3D) and not (n is DirectionalLight3D) and n.position.x < 1.0:
			n.visible = false
	cam.position = Vector3(2.6, 2.2, 4.8)
	cam.look_at(Vector3(2.6, 1.2, 0))
	await create_timer(0.3).timeout
	await _save("close")
	cam.position = Vector3(2.6, 2.4, -4.4)
	cam.look_at(Vector3(2.6, 1.2, 0))
	await create_timer(0.3).timeout
	await _save("back")

func _icons() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.96, 0.9, 0.78)
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	for i in SKILLS.size():
		var v = Icon3D.make_view(SKILLS[i], Vector2(300, 300), 0.0)
		v.position = Vector2(30 + (i % 2) * 340, 30 + (i / 2) * 330)
		bg.add_child(v)
	var tv = Icon3D.make_view("trait_ddongyeon", Vector2(300, 300), 0.0)
	tv.position = Vector2(30, 1020)
	bg.add_child(tv)
	for i in 8:
		await process_frame
	await create_timer(0.6).timeout
	await _save("icons")

func _skills() -> void:
	Save.path = "user://ddongyeon_skill_save.cfg"
	DirAccess.remove_absolute(Save.path)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("ddongyeon")
	sv.rules.level = 90
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	for skill in (OS.get_cmdline_user_args()[2].split(",") if OS.get_cmdline_user_args().size() > 2 else SKILLS):
		sv.rules.weapons = {skill: 4}
		sv.rules.evolved = {}
		for e in sv.rules.enemies.duplicate():
			sv.rules.enemies.erase(e)
		for i in 14:
			sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(i * 0.45) * (110.0 + (i % 4) * 50.0))
		for e in sv.rules.enemies:
			e.hp = 99999.0
			e.max_hp = 99999.0
		sv.rules._cd = {}
		for t in [0.15, 0.2, 0.25, 0.3]:
			await _wait(sv, t, skill)
			await _save("%s-%d" % [skill, Time.get_ticks_msec() % 100000])
		for i in 6:
			await _wait(sv, 0.12, skill)
	DirAccess.remove_absolute(Save.path)

func _wait(sv, sec: float, skill: String) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		sv.rules.xp = 0
		sv.rules.choices = []
		sv.rules.weapons = {skill: 4}
		await process_frame

func _game() -> void:
	Save.path = "user://ddongyeon_save.cfg"
	DirAccess.remove_absolute(Save.path)
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	for i in 10:
		await process_frame
	await create_timer(0.8).timeout
	await _save("hero-select")
	for sc in current_scene.find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = 99999
	await create_timer(0.5).timeout
	await _save("hero-select-bottom")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("ddongyeon")
	sv.rules.weapons = {"saber": 3, "ufo": 3, "satellite": 3, "stardust": 3, "psychic": 2, "gravity": 2}
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	for i in 30:
		sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(i * 0.6) * (180.0 + (i % 4) * 40.0))
	for k in 20:
		sv.rules.choices = []
		sv.rules.xp = 0
		await create_timer(0.1).timeout
	await _save("in-game")
	sv.rules.god_left = 30.0
	for k in 14:
		sv.rules.choices = []
		sv.rules.xp = 0
		await create_timer(0.1).timeout
	await _save("in-game-awaken")
	DirAccess.remove_absolute(Save.path)

func _idle() -> void:
	var st := _stage3d(Color(0.25, 0.16, 0.45))
	var r3: Node3D = st[0]
	var cam: Camera3D = st[1]
	var h: Node3D = HeroModels.make("ddongyeon")
	r3.add_child(h)
	var g = HeroModels.gag_of(h)
	cam.position = Vector3(0, 2.2, 5.0)
	cam.look_at(Vector3(0, 1.1, 0))
	for i in 4:
		await process_frame
	g._start("idle", 2.6)
	for k in 6:
		await create_timer(0.4).timeout
		await _save("idle-%d" % k)
