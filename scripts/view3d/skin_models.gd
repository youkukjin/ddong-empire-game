extends RefCounted
## 스킨 3D 그림 (2026-12-13 수집 6/6): 장식 모양을 영웅 머리(top)에 붙이는 함수와, 수집 화면용 작은 3D 미리보기.
const Kit := preload("res://scripts/view3d/kit3d.gd")


## 장식 붙이기. s = 몸 크기, top = 머리 꼭대기 높이, face_y = 눈 높이
static func deco(parent: Node3D, shape: String, s: float, top: float, face_y: float) -> void:
	match shape:
		"stars":    # 머리 둘레에 떠 있는 금빛 별 3개
			for i in 3:
				var a := TAU * i / 3.0 + 0.4
				var star := Node3D.new()
				star.position = Vector3(cos(a) * 0.62 * s, top - 0.1 * s + (i % 2) * 0.25 * s, sin(a) * 0.62 * s)
				parent.add_child(star)
				for k in 4:
					var b := PI / 2.0 * k
					Kit.spike(star, 0.07 * s, 0.22 * s, Color(1, 0.88, 0.3), Vector3.ZERO, Vector3(cos(b), sin(b), 0.0))
				Kit.sphere(star, 0.07 * s, Color(1, 0.95, 0.6), Vector3.ZERO, Vector3.ONE, 0.9, false)
		"hearts":    # 볼 옆에 분홍 하트 두 개
			for sx in [-1.0, 1.0]:
				var c := Vector3(sx * 0.62 * s, face_y + 0.28 * s, 0.1 * s)
				Kit.sphere(parent, 0.09 * s, Color(1, 0.4, 0.55), c + Vector3(-0.05 * s, 0.04 * s, 0), Vector3.ONE, 0.5)
				Kit.sphere(parent, 0.09 * s, Color(1, 0.4, 0.55), c + Vector3(0.05 * s, 0.04 * s, 0), Vector3.ONE, 0.5)
				Kit.spike(parent, 0.1 * s, 0.17 * s, Color(1, 0.4, 0.55), c + Vector3(0, -0.02 * s, 0), Vector3.DOWN)
		"flower":    # 머리 옆 꽃핀
			var c := Vector3(0.28 * s, top - 0.02 * s, 0.1 * s)
			for k in 5:
				var a := TAU * k / 5.0
				Kit.sphere(parent, 0.1 * s, Color(1, 0.6, 0.75), c + Vector3(cos(a) * 0.12 * s, sin(a) * 0.12 * s, 0.05 * s), Vector3(1, 1, 0.5))
			Kit.sphere(parent, 0.07 * s, Color(1, 0.9, 0.3), c + Vector3(0, 0, 0.1 * s), Vector3.ONE, 0.6)
		"ribbon":    # 머리 위 빨간 리본
			var c := Vector3(0, top + 0.08 * s, 0.05 * s)
			for sx in [-1.0, 1.0]:
				Kit.sphere(parent, 0.14 * s, Color(0.9, 0.2, 0.3), c + Vector3(sx * 0.14 * s, 0, 0), Vector3(1.3, 0.8, 0.6))
			Kit.sphere(parent, 0.07 * s, Color(1, 0.4, 0.5), c, Vector3.ONE, 0.4)
		"halo":    # 머리 위에 뜬 천사 고리
			var t := Kit.torus(parent, 0.2 * s, 0.32 * s, Color(1, 0.88, 0.3), Vector3(0, top + 0.32 * s, 0), 1.0)
			t.rotation.x = 0.15
		"wings":    # 등 뒤 작은 하얀 날개
			for sx in [-1.0, 1.0]:
				var w := Kit.sphere(parent, 0.22 * s, Color(1, 1, 1), Vector3(sx * 0.5 * s, face_y - 0.1 * s, -0.5 * s), Vector3(0.6, 1.3, 0.35), 0.3)
				w.rotation.z = sx * 0.4


## 수집 화면용 작은 3D 미리보기: 작은 똥 한 마리에 이 스킨을 입혀요
static func make_view(skin: Dictionary, size: Vector2, known := true) -> SubViewportContainer:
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
	cam.look_at_from_position(Vector3(0, 1.0, 4.6), Vector3(0, 0.55, 0), Vector3.UP)
	var root := Node3D.new()
	root.rotation.y = -0.4
	vp.add_child(root)
	var dark := Color(0.16, 0.15, 0.2)
	var base := Color(0.62, 0.4, 0.2)
	var cols: Array = []
	if String(skin.kind) == "color":
		base = skin.col
		cols = skin.get("cols", [])
	if not known:
		base = dark
		cols = []
	var s := 0.85
	var tiers := [[0.0, 0.85, 0.58], [0.56, 0.66, 0.62], [1.0, 0.45, 0.66]]
	for i in tiers.size():
		var t: Array = tiers[i]
		var c: Color = cols[i] if cols.size() > i else base
		Kit.sphere(root, t[1] * s, c, Vector3(0, (0.42 + t[0]) * s, 0), Vector3(1, t[2], 0.92))
	var top := (0.42 + 1.0) * s + 0.3 * s
	Kit.sphere(root, 0.18 * s, cols[2] if cols.size() > 2 else base, Vector3(0.05, top, 0), Vector3(1, 1.1, 1))
	if known:
		for sx in [-1.0, 1.0]:
			Kit.eye(root, Vector3(sx * 0.2, (0.42 + 0.56) * s + 0.05, 0.55 * s), 0.15 * s)
		if String(skin.kind) == "deco":
			deco(root, String(skin.shape), s, top, (0.42 + 0.56) * s + 0.05)
	return box
