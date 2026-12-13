extends RefCounted
## 스티커 3D 모양 (2026-12-13 수집 5/6): 둥근 스티커(흰 테두리 + 무대 색 바탕 + 무늬). 어려움=불꽃 가시, 지옥=보라 가시.
## 못 얻은 스티커는 그림자. n: 0 클리어(왕관), 1 사냥꾼(칼 엑스), 2 보스 사냥(별)
const Kit := preload("res://scripts/view3d/kit3d.gd")


static func make_view(n: int, col: Color, lv: int, size: Vector2, known := true) -> SubViewportContainer:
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
	cam.look_at_from_position(Vector3(0, 0, 4.6), Vector3.ZERO, Vector3.UP)
	var m := Node3D.new()
	m.rotation = Vector3(-0.1, -0.3, 0.1)
	vp.add_child(m)
	build(m, n, col, lv, known)
	return box


static func build(p: Node3D, n: int, col: Color, lv: int, known := true) -> void:
	var dark := Color(0.17, 0.16, 0.21)
	var edge: Color = [Color(1, 1, 1), Color(1.0, 0.45, 0.2), Color(0.65, 0.3, 0.95)][lv]
	if not known:
		edge = dark.lightened(0.1)
	var base := col if known else dark
	var white := Color(1, 1, 1) if known else dark.lightened(0.1)
	var rim := Kit.cylinder(p, 0.85, 0.85, 0.1, edge, Vector3.ZERO)
	rim.rotation.x = PI / 2
	Kit.sphere(p, 0.7, base, Vector3(0, 0, 0.05), Vector3(1, 1, 0.3))
	if lv > 0 and known:    # 어려움·지옥: 가장자리 가시 8개
		for i in 8:
			var a := TAU * i / 8.0
			Kit.spike(p, 0.09, 0.25, edge, Vector3(cos(a) * 0.86, sin(a) * 0.86, 0.0), Vector3(cos(a), sin(a), 0.0))
	var em := Node3D.new()
	em.position = Vector3(0, 0, 0.2)
	em.scale = Vector3.ONE * 1.1
	p.add_child(em)
	match n:
		0:    # 왕관
			Kit.cylinder(em, 0.34, 0.3, 0.26, white, Vector3(0, -0.12, 0)).rotation.x = 0.0
			for i in 3:
				Kit.spike(em, 0.09, 0.32, white, Vector3((i - 1) * 0.24, 0.05, 0), Vector3.UP)
		1:    # 엑스 칼
			for s in [-1.0, 1.0]:
				Kit.box(em, Vector3(0.1, 0.9, 0.06), white, Vector3.ZERO).rotation.z = s * 0.7
		_:    # 별
			for i in 5:
				var a := TAU * i / 5.0 + PI / 2.0
				Kit.spike(em, 0.1, 0.36, white, Vector3(cos(a) * 0.1, sin(a) * 0.1, 0), Vector3(cos(a), sin(a), 0.0))
			Kit.sphere(em, 0.14, white, Vector3.ZERO, Vector3(1, 1, 0.5))
