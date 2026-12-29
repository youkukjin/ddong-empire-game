extends SceneTree
## [구상 그림] 똥건 "참았다가 한 방!" 장면. 게임 규칙은 안 바꿔요.
## xvfb-run godot --path . --fixed-fps 60 --resolution 720x1280 -s tests/endure_art.gd -- <폴더> <calm|warm|hot|stomp|burst|skill|dizzy> <close|game>
const Save := preload("res://scripts/save_data.gd")
const S := preload("res://tests/endure_kit.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const SkillFx := preload("res://scenes/survivor/skill_fx.gd")
var D := Vector3(0.86, 0, 0.51)    # 돌진 방향
var sv
var v
var hero: Node3D
var body: Node3D
var part := ""
var game := false
var cb: Basis

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	seed(7)
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	part = a[1]
	game = a[2] == "game"
	if game:
		D = Vector3(0.42, 0, 0.907)
	Save.path = "user://endure_%s_%s.cfg" % [part, a[2]]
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
	body = hero._body
	v._gag._next = 999.0
	var mobs := []
	if part == "burst" or part == "skill":
		mobs = [[-190, -150], [-250, 60], [-70, -230], [60, -260], [-130, 210]] if game else []
		if part == "skill":
			mobs.append_array([[110, 40], [40, 120], [-100, 70], [120, -70], [-60, -110]])
	elif game:
		mobs = [[-120, -90], [115, -60], [-150, 90], [100, 120], [10, -170], [-230, -30], [225, 40], [-40, 185]]
	for m in mobs:
		var e: Dictionary = sv.rules.spawn_enemy("warrior" if (int(m[0]) % 20 == 0) else "runner", sv.rules.hero + Vector2(m[0], m[1]))
		if not sv.rules.enemies.has(e):
			sv.rules.enemies.append(e)
		e.speed = 0.0
		e.hp = 9999.0
	for i in 3:
		await process_frame
	if part == "skill":    # 지금 있는 박치기 스킬 그대로, 이마가 닿는 순간
		v._face3 = D
		v.on_headbutt(125.0, false)
		for i in 13:
			await process_frame
	v._sync_enemies(sv.rules)
	if part != "skill":
		for c in v.fx_layer.get_children():
			c.queue_free()
	await process_frame
	sv.process_mode = Node.PROCESS_MODE_DISABLED
	v.process_mode = Node.PROCESS_MODE_DISABLED
	if part != "skill":
		body.transform = Transform3D.IDENTITY
		hero.rotation = Vector3.ZERO
	for c in hero._flies.find_children("*", "MeshInstance3D", true, false):
		c.cast_shadow = 0
	if not game:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = Vector2i(2000, 1100) if part == "burst" else Vector2i(900, 1000)
		for c in sv.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		for c in sv.find_children("*", "Control", true, false):
			c.visible = false
		v._hero_mark.visible = false
		var cam: Camera3D = v.camera
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = 26.0
		var p := deg_to_rad(15.0 if part == "burst" else 9.0)
		var at: Vector3 = v.hero3 + (Vector3(1.45, 1.25, 0) if part == "burst" else Vector3(0, 0.95, 0))
		var dist := 8.5 if part == "burst" else 7.0
		cam.position = at + Vector3(0, sin(p), cos(p)) * dist
		cam.look_at(at)
	else:
		sv.muscle_bar.value = sv.muscle_bar.max_value * {"calm": 0.1, "warm": 0.5, "hot": 0.85, "stomp": 1.0, "burst": 1.0, "skill": 0.4, "dizzy": 0.0}[part]
		sv.muscle_text.text = {"calm": "참는 중 10%", "warm": "참는 중 50%", "hot": "참는 중 85%", "stomp": "못 참아!!", "burst": "못 참아!!", "skill": "참는 중 40%", "dizzy": "참는 중 0%"}[part]
	cb = v.camera.global_basis
	call("_" + part)
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0].path_join("%s-%s.png" % [a[2], part]))
	DirAccess.remove_absolute(Save.path)
	quit()

func arms(r: Vector3, l: Vector3) -> void:
	hero._arm_r.rotation = r
	hero._arm_l.rotation = l

