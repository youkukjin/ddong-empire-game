extends RefCounted
## 배지 3D 메달 (2026-12-13 수집 4/6): 둥근 금속 메달 + 리본 + 가운데 무늬. 못 얻은 배지는 그림자.
const Kit := preload("res://scripts/view3d/kit3d.gd")


static func make_view(shape: String, col: Color, size: Vector2, known := true) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size = size
	box.custom_minimum_size = size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.8, 0.75)
	env.environment.ambient_light_energy = 0.4
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	sun.light_energy = 0.75
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.1, 4.6), Vector3(0, 0.05, 0), Vector3.UP)
	var m := Node3D.new()
	m.rotation.y = -0.35
	vp.add_child(m)
	build(m, shape, col, known)
	return box


static func build(p: Node3D, shape: String, col: Color, known := true) -> void:
	var dark := Color(0.17, 0.16, 0.21)
	var metal := col if known else dark
	var ink := col.darkened(0.45) if known else dark.lightened(0.05)
	var white := Color(1, 1, 1) if known else dark.lightened(0.08)
	# 리본 두 가닥
	for sx in [-1.0, 1.0]:
		var rb := Kit.box(p, Vector3(0.32, 0.9, 0.06), Color(0.85, 0.2, 0.3) if known else dark, Vector3(sx * 0.22, 0.95, -0.05))
		rb.rotation.z = -sx * 0.22
	# 메달 몸통과 테두리 (앞쪽으로 갈수록 한 겹씩 어두운 색)
	var disc := Kit.cylinder(p, 0.78, 0.78, 0.16, metal, Vector3(0, 0, 0))
	disc.rotation.x = PI / 2
	var rim := Kit.torus(p, 0.68, 0.82, metal.lightened(0.15), Vector3(0, 0, 0.04))
	rim.rotation.x = PI / 2
	Kit.sphere(p, 0.6, ink, Vector3(0, 0, 0.05), Vector3(1, 1, 0.35))
	var em := Node3D.new()
	em.position = Vector3(0, 0, 0.3)
	em.scale = Vector3.ONE * 1.35
	p.add_child(em)
	var pp := p
	p = em
	var z := 0.0
	match shape:
		"cloud":
			for k in [[-0.22, -0.05, 0.2], [0.0, 0.08, 0.26], [0.22, -0.04, 0.2], [0.0, -0.12, 0.22]]:
				Kit.sphere(p, k[2], white, Vector3(k[0], k[1], z), Vector3(1, 0.9, 0.5))
		"broom":
			Kit.cylinder(p, 0.03, 0.03, 0.62, white, Vector3(0.08, 0.1, z)).rotation.z = -0.5
			Kit.cylinder(p, 0.05, 0.17, 0.22, Color(1, 0.8, 0.3) if known else dark.lightened(0.1), Vector3(-0.14, -0.18, z)).rotation.z = -0.5
		"swords":
			for s in [-1.0, 1.0]:
				var sw := Kit.box(p, Vector3(0.1, 0.9, 0.05), white, Vector3(0, 0, z))
				sw.rotation.z = s * 0.7
		"trophy":
			Kit.cylinder(p, 0.28, 0.16, 0.34, Color(1, 0.85, 0.3) if known else dark.lightened(0.1), Vector3(0, 0.1, z))
			Kit.cylinder(p, 0.05, 0.05, 0.22, white, Vector3(0, -0.16, z))
			Kit.box(p, Vector3(0.36, 0.07, 0.07), white, Vector3(0, -0.28, z))
		"shoe":
			Kit.sphere(p, 0.3, white, Vector3(0, -0.05, z), Vector3(1.3, 0.6, 0.5))
			Kit.sphere(p, 0.18, white, Vector3(0.12, 0.12, z), Vector3(1, 1, 0.5))
		"clock":
			Kit.torus(p, 0.04, 0.3, white, Vector3(0, 0, z)).rotation.x = PI / 2
			Kit.box(p, Vector3(0.05, 0.26, 0.04), white, Vector3(0, 0.1, z + 0.02))
			Kit.box(p, Vector3(0.2, 0.05, 0.04), white, Vector3(0.08, 0, z + 0.02))
		"book":
			Kit.box(p, Vector3(0.5, 0.4, 0.1), white, Vector3(0, 0, z))
			Kit.box(p, Vector3(0.04, 0.42, 0.12), ink, Vector3(0, 0, z + 0.01))
		"hat":
			Kit.sphere(p, 0.22, white, Vector3(0, 0.06, z), Vector3(1, 0.8, 0.5))
			Kit.cylinder(p, 0.3, 0.3, 0.05, white, Vector3(0, -0.1, z)).rotation.x = PI / 2
		"clover":
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4.0
				Kit.sphere(p, 0.17, white, Vector3(cos(a) * 0.17, sin(a) * 0.17, z), Vector3(1, 1, 0.5))
		"star":
			for i in 5:
				var a := TAU * i / 5.0 + PI / 2.0
				Kit.spike(p, 0.11, 0.38, white, Vector3(cos(a) * 0.12, sin(a) * 0.12, z), Vector3(cos(a), sin(a), 0.0))
			Kit.sphere(p, 0.16, white, Vector3(0, 0, z), Vector3(1, 1, 0.5))
		_:    # flag
			Kit.cylinder(p, 0.03, 0.03, 0.7, white, Vector3(-0.15, 0, z))
			Kit.prism(p, Vector3(0.4, 0.3, 0.05), Color(1, 0.4, 0.4) if known else dark.lightened(0.1), Vector3(0.08, 0.2, z))
