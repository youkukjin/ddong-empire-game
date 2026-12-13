extends RefCounted
## 도감용 3D 똥 모형 (2026-12-13 오빠 "새로 추가하는 이미지는 3D로 깔끔하게"): 게임 속 똥과 같은 크레용 툰 3D.
## 한 칸씩 작은 화면에 한 번만 그려요(UPDATE_ONCE). 못 만난 똥은 그림자(어두운 한 색)로 보여요.
const Kit := preload("res://scripts/view3d/kit3d.gd")


static func make_view(kind: String, col: Color, size: Vector2, known := true, yaw := -0.5) -> SubViewportContainer:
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
	env.environment.ambient_light_color = Color(0.8, 0.75, 0.7)
	env.environment.ambient_light_energy = 0.5
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, 5.4), Vector3(0, 0.15, 0), Vector3.UP)
	var pivot := Node3D.new()
	pivot.rotation.y = yaw
	vp.add_child(pivot)
	build(pivot, kind, col if known else Color(0.16, 0.15, 0.2), known)
	return box


static func _poop(p: Node3D, s: float, col: Color, pos := Vector3.ZERO, squash := 1.0) -> void:
	for t in [[0.0, 0.62, 0.62], [0.42, 0.46, 0.66], [0.75, 0.3, 0.72]]:
		Kit.sphere(p, t[1] * s, col, pos + Vector3(0, t[0] * s * squash, 0), Vector3(1, t[2] * squash, 1))
	Kit.spike(p, 0.1 * s, 0.25 * s, col, pos + Vector3(0, 0.95 * s * squash, 0), Vector3(0.4, 1, 0))


static func _face(p: Node3D, y: float, z: float, s: float, known: bool, fierce := false) -> void:
	if not known:
		return
	for sx in [-1.0, 1.0]:
		if fierce:
			Kit.fierce_eye(p, Vector3(sx * 0.2 * s, y, z), 0.12 * s)
		else:
			Kit.eye(p, Vector3(sx * 0.2 * s, y, z), 0.12 * s)