# ------------------------------------------------------------ 달아오른 이마
static var _hs: Shader
## 머리 덩이 재질을 바꿔 이마 가운데에서부터 빨갛게 번지게 (몸 크기·모양은 그대로)
func heat(amount: float, r: float, glow: float, col := Color(1.0, 0.08, 0.03)) -> void:
	if not _hs:
		_hs = Shader.new()
		var c: String = Kit.TOON_CODE
		c = c.replace("varying vec3 wp;", "varying vec3 wp;\nuniform vec3 hc; uniform float hr = 0.5; uniform float ha = 0.0; uniform float hg = 0.0; uniform vec4 hcol : source_color;")
		c = c.replace("void fragment() {", "void fragment() {\n\tfloat hh = ha * (1.0 - smoothstep(hr * 0.35, hr, length((wp - hc) * vec3(0.8, 1.0, 0.8))));\n\tvec3 base = mix(albedo.rgb, hcol.rgb, hh);")
		c = c.replace("ALBEDO = albedo.rgb *", "ALBEDO = base *").replace("EMISSION = albedo.rgb * emission_energy;", "EMISSION = base * hh * hg;")
		_hs.code = c
	var fy: float = hero._face_y
	var at := body.global_transform * Vector3(0, fy + 0.38, 0.42)
	for t in hero._tiers:
		var m := ShaderMaterial.new()
		m.shader = _hs
		var old: ShaderMaterial = t.material_override
		for k in ["albedo", "grain", "rim_amount", "gloss"]:
			m.set_shader_parameter(k, old.get_shader_parameter(k))
		m.set_shader_parameter("hc", at)
		m.set_shader_parameter("hr", r)
		m.set_shader_parameter("ha", amount)
		m.set_shader_parameter("hg", glow)
		m.set_shader_parameter("hcol", col)
		m.next_pass = Kit.outline_mat()
		t.material_override = m

func hide_mouth() -> void:    # 웃는 입을 떼고 다른 입을 붙여요
	for c in body.get_children():
		if c is MeshInstance3D and c.mesh is ArrayMesh and c.position == Vector3.ZERO and c.get_aabb().position.y > 0.8:
			c.visible = false

func patch(pts: PackedVector2Array, off: float, col: Color) -> void:
	hero._ball_patch(pts, Vector3(0, .97, 0), Vector3(.85, .493, .782), off, col)

func brows(tilt: float, dy: float) -> void:
	var fy: float = hero._face_y
	for sx in [-1.0, 1.0]:
		var c := Kit.capsule(body, 0.055, 0.34, Color(0.2, 0.07, 0.04), Vector3(sx * 0.22, fy + dy, 0.64), false)
		c.rotation.z = PI / 2 + sx * tilt

## 콧김: 눈 사이 아래에서 양옆으로 뿜는 통통한 김 (앞이 크고 뒤가 작아요)
func snort(big: float, n: int) -> void:
	var fy: float = hero._face_y
	for sx in [-1.0, 1.0]:
		for k in n:
			var t := (k + 1.0) / n
			var p := Vector3(sx * (0.52 + 0.62 * t * big), fy - 0.2 + 0.2 * t, 0.62 - 0.1 * t)
			puff(body, p, (0.06 + 0.12 * t) * big, k)

func puff(par: Node3D, p: Vector3, r: float, sd := 0, col := Color(0.97, 0.97, 1.0)) -> Node3D:
	var n := Node3D.new()
	par.add_child(n)
	n.position = p
	for q in [[Vector3.ZERO, 1.0], [Vector3(0.75, 0.2, 0.1), 0.7], [Vector3(-0.7, 0.25, 0.0), 0.75], [Vector3(0.1, 0.7, 0.0), 0.72]]:
		var b := Kit.sphere(n, r * q[1], col, (q[0] as Vector3) * r, Vector3.ONE, 0.25)
		b.cast_shadow = 0
	n.rotation.z = sd * 0.9
	return n

## 머리 위로 피어오르는 김: 아래는 가늘고 위로 갈수록 굵게 구불구불
func steam(big: float) -> void:
	var top: float = hero._face_y + 0.85
	for q in [[-0.5, 0.95, 0.9], [0.5, 0.95, 0.9]]:
		var k := 0
		for j in 5:
			var t := j / 4.0
			puff(body, Vector3(float(q[0]) * (1.0 + 0.35 * t) + sin(t * 5.0 + float(q[0]) * 6.0) * 0.08, top - 1.05 + float(q[1]) + t * 0.95 * float(q[2]) * big, -0.05), (0.05 + 0.115 * t) * big, k)
			k += 1

