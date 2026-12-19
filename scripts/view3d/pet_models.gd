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


## 변기 펫 공통 몸: 받침 + 변기통 + 물 + 물탱크 + 손잡이 + 얼굴. 옵션으로 색·뚜껑·장식을 바꿔요 (2026-12-19 오빠 "변기로 만들어 펫")
static func _toilet(root: Node3D, body: Color, seat: Color, water := Color(0.45, 0.78, 1.0), lid := false, tank_col := Color(0, 0, 0, 0)) -> void:
	var tc: Color = body if tank_col.a == 0.0 else tank_col
	Kit.cylinder(root, 0.3, 0.36, 0.42, body, Vector3(0, 0.21, 0.05))    # 받침
	Kit.sphere(root, 0.4, body, Vector3(0, 0.5, 0.12), Vector3(1, 0.62, 1.15))    # 변기통
	if lid:
		Kit.sphere(root, 0.4, seat, Vector3(0, 0.62, 0.12), Vector3(1.0, 0.32, 1.15))    # 닫은 뚜껑
	else:
		Kit.torus(root, 0.2, 0.42, seat, Vector3(0, 0.66, 0.14), 0.0)    # 변기 시트
		Kit.sphere(root, 0.27, water, Vector3(0, 0.64, 0.14), Vector3(1, 0.1, 1.05), 0.2, false)    # 물
	Kit.box(root, Vector3(0.62, 0.55, 0.24), tc, Vector3(0, 0.78, -0.32))    # 물탱크
	Kit.box(root, Vector3(0.66, 0.08, 0.28), seat, Vector3(0, 1.08, -0.32))    # 탱크 뚜껑
	Kit.sphere(root, 0.07, Color(0.85, 0.85, 0.9), Vector3(0.22, 1.16, -0.2), Vector3.ONE, 0.2)    # 물 내리는 단추
	for sx in [-1.0, 1.0]:
		Kit.eye(root, Vector3(sx * 0.15, 0.28, 0.36), 0.1)
		Kit.blush(root, Vector3(sx * 0.27, 0.19, 0.34), 0.05)
	Kit.sphere(root, 0.04, Color(0.8, 0.25, 0.3), Vector3(0, 0.17, 0.4), Vector3(1.8, 0.7, 0.5), 0.0, false)


static func _fly(root: Node3D) -> void:    # 꼬마 변기: 하얀 기본 변기에 작은 날개
	_toilet(root, Color(0.97, 0.97, 1.0), Color(0.9, 0.93, 1.0))
	for sx in [-1.0, 1.0]:
		_wing(root, Vector3(sx * 0.3, 0.9, -0.4), sx, Vector3(0.6, 0.05, 0.4), Color(0.85, 0.95, 1.0))


static func _snail(root: Node3D) -> void:    # 뚜껑 변기: 뚜껑을 꼭 닫은 단단한 변기
	_toilet(root, Color(0.82, 0.88, 0.95), Color(0.6, 0.7, 0.85), Color(0.45, 0.78, 1.0), true)
	Kit.torus(root, 0.04, 0.12, Color(0.6, 0.7, 0.85), Vector3(0, 0.8, 0.12), 0.0)
	for sx in [-1.0, 1.0]:
		Kit.sphere(root, 0.06, Color(0.55, 0.6, 0.7), Vector3(sx * 0.3, 0.68, -0.05), Vector3.ONE, 0.0)    # 리벳


static func _worm(root: Node3D) -> void:    # 물방울 변기: 맑은 물이 철철 넘치는 변기
	_toilet(root, Color(0.9, 0.98, 1.0), Color(0.55, 0.85, 1.0), Color(0.35, 0.8, 1.0), false, Color(0.7, 0.92, 1.0))
	for i in 3:
		Kit.sphere(root, 0.07, Color(0.5, 0.85, 1.0, 0.8), Vector3(-0.2 + i * 0.2, 1.0 + (i % 2) * 0.12, 0.3), Vector3(0.8, 1.2, 0.8), 0.3, false)


static func _bee(root: Node3D) -> void:    # 꿀 변기: 노랑·검정 줄무늬, 더듬이와 날개
	_toilet(root, Color(1.0, 0.85, 0.25), Color(0.2, 0.15, 0.1), Color(1.0, 0.7, 0.15))
	for i in 2:
		Kit.torus(root, 0.34, 0.39, Color(0.2, 0.15, 0.1), Vector3(0, 0.1 + i * 0.16, 0.05), 0.0)
	for sx in [-1.0, 1.0]:
		Kit.cylinder(root, 0.02, 0.02, 0.26, Color(0.2, 0.15, 0.1), Vector3(sx * 0.12, 1.3, -0.3)).rotation.z = -sx * 0.3
		Kit.sphere(root, 0.05, Color(0.2, 0.15, 0.1), Vector3(sx * 0.2, 1.43, -0.3))
		_wing(root, Vector3(sx * 0.32, 0.95, -0.45), sx, Vector3(0.6, 0.05, 0.38), Color(0.85, 0.95, 1.0))


