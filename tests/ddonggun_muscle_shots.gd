extends SceneTree
## 똥건 '쓰는 근육이 커진다!' 단계별 모습 (2026-12-29). 부위 4 x 단계 0~3 + 섞인 모습·옷·각성
## xvfb-run godot --path . --resolution 1440x1500 -s tests/ddonggun_muscle_shots.gd -- <저장할 폴더>
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const I18n := preload("res://scripts/i18n.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const Skins := preload("res://scripts/skins.gd")
var out := "user://ddonggun_muscle"
var r3: Node3D
var cam: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()


func _main() -> void:
	I18n._lang = "ko"
	I18n._apply_locale()
	r3 = Node3D.new()
	root.add_child(r3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.93, 0.88, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	env.environment.ambient_light_energy = 0.55
	r3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	r3.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	r3.add_child(cam)
	var names := {"arm": "팔", "leg": "다리", "belly": "배", "head": "머리"}
	var list: Array = []
	for p in ["arm", "leg", "belly", "head"]:
		for lv in 4:
			list.append({"t": "%s %d단계" % [names[p], lv] if lv > 0 else "처음", "m": {p: lv}})
	await _sheet("1-parts", list, 4)
	var outfit := {"equip": ["hat_barbell", "glove_ddonggun_b", "shoe_weight", "armor_ddonggun_b", "acc_belt"], "cape": 1}
	var outfit2 := {"equip": ["hat_headband", "glove_h_ddonggun", "shoe_gym", "armor_ddonggun_a", "acc_shaker"], "armor": 3}
	var all3 := {"arm": 3, "leg": 3, "belly": 3, "head": 3}
	await _sheet("2-mix", [
		{"t": "팔3 다리2", "m": {"arm": 3, "leg": 2}}, {"t": "배2 머리2", "m": {"belly": 2, "head": 2}}, {"t": "골고루 1", "m": {"arm": 1, "leg": 1, "belly": 1, "head": 1}}, {"t": "모두 3", "m": all3},
		{"t": "옷 처음", "m": {}, "g": outfit}, {"t": "옷+골고루 1", "m": {"arm": 1, "leg": 1, "belly": 1, "head": 1}, "g": outfit}, {"t": "옷+모두 3", "m": all3, "g": outfit}, {"t": "옷2+팔3 다리3", "m": {"arm": 3, "leg": 3}, "g": outfit2},
		{"t": "각성 처음", "m": {}, "god": true}, {"t": "각성+모두 3", "m": all3, "god": true}, {"t": "걷기+다리3", "m": {"leg": 3, "arm": 1}, "walk": true, "g": outfit2}, {"t": "팔굽혀+모두 3", "m": all3, "act": "pushup"},
		{"t": "스킨 처음", "m": {}, "skin": "ribbon"}, {"t": "스킨+머리3", "m": {"head": 3}, "skin": "halo"}, {"t": "스킨+모두 3", "m": all3, "skin": "wings"}, {"t": "박치기+머리3", "m": {"head": 3}, "act": "headbutt"}], 4)
	quit(0)


func _sheet(n: String, list: Array, cols: int) -> void:
	var rows := ceili(float(list.size()) / cols)
	var made: Array = []
	for i in list.size():
		var d: Dictionary = list[i]
		var h: Node3D = HeroModels.make("ddonggun")
		if d.has("skin"):
			h.skin_color = Color(0.45, 0.65, 0.95)
			h.skin_deco = d.skin
		var g = HeroModels.gag_of(h)
		g.set_process(false)
		h.position = Vector3((i % cols) * 4.0, -(i / cols) * 5.3, 0)
		h.rotation.y = 0.3
		r3.add_child(h)
		h.set_muscle(d.m, true)
		HeroModels.apply_gear(h, d.get("g", {}))
		h.god = d.get("god", false)
		if d.get("walk", false):
			h.walk = 1.0
		if d.has("act"):
			h.set_act(d.act, 0.5)
			h.rotation.x = 1.25 if d.act == "pushup" else 0.8
		var lb := Label3D.new()
		lb.text = d.t
		lb.font_size = 64
		lb.pixel_size = 0.0055
		lb.modulate = Color(0.35, 0.2, 0.1)
		lb.outline_modulate = Color.WHITE
		lb.no_depth_test = true
		lb.position = h.position + Vector3(0, -0.45, 1.5)
		r3.add_child(lb)
		made.append(h)
		made.append(lb)
	cam.size = rows * 5.3
	cam.position = Vector3((cols - 1) * 2.0, -(rows - 1) * 2.65 + 1.7 + 3.0, 20)
	cam.look_at(Vector3((cols - 1) * 2.0, -(rows - 1) * 2.65 + 1.7, 0))
	await create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)
	for m in made:
		m.queue_free()
	await process_frame