## 화난 핏줄 (입체 # 모양)
func vein(at: Vector3, r: float) -> void:
	var n := Node3D.new()
	body.add_child(n)
	n.position = at
	for k in 4:
		var a := TAU * k / 4.0 + 0.2
		var x := Vector3(cos(a), sin(a), 0)
		var y := Vector3(-sin(a), cos(a), 0)
		var pts := PackedVector3Array()
		for i in 11:    # 가운데를 향해 꺾인 ㄱ자 네 개
			var t := i / 10.0 * 2.0 - 1.0
			var u := 0.28 + 0.9 * t * t * t * t if t < 0.0 else 0.28
			var w := 0.28 if t < 0.0 else 0.28 + 0.9 * t
			if t < 0.0:
				u = 0.28 - 0.9 * t
			pts.append((x * u + y * w) * r + Vector3(0, 0, 0.02))
		S.tube(n, pts, r * 0.17, Color(0.36, 0.0, 0.05), false, false).cast_shadow = 0

func gritted(y: float, w: float, h: float) -> void:
	patch(S._oval(Vector2(0, y), w + 0.035, h + 0.03), 0.03, Kit.INK)
	patch(S._oval(Vector2(0, y), w, h), 0.038, Color.WHITE)
	patch(PackedVector2Array([Vector2(-w, y + .011), Vector2(w, y + .011), Vector2(w, y - .011), Vector2(-w, y - .011)]), 0.046, Kit.INK)
	for k in 5:
		var x := (k - 2) * w * 0.36
		patch(PackedVector2Array([Vector2(x - .009, y + h * .85), Vector2(x + .009, y + h * .85), Vector2(x + .009, y - h * .85), Vector2(x - .009, y - h * .85)]), 0.046, Kit.INK)

func cheeks(r: float, col: Color) -> void:
	var fy: float = hero._face_y
	for sx in [-1.0, 1.0]:
		Kit.sphere(body, r, col, Vector3(sx * 0.4, fy - 0.33, 0.6), Vector3(1.0, 0.85, 0.7))

# ------------------------------------------------------------ 장면
func _calm() -> void:
	arms(Vector3(0, 0, -0.35), Vector3(0, 0, 0.1))

func _warm() -> void:    # 꾹 다문 입, 이마가 발그레, 콧김 푸슉
	arms(Vector3(0.1, 0, -1.6), Vector3(0.1, 0, 0.3))
	heat(0.85, 0.56, 0.12, Color(1.0, 0.16, 0.1))
	hide_mouth()
	brows(0.22, 0.24)
	var y: float = hero._face_y - 0.42
	var w := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		w.append(Vector2(-0.22 + 0.44 * t, y + 0.028 * sin(t * TAU * 1.5) + 0.026))
	for i in 21:
		var t := 1.0 - i / 20.0
		w.append(Vector2(-0.22 + 0.44 * t, y + 0.028 * sin(t * TAU * 1.5) - 0.026))
	patch(w, 0.05, Kit.INK)
	snort(0.75, 3)

func _hot() -> void:    # 이를 꽉, 머리가 새빨갛고 김이 모락모락
	arms(Vector3(-0.35, 0, -2.0), Vector3(-0.35, 0, 0.42))
	body.rotation.x = 0.12
	heat(1.0, 1.05, 0.28)
	hide_mouth()
	brows(0.5, 0.2)
	gritted(hero._face_y - 0.42, 0.3, 0.1)
	vein(Vector3(0.3, hero._face_y + 0.4, 0.62), 0.15)
	snort(1.0, 4)
	steam(1.05)

func _stomp() -> void:
	_hot()

func _dizzy() -> void:
	arms(Vector3(0, 0, -2.3), Vector3(0, 0, 0.3))
	body.rotation.z = 0.12
	heat(0.35, 0.6, 0.0, Color(1.0, 0.3, 0.2))
	var top: float = hero._face_y + 0.75
	for k in 5:
		var a := TAU * k / 5.0
		var st := SkillFx.put(body, "star", Vector3(cos(a) * 0.85, top + 0.12 * sin(a), sin(a) * 0.7), Color(1, 0.85, 0.2), 0.4)
		st.scale = Vector3.ONE * 0.34
		st.cast_shadow = 0

func _skill() -> void:
	pass