static func _chick(root: Node3D) -> void:    # 보물 변기: 분홍 변기 안에 반짝이는 똥전
	_toilet(root, Color(1.0, 0.78, 0.85), Color(1.0, 0.6, 0.72), Color(1.0, 0.85, 0.3))
	Kit.cylinder(root, 0.12, 0.12, 0.05, Color(1.0, 0.82, 0.2), Vector3(0, 0.72, 0.14), 0.5)
	for sx in [-1.0, 1.0]:
		Kit.cylinder(root, 0.07, 0.07, 0.04, Color(1.0, 0.82, 0.2), Vector3(sx * 0.14, 0.7, 0.28), 0.5)
	Kit.sphere(root, 0.09, Color(1, 0.4, 0.55), Vector3(0, 1.22, -0.32), Vector3(1.4, 0.8, 0.6))    # 탱크 위 리본


static func _mole(root: Node3D) -> void:    # 똑똑 변기: 파란 변기, 동그란 안경
	_toilet(root, Color(0.6, 0.78, 1.0), Color(0.35, 0.55, 0.9), Color(0.4, 0.85, 0.9))
	for sx in [-1.0, 1.0]:
		var r := Kit.torus(root, 0.07, 0.14, Color(0.2, 0.2, 0.3), Vector3(sx * 0.15, 0.28, 0.4), 0.0)
		r.rotation.x = PI / 2.0
	Kit.cylinder(root, 0.02, 0.02, 0.1, Color(0.2, 0.2, 0.3), Vector3(0, 0.3, 0.42)).rotation.z = PI / 2.0
	Kit.box(root, Vector3(0.5, 0.06, 0.4), Color(0.15, 0.15, 0.25), Vector3(0, 1.16, -0.32))    # 졸업모자 판
	Kit.sphere(root, 0.06, Color(1, 0.85, 0.2), Vector3(0.22, 1.12, -0.12), Vector3.ONE, 0.4)


static func _dragon(root: Node3D) -> void:    # 용 변기: 초록 변기에 뿔·날개·꼬리
	_toilet(root, Color(0.5, 0.82, 0.45), Color(0.38, 0.68, 0.35), Color(0.55, 0.9, 0.5))
	for sx in [-1.0, 1.0]:
		Kit.spike(root, 0.07, 0.3, Color(1, 0.92, 0.7), Vector3(sx * 0.2, 1.18, -0.3), Vector3(sx * 0.4, 1, -0.2))
		_wing(root, Vector3(sx * 0.32, 0.8, -0.45), sx, Vector3(0.75, 0.6, 0.06), Color(0.95, 0.5, 0.45))
	for i in 3:
		Kit.spike(root, 0.07, 0.2, Color(0.95, 0.5, 0.35), Vector3(0, 1.1 - i * 0.2, -0.46), Vector3(0, 1, -0.5))
	Kit.spike(root, 0.1, 0.4, Color(0.4, 0.7, 0.35), Vector3(0, 0.25, -0.5), Vector3(0, 0.1, -1))
	Kit.sphere(root, 0.07, Color(1, 0.6, 0.2), Vector3(0, 0.2, 0.52), Vector3.ONE, 1.0, false)    # 입가 불씨


static func _phoenix(root: Node3D) -> void:    # 황금 불꽃 변기: 번쩍이는 금빛 변기에 불꽃 날개와 꼬리
	_toilet(root, Color(1.0, 0.82, 0.25), Color(1.0, 0.6, 0.18), Color(1.0, 0.5, 0.15), false, Color(1.0, 0.72, 0.2))
	for sx in [-1.0, 1.0]:
		var w := _wing(root, Vector3(sx * 0.34, 0.85, -0.4), sx, Vector3(0.9, 0.55, 0.06), Color(1.0, 0.4, 0.15))
		for k in 3:
			Kit.spike(w, 0.07, 0.3, Color(1.0, 0.82, 0.25), Vector3(sx * (0.3 + k * 0.25), -0.2 - k * 0.04, 0), Vector3(sx * 0.7, -0.6, 0))
	for i in 3:
		Kit.spike(root, 0.05, 0.28, Color(1.0, 0.82, 0.25), Vector3((i - 1) * 0.12, 1.2, -0.32), Vector3((i - 1) * 0.35, 1, -0.3))
		Kit.spike(root, 0.1, 0.5, Color(1.0, 0.35 + i * 0.15, 0.15), Vector3((i - 1) * 0.14, 0.4 + i * 0.05, -0.5), Vector3((i - 1) * 0.3, 0.2 + i * 0.2, -1))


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
	cam.look_at_from_position(Vector3(0, 2.2, 4.0), Vector3(0, 0.55, 0), Vector3.UP)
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