## kind: warrior·runner·brute·archer·mortar·bat·golem·wyrm·captain·demon·dragon·mutant·octo
static func build(p: Node3D, kind: String, col: Color, known := true) -> void:
	var dark := not known
	var acc := Color(0.16, 0.15, 0.2) if dark else col.darkened(0.35)
	var gold := Color(0.16, 0.15, 0.2) if dark else Color(1, 0.82, 0.25)
	var root := Node3D.new()
	root.position.y = -0.6
	p.add_child(root)
	Kit.shadow(root, 0.9)
	match kind:
		"warrior":
			_poop(root, 1.0, col)
			_face(root, 0.55, 0.52, 1.0, known)
			Kit.cylinder(root, 0.3, 0.42, 0.22, acc, Vector3(0, 1.05, 0))
		"runner":
			_poop(root, 0.85, col, Vector3.ZERO, 0.85)
			_face(root, 0.5, 0.46, 0.85, known)
			for i in 3:
				Kit.box(root, Vector3(0.5, 0.05, 0.05), acc.lightened(0.3), Vector3(-0.85, 0.25 + i * 0.22, -0.1))
			for sx in [-1.0, 1.0]:
				Kit.sphere(root, 0.16, acc, Vector3(sx * 0.3, 0.05, 0.3), Vector3(1, 0.6, 1.4))
		"brute":
			_poop(root, 1.25, col)
			_face(root, 0.7, 0.66, 1.25, known, true)
			for sx in [-1.0, 1.0]:
				Kit.spike(root, 0.14, 0.4, gold, Vector3(sx * 0.45, 1.15, 0), Vector3(sx * 0.7, 1, 0))
				Kit.sphere(root, 0.22, col, Vector3(sx * 0.85, 0.5, 0.1))
		"archer":
			_poop(root, 1.0, col)
			_face(root, 0.55, 0.52, 1.0, known)
			var bow := Kit.torus(root, 0.04, 0.55, acc.lightened(0.2), Vector3(0.7, 0.55, 0.2))
			bow.rotation = Vector3(0, 0, 0)
			Kit.cylinder(root, 0.02, 0.02, 1.0, Color(0.95, 0.9, 0.8) if known else acc, Vector3(0.7, 0.55, 0.2))
			Kit.cylinder(root, 0.28, 0.4, 0.2, Color(0.4, 0.7, 0.3) if known else acc, Vector3(0, 1.05, 0))
		"mortar":
			_poop(root, 1.0, col.darkened(0.2))
			_face(root, 0.55, 0.52, 1.0, known)
			var tube := Kit.cylinder(root, 0.18, 0.28, 0.9, Color(0.35, 0.35, 0.4) if known else acc, Vector3(0.55, 0.75, 0))
			tube.rotation.z = -0.5
			Kit.sphere(root, 0.15, Color(1, 0.55, 0.15) if known else acc, Vector3(0.9, 1.25, 0), Vector3.ONE, 0.4 if known else 0.0)
		"bat":
			_poop(root, 0.85, col, Vector3(0, 0.15, 0))
			_face(root, 0.7, 0.45, 0.85, known, true)
			for sx in [-1.0, 1.0]:
				var w := Kit.prism(root, Vector3(1.3, 0.8, 0.05), acc.lightened(0.15), Vector3(sx * 0.95, 0.85, -0.1))
				w.rotation.z = sx * -0.3
				Kit.spike(root, 0.1, 0.4, acc, Vector3(sx * 0.2, 1.1, 0), Vector3(sx * 0.3, 1, 0))
		"golem":
			Kit.box(root, Vector3(1.3, 1.1, 1.0), col, Vector3(0, 0.55, 0))
			Kit.box(root, Vector3(0.9, 0.7, 0.8), col.lightened(0.1), Vector3(0, 1.3, 0.05))
			for sx in [-1.0, 1.0]:
				Kit.box(root, Vector3(0.45, 0.9, 0.45), acc, Vector3(sx * 0.95, 0.65, 0.05))
				Kit.sphere(root, 0.1, Color(1, 0.85, 0.3) if known else acc, Vector3(sx * 0.22, 1.35, 0.5), Vector3.ONE, 0.6 if known else 0.0)
			Kit.sphere(root, 0.22, Color(0.3, 0.6, 0.25) if known else acc, Vector3(-0.4, 1.7, 0), Vector3(1.4, 0.5, 1))
		"wyrm":
			for i in 5:
				Kit.sphere(root, 0.5 - i * 0.05, col if i % 2 == 0 else col.lightened(0.08), Vector3(-0.7 + i * 0.35, 0.45 + sin(i * 1.3) * 0.25, 0))
			Kit.sphere(root, 0.5, col, Vector3(0.95, 1.0, 0.1))
			_face(root, 1.1, 0.5, 1.0, known, true)
			Kit.spike(root, 0.12, 0.4, gold, Vector3(0.8, 1.45, 0.1), Vector3(-0.3, 1, 0))
			Kit.spike(root, 0.12, 0.4, gold, Vector3(1.1, 1.45, 0.1), Vector3(0.3, 1, 0))
		"captain":
			_poop(root, 1.1, col)
			_face(root, 0.6, 0.57, 1.1, known, true)
			Kit.cylinder(root, 0.25, 0.5, 0.35, Color(0.7, 0.72, 0.8) if known else acc, Vector3(0, 1.1, 0))
			Kit.spike(root, 0.07, 0.4, Color(0.9, 0.2, 0.2) if known else acc, Vector3(0, 1.4, 0), Vector3.UP)
			var sw := Kit.box(root, Vector3(0.12, 1.2, 0.05), Color(0.85, 0.87, 0.92) if known else acc, Vector3(0.8, 0.8, 0.25), 0.1 if known else 0.0)
			sw.rotation.z = -0.35
		"demon":
			Kit.prism(root, Vector3(1.9, 1.8, 0.12), Color(0.35, 0.15, 0.5) if known else acc, Vector3(0, 0.9, -0.5))
			_poop(root, 1.2, col)
			_face(root, 0.65, 0.62, 1.2, known, true)
			for sx in [-1.0, 1.0]:
				Kit.spike(root, 0.15, 0.6, Color(0.9, 0.2, 0.2) if known else acc, Vector3(sx * 0.35, 1.2, 0), Vector3(sx * 0.9, 1, 0))
		"dragon":
			_poop(root, 1.15, col)
			_face(root, 0.62, 0.6, 1.15, known, true)
			for sx in [-1.0, 1.0]:
				var w := Kit.prism(root, Vector3(1.3, 1.0, 0.05), acc.lightened(0.1), Vector3(sx * 1.0, 1.0, -0.2))
				w.rotation.z = sx * -0.45
				Kit.spike(root, 0.12, 0.5, gold, Vector3(sx * 0.35, 1.2, 0), Vector3(sx * 0.6, 1, 0))
			Kit.sphere(root, 0.3, col.lightened(0.1), Vector3(0, 0.35, 0.7), Vector3(1.2, 0.7, 1))
		"mutant":
			_poop(root, 1.1, col)
			for k in 3:
				var hx := (k - 1) * 0.62
				Kit.sphere(root, 0.38, col.lightened(0.05), Vector3(hx, 1.25 + (0.2 if k == 1 else 0.0), 0.15))
				_face(root, 1.3 + (0.2 if k == 1 else 0.0), 0.42, 0.55, known, true)
				if known:
					Kit.spike(root, 0.1, 0.35, Color(0.4, 1, 0.3), Vector3(hx, 1.6 + (0.2 if k == 1 else 0.0), 0.15), Vector3.UP)
		"octo":
			Kit.sphere(root, 0.8, col, Vector3(0, 1.0, 0), Vector3(1, 1.1, 1))
			_face(root, 1.1, 0.7, 1.3, known, true)
			for i in 6:
				var a := TAU * i / 6.0
				var t := Kit.capsule(root, 0.14, 0.9, col.darkened(0.1), Vector3(cos(a) * 0.55, 0.3, sin(a) * 0.55))
				t.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
			Kit.sphere(root, 0.18, Color(0.15, 0.1, 0.3) if known else acc, Vector3(0.9, 0.2, 0.5))
		_:
			_poop(root, 1.0, col)
			_face(root, 0.55, 0.52, 1.0, known)