func _burst() -> void:
	var h3: Vector3 = v.hero3
	var side := Vector3(-D.z, 0, D.x)    # 카메라 쪽
	# 똥건: 몸을 앞으로 눕혀 이마로 들이받아요. 팔은 뒤로 쭉, 몸은 땅에서 떠요
	hero.position = h3 + D * 0.15 + Vector3(0, 0.55, 0)
	hero.basis = (Basis(D.cross(Vector3.UP).normalized(), -0.85) * Basis(Vector3.UP, atan2(D.x, D.z) - 0.85)).scaled(hero.scale)
	if game:
		hero.basis = (Basis(D.cross(Vector3.UP).normalized(), -0.5) * Basis(Vector3.UP, atan2(D.x, D.z))).scaled(hero.scale)
	arms(Vector3(0.9, 0, -2.2), Vector3(0.9, 0, 0.2))
	heat(1.0, 1.25, 0.5, Color(1.0, 0.1, 0.02))
	hide_mouth()
	S.face(hero, "shout")
	hero._flies.visible = false
	var tip: Vector3 = body.global_transform * Vector3(0, hero._face_y + 0.75, 0.15)
	var hit := tip + D * 0.35
	var bk := -cb.z
	S.star(v, hit + bk * 1.5, cb, 2.3, 1.15, 14, Color(1, 0.27, 0.04), 3)
	S.star(v, hit + bk * 1.4, cb, 1.85, 0.95, 14, Color(1, 0.8, 0.12), 4)
	S.star(v, hit + bk * 1.3, cb, 1.35, 0.72, 14, Color(1, 1, 0.88), 5)
	# 이마 앞에서 갈라지는 충격막
	if false: bow(hit + D * 0.05, D, 1.25, 0.95, Color(1.0, 0.55, 0.05, 0.75))
	if false: bow(hit + D * 0.2, D, 0.95, 0.9, Color(1.0, 0.95, 0.5, 0.85))
	# 몸 뒤로 길게 끌리는 불꽃 줄기
	var tail: Vector3 = body.global_transform * Vector3(0, 0.45, -0.3)
	for q in [[0.0, 0.0, 2.7, 0.5], [0.42, 0.25, 2.1, 0.32], [-0.42, 0.3, 2.2, 0.32], [0.3, -0.3, 1.8, 0.28], [-0.3, -0.25, 1.7, 0.28]]:
		for w in [[1.0, Color(1.0, 0.25, 0.03)], [0.62, Color(1.0, 0.78, 0.1)]]:
			flame_tail(tail + side * float(q[0]) + Vector3(0, float(q[1]), 0) + (cb.z * 0.12 if float(w[0]) < 1.0 else Vector3.ZERO), float(q[2]) * lerpf(0.75, 1.0, float(w[0])), float(q[3]) * float(w[0]), w[1], float(q[0]) * 5.0)
	for k in 5:
		var cr := SkillFx.put(v, "crack", h3 + D * (k * 0.85 - 0.6) + Vector3(0, 0.05, 0), Color.WHITE, 0.0, false)
		cr.scale = Vector3.ONE * (0.55 + k * 0.2)
		cr.rotation.y = k * 1.3
	for k in 8:
		var sx := 1.0 if k % 2 else -1.0
		var t2 := (k / 2) / 3.0
		puff(v, h3 - D * (0.5 + t2 * 1.5) + side * sx * (0.45 + 0.25 * t2) + Vector3(0, 0.12, 0), 0.16 + 0.14 * t2, k, Color(0.86, 0.74, 0.6))
		var rk := SkillFx.put(v, "earth", h3 + D * (t2 * 1.6 + 0.3) + side * sx * (0.95 + 0.25 * t2), Color.WHITE)
		rk.scale = Vector3.ONE * (0.28 + 0.1 * (k % 3))
		rk.rotation = Vector3(0, k * 1.1, sx * 0.4)
	# 줄줄이 날아가는 졸개들: 앞, 옆, 높이. 가까운 놈은 크게 젖혀지고 먼 놈은 빙글
	var fly := [
		[2.35, 0.95, 0.35, -0.5, 0], [2.0, -1.5, 1.9, 0.9, 1],
		[3.3, 0.7, 1.35, 1.1, 1], [2.7, -1.2, 2.75, -1.0, 0],
		[3.5, -0.1, 0.75, 1.7, 0], [3.6, -0.6, 2.2, 2.3, 1],
		[4.3, 0.5, 1.75, -1.9, 0], [4.4, -0.9, 1.1, 2.9, 1], [3.7, -1.2, 3.1, 0.6, 1]]
	if game:
		fly = [[1.8, 1.25, 0.6, 0.5, 0], [1.7, -1.3, 0.8, -0.6, 1], [2.7, 1.5, 1.2, 1.4, 1], [2.6, -1.5, 1.4, -1.5, 0],
			[2.9, 0.1, 0.7, 2.6, 0], [3.5, 1.0, 1.5, 2.2, 1], [3.6, -0.8, 1.2, -2.3, 1], [1.2, 1.9, 1.7, 0.9, 0], [1.1, -1.9, 1.7, -0.9, 1]]
	var i := 0
	for f in fly:
		var p: Vector3 = h3 + D * float(f[0]) + side * float(f[1]) + Vector3(0, float(f[2]), 0)
		mob(p, float(f[3]), int(f[4]), i)
		streak(hit + (p - hit) * 0.3 + bk * 0.4, p + bk * 0.3)
		i += 1

