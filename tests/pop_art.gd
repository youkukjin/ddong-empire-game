extends SceneTree
## [제안 그림] 똥건 "단추 펑!" 네 장면. xvfb-run godot --path . --fixed-fps 60 --resolution 1000x1000 -s tests/pop_art.gd -- <폴더> <장면 0~3> <close|game>
const Save := preload("res://scripts/save_data.gd")
const S := preload("res://tests/pop_shirt.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
var sv
var v
var hero: Node3D
var hits := []

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	seed(7)
	RenderingServer.render_loop_enabled = false    # 찍을 때만 그려요 (--fixed-fps 60 이 꼭 필요해요)
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var part := int(a[1])
	var game: bool = a[2] == "game"
	Save.path = "user://pop_art.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("hero_ddonggun", true, "survivor")
	Save.set_survivor_hero("ddonggun")
	load("res://scripts/i18n.gd").set_lang("ko")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("ddonggun")
	sv.rules.weapons = {}
	v = sv.view3d
	for i in 150:
		sv.rules.enemies.clear()
		sv.rules.hp = sv.rules.max_hp
		await process_frame
	hero = v.prince3d
	v._gag._next = 999.0
	sv.rules.muscle = [0.17, 0.27, 0.3, 0.0][part]
	# 졸개: 진짜 게임 졸개. 넘어지는 몸짓도 게임 것
	var mobs := [[-150, 60], [165, 40], [-120, -95], [130, -110], [-215, -25], [215, -45], [15, -170], [-60, -190], [110, 150], [-95, 165]] if part == 2 else [[-300, -190], [290, -230], [-330, 160], [320, 120], [60, -330]]
	if not game and part != 2:
		mobs = []
	for m in mobs:
		var e: Dictionary = sv.rules.spawn_enemy("warrior" if (int(m[0]) % 2 == 0) else "runner", sv.rules.hero + Vector2(m[0], m[1]))
		if not sv.rules.enemies.has(e):
			sv.rules.enemies.append(e)
		e.speed = 0.0
		if part == 2:
			e.hp = 9999.0
	await process_frame
	await process_frame
	if part == 2:
		# 맞은 졸개 여덟: 게임 졸개와 같은 모양·색·크기로 만들어 몸 전체를 뒤로 젖혀요
		for i in 8:
			var e: Dictionary = sv.rules.enemies.pop_front()
			hits.append(e.pos)
			knocked(e)
	v._sync_enemies(sv.rules)
	for c in v.fx_layer.get_children():
		c.queue_free()
	await process_frame
	sv.process_mode = Node.PROCESS_MODE_DISABLED
	v.process_mode = Node.PROCESS_MODE_DISABLED
	hero._body.transform = Transform3D.IDENTITY
	hero.rotation = Vector3.ZERO
	dress(part)
	for c in hero._flies.find_children("*", "MeshInstance3D", true, false):
		c.cast_shadow = 0
	if not game:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = Vector2i(1500 if part == 2 else 900, 1100)
		for c in sv.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		for c in sv.find_children("*", "Control", true, false):
			c.visible = false
		v._hero_mark.visible = false
		var cam: Camera3D = v.camera
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = 26.0
		var p := deg_to_rad(9.0 if part != 2 else 27.0)
		var at: Vector3 = v.hero3 + Vector3(0, 0.72, 0)
		var dist := 7.0 if part != 2 else 8.4
		cam.position = at + Vector3(0, sin(p), cos(p)) * dist
		cam.look_at(at)
	extras(part, v.camera.global_basis, game)
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s-%d.png" % [a[2], part]))
	quit()

func dress(part: int) -> void:
	var b: Node3D = hero._body
	hero._arm_r.rotation = Vector3(0, 0, [-0.35, -0.1, -0.55, 0.0][part])
	hero._arm_l.rotation = Vector3(0, 0, [0.1, 0.25, -2.2, 0.0][part])
	match part:
		0:
			S.shell(b, {"kind": 0, "strain": 0.55, "gap": 0.11})
			S.sleeves(hero, 0)
			S.buttons(b)
		1:
			S.shell(b, {"kind": 0, "strain": 1.0, "gap": 0.25})
			S.sleeves(hero, 0)
			S.buttons(b, S.GOLD, 0.45)
			S.face(hero, "tense")
		2:
			S.shell(b, {"kind": 0, "strain": 0.0, "torn": true})
			S.sleeves(hero, 0)
			S.face(hero, "shout")
		3:
			S.shell(b, {"kind": 1, "strain": 0.0, "gap": 0.0})
			S.sleeves(hero, 1)
			S.buttons(b, Color(1, 1, 1))

func extras(part: int, cb: Basis, game: bool) -> void:
	var b: Node3D = hero._body
	if part == 1:
		# 덜덜 떨림 표시: 단추 양옆 물결 줄, 이마 땀방울
		for sx in [-1.0, 1.0]:
			for k in 2:
				var line := PackedVector3Array()
				for i in 13:
					var t := i / 12.0
					line.append(Vector3(sx * (0.3 + k * 0.1 + sin(t * TAU * 1.5) * 0.025), 0.17 + t * (0.36 - k * 0.08) + k * 0.04, 0.86 - k * 0.05))
				S.tube(b, line, 0.02, Color(1, 0.95, 0.35), true).cast_shadow = 0
		for d in [Vector3(-0.72, 1.75, 0.3), Vector3(0.62, 1.95, 0.3), Vector3(-0.55, 2.1, 0.2)]:
			var dr := Kit.sphere(b, 0.085, Color(0.45, 0.82, 1.0), d, Vector3(0.8, 1.35, 0.8), 0.25)
			dr.rotation.z = signf(d.x) * -0.5
	elif part == 2:
		var o: Vector3 = v.hero3 + Vector3(0, 0.3, 0)
		var back := -cb.z * 1.2
		S.star(v, o + Vector3(0, 0.35, 0) + back * 1.0, cb, 1.75, 1.05, 15, Color(1, 0.35, 0.08), 3)
		S.star(v, o + Vector3(0, 0.35, 0) + back * 0.95, cb, 1.45, 0.9, 15, Color(1, 0.85, 0.15), 4)
		S.star(v, o + Vector3(0, 0.35, 0) + back * 0.9, cb, 1.12, 0.72, 15, Color(1, 1, 0.85), 5)
		# 단추: 졸개마다 하나씩 딱! 맞는 순간. 노란 꼬리는 똥건 쪽에서 이어져요
		var i := 0
		for ep in hits:
			var mp: Vector3 = v.to3(ep) + Vector3(0, 0.45, 0)
			var dir := (mp - o)
			dir = dir.normalized()
			var hit := mp - dir * 0.3 + cb.z * 0.25
			trail(o + dir * 0.75, hit, 0.07)
			S.star(v, hit - cb.z * 0.02, cb, 0.34, 0.17, 8, Color(1, 1, 1), 10 + i)
			S.star(v, hit - cb.z * 0.04, cb, 0.42, 0.24, 8, Color(1, 0.4, 0.1), 10 + i)
			S.button(v, hit + cb.z * 0.05, cb.z + dir * 0.5, 0.115)
			i += 1
		# 앞으로 날아오는 단추
		for q in [Vector3(-0.38, 0.0, 1.5), Vector3(0.42, 0.12, 1.4)]:
			trail(o + q.normalized() * 0.55, o + q, 0.08)
			S.button(v, o + q, cb.z + Vector3(q.x, 0.2, 0), 0.15)
		# 찢어진 천 조각
		var k := 0
		for q in [Vector3(-0.95, 0.75, 0.3), Vector3(1.0, 1.0, 0.1), Vector3(-0.6, 1.45, -0.2), Vector3(0.55, 1.6, -0.1), Vector3(1.0, 0.05, 1.2), Vector3(-1.05, 0.0, 1.25)]:
			S.scrap(v, o + q, cb.get_euler() + Vector3(0.3 * sin(k * 2.0), 0.7 * cos(k * 1.7), k * 1.1), 0.17, 0, k + 1)
			k += 1
	elif part == 3:
		var kk := 0
		for d in [Vector3(-1.15, 1.35, 0.3), Vector3(1.25, 0.35, 0.5), Vector3(-1.25, 0.2, 0.6), Vector3(0.85, 2.2, 0.1), Vector3(-0.8, 2.05, 0.1)]:
			var hb := hero.global_basis.orthonormalized().inverse() * cb
			S.star(b, d, hb, 0.2, 0.06, 4, Color(1, 0.95, 0.4), 30 + kk)
			S.star(b, d + hb.z * 0.03, hb, 0.1, 0.035, 4, Color.WHITE, 30 + kk)
			kk += 1

func trail(a: Vector3, c: Vector3, r: float) -> void:
	for t in [[r, Color(1, 0.75, 0.1)], [r * 0.5, Color(1, 1, 0.8)]]:
		var n := Kit.cylinder(v, t[0], 0.0, 1.0, t[1], Vector3.ZERO, 0.0, false)
		n.material_override = Kit.mat(t[1], 0.0, 0.5, true, false)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Kit.stretch_between(n, a, c)

func knocked(e: Dictionary) -> void:
	var look: Dictionary = v.ENEMY_LOOKS.yard
	var ki := 1 if e.kind == "runner" else 0
	var p: Vector3 = v.to3(e.pos)
	var to: Vector3 = (v.hero3 - p).normalized()
	var n := Node3D.new()
	v.add_child(n)
	n.scale = Vector3.ONE * (e.radius * 3.2 * v.K / 1.4)
	n.position = p + Vector3(0, 0.16, 0)
	n.basis = (Basis(to.cross(Vector3.UP).normalized(), 0.42) * Basis(Vector3.UP, atan2(to.x, to.z) * 0.6)).scaled(n.scale)
	for t in v.TIERS:
		Kit.sphere(n, t[0], look.body[ki], Vector3(0, t[1], 0), Vector3(1, t[2], 0.9))
	Kit.sphere(n, 0.36, look.hat[ki], Vector3(0.05, 1.42, 0), Vector3(1, 0.56, 1)).rotation.z = -0.25
	Kit.spike(n, 0.1, 0.4, look.top, Vector3(0.1, 1.6, 0), Vector3(0.25, 1, 0))
	for sx in [-1.0, 1.0]:    # 눈이 휘둥그레
		Kit.sphere(n, 0.17, Color(1, 0.97, 0.88), Vector3(sx * 0.18, 1.02, 0.4), Vector3(1, 1.1, 0.7))
		Kit.sphere(n, 0.06, Color(0.1, 0.02, 0.02), Vector3(sx * 0.18, 1.02, 0.52), Vector3.ONE, 0.0, false)
	Kit.sphere(n, 0.11, Color(0.25, 0.04, 0.05), Vector3(0, 0.74, 0.46), Vector3(1, 1.2, 0.5), 0.0, false)
