extends RefCounted
## 펫 3D 모양 (2026-12-19): 8종을 툰+크레용 도형으로 만들어요. 앞은 +z, 발은 y=0, 키는 약 1.0.
## make(id) = 판 안·미리보기에 쓰는 모델 / make_view(id, size, known) = 창 카드용 작은 3D 그림 (못 가진 펫은 그림자)
const Kit := preload("res://scripts/view3d/kit3d.gd")


static func make(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Pet_" + id
	match id:
		"fly": _fly(root)
		"snail": _snail(root)
		"worm": _worm(root)
		"bee": _bee(root)
		"chick": _chick(root)
		"mole": _mole(root)
		"dragon": _dragon(root)
		"phoenix": _phoenix(root)
	return root


## 가볍게 위아래로 뛰고 날개·몸이 움직이는 느낌을 주기 위해 meta 에 날개 노드를 담아 둬요
static func _wing(parent: Node3D, pos: Vector3, side: float, size: Vector3, col: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)
	Kit.sphere(pivot, 0.5, col, Vector3(side * size.x * 0.5, 0, 0), size, 0.15)
	var list: Array = parent.get_meta("wings", [])
	list.append(pivot)
	parent.set_meta("wings", list)
	return pivot


static func _face(parent: Node3D, y: float, z: float, spread: float, r: float) -> void:
	for sx in [-1.0, 1.0]:
		Kit.eye(parent, Vector3(sx * spread, y, z), r)


static func _fly(root: Node3D) -> void:
	var dark := Color(0.28, 0.24, 0.22)
	Kit.sphere(root, 0.34, dark, Vector3(0, 0.55, -0.12), Vector3(1, 0.9, 1.25))
	Kit.sphere(root, 0.3, Color(0.4, 0.34, 0.3), Vector3(0, 0.62, 0.22))
	for sx in [-1.0, 1.0]:
		Kit.sphere(root, 0.17, Color(0.9, 0.2, 0.2), Vector3(sx * 0.15, 0.7, 0.42), Vector3(1, 1.1, 0.8), 0.2)
		Kit.sphere(root, 0.06, Color(1, 1, 1), Vector3(sx * 0.12, 0.74, 0.55), Vector3.ONE, 0.7, false)
		_wing(root, Vector3(sx * 0.22, 0.85, -0.05), sx, Vector3(0.7, 0.05, 0.42), Color(0.85, 0.95, 1.0))
		for k in 2:
			Kit.cylinder(root, 0.025, 0.025, 0.2, dark, Vector3(sx * 0.14, 0.2, 0.0 + k * 0.2 - 0.15))


static func _snail(root: Node3D) -> void:
	var body := Color(0.95, 0.82, 0.62)
	Kit.sphere(root, 0.3, body, Vector3(0, 0.2, 0.18), Vector3(0.9, 0.7, 1.9))
	Kit.sphere(root, 0.24, body, Vector3(0, 0.45, 0.55), Vector3(0.9, 1.1, 0.9))
	for sx in [-1.0, 1.0]:
		Kit.cylinder(root, 0.03, 0.03, 0.3, body, Vector3(sx * 0.1, 0.78, 0.6))
		Kit.eye(root, Vector3(sx * 0.1, 0.96, 0.62), 0.09)
	Kit.sphere(root, 0.4, Color(0.55, 0.78, 0.45), Vector3(0, 0.62, -0.12), Vector3(0.8, 1.0, 1.0))
	Kit.torus(root, 0.16, 0.3, Color(0.4, 0.62, 0.3), Vector3(0.28, 0.64, -0.12), 0.0).rotation.z = PI / 2.0
	Kit.sphere(root, 0.12, Color(0.95, 0.5, 0.55), Vector3(0, 0.33, 0.7), Vector3(1.6, 0.35, 0.5), 0.0, false)


static func _worm(root: Node3D) -> void:
	var cols := [Color(1.0, 0.62, 0.68), Color(0.98, 0.72, 0.76), Color(1.0, 0.62, 0.68), Color(0.98, 0.72, 0.76)]
	for i in 4:
		Kit.sphere(root, 0.26 - i * 0.015, cols[i], Vector3(0, 0.28 + (0.05 if i % 2 == 0 else 0.0), -0.55 + i * 0.34), Vector3(1.0, 0.9, 1.0))
	Kit.torus(root, 0.14, 0.2, Color(1.0, 0.45, 0.55), Vector3(0, 0.34, 0.2), 0.0).rotation.x = PI / 2.0
	_face(root, 0.42, 0.46, 0.13, 0.1)
	Kit.sphere(root, 0.05, Color(0.8, 0.25, 0.3), Vector3(0, 0.22, 0.72), Vector3(1.6, 0.6, 0.5), 0.0, false)
	Kit.sphere(root, 0.28, Color(0.75, 0.55, 0.35), Vector3(0, 0.0, 0.2), Vector3(1.8, 0.2, 2.6), 0.0, false)


static func _bee(root: Node3D) -> void:
	var y := Color(1.0, 0.82, 0.2)
	var k := Color(0.2, 0.15, 0.1)
	Kit.sphere(root, 0.4, y, Vector3(0, 0.6, -0.05), Vector3(0.95, 0.95, 1.3))
	for i in 3:
		Kit.torus(root, 0.34, 0.44, k, Vector3(0, 0.6, -0.3 + i * 0.28), 0.0).rotation.x = PI / 2.0
	Kit.spike(root, 0.07, 0.25, k, Vector3(0, 0.55, -0.62), Vector3(0, 0, -1))
	Kit.sphere(root, 0.28, y, Vector3(0, 0.68, 0.38))
	_face(root, 0.74, 0.62, 0.13, 0.1)
	for sx in [-1.0, 1.0]:
		Kit.cylinder(root, 0.02, 0.02, 0.22, k, Vector3(sx * 0.1, 1.04, 0.42)).rotation.z = -sx * 0.3
		Kit.sphere(root, 0.05, k, Vector3(sx * 0.17, 1.17, 0.42))
		_wing(root, Vector3(sx * 0.15, 0.98, -0.1), sx, Vector3(0.65, 0.05, 0.4), Color(0.85, 0.95, 1.0))
	Kit.blush(root, Vector3(0.0, 0.62, 0.63), 0.05)


static func _chick(root: Node3D) -> void:
	var y := Color(1.0, 0.88, 0.3)
	Kit.sphere(root, 0.46, y, Vector3(0, 0.5, 0), Vector3(1, 0.95, 1))
	Kit.spike(root, 0.1, 0.22, Color(1, 0.55, 0.15), Vector3(0, 0.48, 0.44), Vector3(0, 0, 1))
	_face(root, 0.6, 0.38, 0.17, 0.1)
	for sx in [-1.0, 1.0]:
		Kit.blush(root, Vector3(sx * 0.3, 0.46, 0.38), 0.07)
		_wing(root, Vector3(sx * 0.4, 0.5, 0.0), sx, Vector3(0.28, 0.4, 0.3), Color(1.0, 0.8, 0.22))
		Kit.cylinder(root, 0.03, 0.03, 0.14, Color(1, 0.55, 0.15), Vector3(sx * 0.14, 0.07, 0.05))
	for i in 3:
		Kit.sphere(root, 0.07, y, Vector3((i - 1) * 0.07, 0.98 + (0.05 if i == 1 else 0.0), 0.05))
	Kit.sphere(root, 0.07, Color(1, 0.85, 0.2), Vector3(0.3, 0.1, 0.5), Vector3(1.2, 0.5, 1.2), 0.4, false)    # 발치에 똥전 한 알


static func _mole(root: Node3D) -> void:
	var b := Color(0.48, 0.35, 0.28)
	Kit.sphere(root, 0.46, b, Vector3(0, 0.48, 0), Vector3(1, 0.95, 1.05))
	Kit.sphere(root, 0.12, Color(1.0, 0.6, 0.65), Vector3(0, 0.46, 0.5), Vector3(1.2, 0.9, 1.0), 0.1)
	Kit.sphere(root, 0.22, Color(0.7, 0.55, 0.45), Vector3(0, 0.36, 0.34), Vector3(1.2, 0.8, 0.9), 0.0, false)
	for sx in [-1.0, 1.0]:
		Kit.eye(root, Vector3(sx * 0.16, 0.62, 0.38), 0.07)
		Kit.sphere(root, 0.16, b, Vector3(sx * 0.3, 0.9, -0.05), Vector3(0.9, 0.8, 0.5))
		Kit.sphere(root, 0.19, Color(0.6, 0.45, 0.35), Vector3(sx * 0.5, 0.3, 0.3), Vector3(0.7, 0.8, 0.8))
		for k in 3:
			Kit.spike(root, 0.025, 0.12, Color(1, 0.95, 0.85), Vector3(sx * 0.5 + (k - 1) * 0.06, 0.28, 0.5), Vector3(0, -0.2, 1))
	Kit.sphere(root, 0.3, Color(0.35, 0.25, 0.2), Vector3(0, 0.0, 0.0), Vector3(2.0, 0.18, 2.0), 0.0, false)    # 파낸 흙무더기


static func _dragon(root: Node3D) -> void:
	var g := Color(0.45, 0.78, 0.4)
	var belly := Color(0.98, 0.9, 0.55)
	Kit.sphere(root, 0.42, g, Vector3(0, 0.5, -0.04), Vector3(1, 0.95, 1.1))
	Kit.sphere(root, 0.3, belly, Vector3(0, 0.42, 0.22), Vector3(0.9, 1.0, 0.6))
	Kit.sphere(root, 0.3, g, Vector3(0, 0.95, 0.12))
	for sx in [-1.0, 1.0]:
		Kit.eye(root, Vector3(sx * 0.14, 1.0, 0.34), 0.09)
		Kit.spike(root, 0.06, 0.24, Color(1, 0.92, 0.7), Vector3(sx * 0.14, 1.2, 0.1), Vector3(sx * 0.4, 1, -0.2))
		Kit.sphere(root, 0.1, Color(0.35, 0.65, 0.3), Vector3(sx * 0.25, 0.1, 0.12), Vector3(1, 0.6, 1.3))
		_wing(root, Vector3(sx * 0.3, 0.7, -0.22), sx, Vector3(0.7, 0.6, 0.06), Color(0.95, 0.5, 0.45))
	Kit.sphere(root, 0.1, Color(0.9, 0.7, 0.55), Vector3(0, 0.88, 0.42), Vector3(1.4, 0.8, 0.8), 0.0, false)
	for i in 3:    # 등 가시와 꼬리
		Kit.spike(root, 0.07, 0.2, Color(0.95, 0.5, 0.35), Vector3(0, 0.82 - i * 0.18, -0.38 - i * 0.04), Vector3(0, 1, -0.5))
	Kit.sphere(root, 0.14, g, Vector3(0, 0.22, -0.55), Vector3(0.8, 0.8, 1.6))
	Kit.spike(root, 0.1, 0.3, Color(0.95, 0.5, 0.35), Vector3(0, 0.22, -0.88), Vector3(0, 0.1, -1))
	Kit.sphere(root, 0.07, Color(1, 0.6, 0.2), Vector3(0, 0.84, 0.5), Vector3.ONE, 1.0, false)    # 입가의 작은 불씨


static func _phoenix(root: Node3D) -> void:
	var o := Color(1.0, 0.55, 0.18)
	var g := Color(1.0, 0.82, 0.25)
	Kit.sphere(root, 0.4, o, Vector3(0, 0.55, 0), Vector3(1, 1, 1.15), 0.25)
	Kit.sphere(root, 0.26, g, Vector3(0, 0.46, 0.24), Vector3(0.9, 1.0, 0.6), 0.3)
	Kit.sphere(root, 0.27, o, Vector3(0, 1.0, 0.16), Vector3.ONE, 0.25)
	Kit.spike(root, 0.08, 0.2, Color(1, 0.85, 0.3), Vector3(0, 0.96, 0.42), Vector3(0, -0.1, 1))
	for sx in [-1.0, 1.0]:
		Kit.fierce_eye(root, Vector3(sx * 0.12, 1.06, 0.36), 0.07)
		var w := _wing(root, Vector3(sx * 0.3, 0.7, -0.05), sx, Vector3(0.9, 0.55, 0.06), Color(1.0, 0.4, 0.15))
		for k in 3:
			Kit.spike(w, 0.07, 0.3, g, Vector3(sx * (0.3 + k * 0.25), -0.2 - k * 0.04, 0), Vector3(sx * 0.7, -0.6, 0))
	for i in 3:    # 머리 깃과 불꽃 꼬리
		Kit.spike(root, 0.05, 0.28, g, Vector3((i - 1) * 0.1, 1.22, 0.1), Vector3((i - 1) * 0.35, 1, -0.3))
		Kit.spike(root, 0.1, 0.5, Color(1.0, 0.35 + i * 0.15, 0.15), Vector3((i - 1) * 0.12, 0.4 + i * 0.05, -0.38), Vector3((i - 1) * 0.3, 0.2 + i * 0.2, -1))


## 작은 3D 그림 한 칸. known=false 면 어두운 그림자만 보여요 (아직 못 만난 펫)
static func make_view(id: String, size: Vector2, known := true) -> SubViewportContainer:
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
	env.environment.ambient_light_energy = 0.45
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -28, 0)
	sun.light_energy = 0.8
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, 4.4), Vector3(0, 0.55, 0), Vector3.UP)
	var pet := make(id)
	pet.rotation.y = -0.5
	vp.add_child(pet)
	if not known:
		_darken(pet)
	return box


static func _darken(n: Node) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = Kit.matte(Color(0.16, 0.15, 0.2))
	for c in n.get_children():
		_darken(c)