## 뒤로 갈수록 가늘게 흔들리는 불꽃 한 줄기
func flame_tail(at: Vector3, ln: float, r: float, col: Color, ph: float) -> void:
	var pts := PackedVector3Array()
	var side := Vector3(-D.z, 0, D.x)
	for i in 21:
		var t := i / 20.0
		pts.append(at - D * ln * t + (Vector3.UP * 0.12 * sin(t * 6.0 + ph) + side * 0.08 * cos(t * 7.0 + ph)) * t)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in 21:
		var t := i / 20.0
		var rr := r * minf(1.0, sqrt(t * 6.0 + 0.05)) * pow(1.0 - t, 0.8) * (1.0 + 0.12 * sin(t * 22.0 + ph))
		var ring := []
		for k in 13:
			var a := TAU * k / 12.0
			var nn := side * cos(a) + Vector3.UP * sin(a)
			ring.append([pts[i] + nn * rr, nn, Vector2.ZERO])
		rings.append(ring)
	for i in 20:
		for k in 12:
			S._quad(st, rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kit.mat(col, 0.0, 0.5, true, false)
	mi.cast_shadow = 0
	v.add_child(mi)

func streak(a: Vector3, c: Vector3) -> void:
	var n := Kit.cylinder(v, 0.11, 0.0, 1.0, Color(1, 0.9, 0.5), Vector3.ZERO, 0.0, false)
	n.material_override = Kit.mat(Color(1, 0.92, 0.55, 0.5), 0.0, 0.5, true, false)
	n.cast_shadow = 0
	Kit.stretch_between(n, a, c)

## 이마 앞에 생기는 둥근 충격막 (앞은 진하고 가장자리로 갈수록 뾰족하게 흩어져요)
func bow(at: Vector3, dir: Vector3, r: float, spread: float, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 48
	var nv := 10
	var P := func(i: int, j: int) -> Vector3:
		var a := TAU * i / nu
		var jag := 1.0 + (0.22 if i % 4 < 2 else 0.0) * pow(float(j) / nv, 3.0)
		var th := spread * jag * float(j) / nv
		return Vector3(sin(th) * cos(a) * r, (cos(th) - 1.0) * r * 1.5, sin(th) * sin(a) * r)
	for j in nv:
		for i in nu:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var al := pow(float(q[1]) / nv, 1.6)
				st.set_color(Color(1, 1, 1, al))
				st.add_vertex(P.call(q[0], q[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	mi.material_override = m
	mi.cast_shadow = 0
	mi.transform = Transform3D(Kit.basis_along(dir), at + dir * 0.35)
	v.add_child(mi)

func mob(p: Vector3, spin: float, ki: int, k: int) -> void:
	var look: Dictionary = v.ENEMY_LOOKS.yard
	var n := Node3D.new()
	v.add_child(n)
	n.position = p
	n.basis = (cb * Basis(Vector3.BACK, -spin) * Basis(Vector3.UP, 0.35 * sin(k * 2.0))).scaled(Vector3.ONE * (22.0 if ki == 0 else 19.0) * 3.2 * v.K / 1.4)
	var c := Node3D.new()
	n.add_child(c)
	c.position = Vector3(0, -0.75, 0)
	for t in v.TIERS:
		Kit.sphere(c, t[0], look.body[ki], Vector3(0, t[1], 0), Vector3(1, t[2], 0.9))
	# 모자는 벗겨져 따로 날아가요
	var off := Vector3(0.12, 0.35, 0) if k % 2 else Vector3.ZERO
	Kit.sphere(c, 0.36, look.hat[ki], Vector3(0.05, 1.42, 0) + off, Vector3(1, 0.56, 1)).rotation.z = -0.25
	Kit.spike(c, 0.1, 0.4, look.top, Vector3(0.1, 1.6, 0) + off, Vector3(0.25, 1, 0))
	for sx in [-1.0, 1.0]:
		Kit.sphere(c, 0.18, Color(1, 0.97, 0.88), Vector3(sx * 0.19, 1.02, 0.4), Vector3(1, 1.1, 0.7))
		Kit.sphere(c, 0.06, Color(0.1, 0.02, 0.02), Vector3(sx * 0.19, 1.02, 0.53), Vector3.ONE, 0.0, false)
	Kit.sphere(c, 0.13, Color(0.25, 0.04, 0.05), Vector3(0, 0.72, 0.45), Vector3(1, 1.3, 0.5), 0.0, false)
