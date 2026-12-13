extends RefCounted
## 맑은 낮 똥 제국 마을 (로딩 화면과 처음 화면이 같이 써요).
## 2026-12-01 주인님: "로딩화면을 첫화면으로 써줘, 기존 거는 너무 어둡다" → 처음 화면도 이 장면이에요.
## 로딩 화면과 카메라·자리까지 똑같아서, 하얗게 번쩍인 뒤 그림이 그대로 이어져요.

const StageView := preload("res://scripts/view3d/stage_view.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const Prince3D := preload("res://scripts/view3d/prince_3d.gd")
const Dragon3D := preload("res://scripts/view3d/dragon_3d.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")


## 장면을 만들어 parent 맨 뒤(가장 아래 층)에 붙여요. 움직일 것들을 담아 돌려줘요.
static func build(parent: Node) -> Dictionary:
	var view := StageView.new()
	view.name = "View3D"
	view.cam_height = 3.0
	view.cam_z = 11.5
	view.pitch_deg = 8.0
	view.fov_deg = 60.0
	parent.add_child(view)
	parent.move_child(view, 0)
	# 긴 폰은 세로가 길어진 만큼 위아래를 더 보여 줘요 (그림이 커져서 옆이 잘리지 않게)
	var vs := ScreenMode.view_size(parent.get_tree())
	var tall := maxf(1.0, (vs.y / maxf(vs.x, 1.0)) / (1280.0 / 720.0))
	view.setup(Color(0.09, 0.05, 0.16), Color(0.55, 0.16, 0.14), Color(0.35, 0.3, 0.45), Color(1, 0.55, 0.4), 0.55)
	view.camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(30.0)) * tall))
	# 풀밭과 흙길
	Kit.box(view, Vector3(90, 1, 70), Color(0.17, 0.27, 0.15), Vector3(0, -0.5, -20)).material_override = Kit.matte(Color(0.17, 0.27, 0.15))
	Kit.box(view, Vector3(3.4, 0.04, 30), Color(0.4, 0.3, 0.22), Vector3(0, 0.02, -6)).material_override = Kit.matte(Color(0.4, 0.3, 0.22))
	# 멀리 둥근 언덕
	for h in [[-14.0, -26.0, 7.0], [-3.0, -30.0, 9.0], [10.0, -27.0, 8.0], [20.0, -24.0, 6.0]]:
		Kit.sphere(view, h[2], Color(0.12, 0.2, 0.14), Vector3(h[0], -h[2] * 0.45, h[1]), Vector3(1.4, 1.0, 1.0))
	# 해
	Kit.sphere(view, 3.2, Color(1, 0.25, 0.12), Vector3(-8.5, 7.0, -32), Vector3.ONE, 1.4, false)
	# 똥 제국 마을: 똥 모양 지붕 집들
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		var hx := side * (3.6 + (i / 2) * 2.6) + rng.randf_range(-0.4, 0.4)
		var hz := -4.5 - (i / 2) * 3.2
		_poop_house(view, Vector3(hx, 0, hz), rng.randf_range(0.85, 1.2), i)
	# 꽃
	for i in 26:
		var p := Vector3(rng.randf_range(-9, 9), 0.12, rng.randf_range(-3, 5))
		if absf(p.x) < 2.2:
			continue
		var col: Color = [Color(1, 0.45, 0.6), Color(1, 0.9, 0.3), Color(1, 1, 1)][i % 3]
		Kit.sphere(view, 0.14, col, p, Vector3.ONE, 0.3, false)
	# 구름
	var clouds: Array[Node3D] = []
	for c in [[-6.0, 9.5, -18.0], [5.0, 11.0, -22.0], [12.0, 8.0, -20.0], [-13.0, 7.0, -21.0]]:
		var cloud := Node3D.new()
		cloud.position = Vector3(c[0], c[1], c[2])
		view.add_child(cloud)
		for k in 4:
			Kit.sphere(cloud, 1.0 + (k % 2) * 0.4, Color(0.2, 0.17, 0.25), Vector3((k - 1.5) * 1.2, (k % 2) * 0.4, 0), Vector3(1, 0.8, 0.8), 0.4)
		clouds.append(cloud)
	# 하늘의 똥 드래곤 (보라색, 가시 머리)
	var dragon := Dragon3D.new()
	dragon.position = Vector3(3.0, 1.0, -6.0)
	dragon.scale = Vector3.ONE * 1.3
	view.add_child(dragon)
	dragon.facing = 1.0
	dragon.rotation.y = -2.4
	dragon.wings_up = true
	dragon.mouth_open = 0.9
	dragon.head_target = Vector3(1.7, 2.6, 0.3)
	for c in dragon.get_children():
		if c is MeshInstance3D:
			c.visible = false    # 하늘에 떠 있으니 발밑 그림자는 숨겨요
	# 앞의 똥 왕자
	var prince := Prince3D.new()
	prince.position = Vector3(-1.8, 0.0, -4.0)    # 버튼 네 개에 가리지 않게 뒤로 (2026-12-13 "똥왕자 안보인다")
	prince.scale = Vector3.ONE * 1.25
	prince.cheer = false
	view.add_child(prince)
	prince.facing = 1.0
	return {"view": view, "dragon": dragon, "prince": prince, "clouds": clouds}


## 매 프레임 움직임 (t = 지금까지 지난 시간)
static var _flash := 0.0
static var _next_flash := 2.0


static func animate(s: Dictionary, t: float, delta: float) -> void:
	if s.is_empty():
		return
	var dragon: Node3D = s.dragon
	# 번개: 가끔 번쩍
	var v: Node = s.view
	_flash = maxf(0.0, _flash - delta * 3.0)
	_next_flash -= delta
	if _next_flash <= 0.0:
		_flash = 1.0
		_next_flash = randf_range(2.5, 6.0)
	if v.get("env") != null:
		v.env.ambient_light_energy = 0.45 + _flash * 2.2 * (0.6 + 0.4 * sin(t * 60.0))
	dragon.position = Vector3(3.0 + sin(t * 0.7) * 1.0, 1.0 + sin(t * 1.8) * 0.3, -6.0)
	dragon.rotation.y = -2.4 + sin(t * 0.7) * 0.25
	var prince: Node3D = s.prince
	prince.position.y = absf(sin(t * 3.2)) * 0.35
	var clouds: Array = s.clouds
	for i in clouds.size():
		clouds[i].position.x += delta * (0.35 + i * 0.1)
		if clouds[i].position.x > 18.0:
			clouds[i].position.x = -18.0


## 똥 모양 지붕 집 하나
static func _poop_house(parent: Node3D, at: Vector3, s: float, i: int) -> void:
	var house := Node3D.new()
	house.position = at
	house.scale = Vector3.ONE * s
	parent.add_child(house)
	var wall: Color = [Color(1, 0.93, 0.8), Color(1, 0.85, 0.75), Color(0.95, 0.9, 0.98)][i % 3]
	Kit.box(house, Vector3(1.6, 1.2, 1.4), wall, Vector3(0, 0.6, 0))
	Kit.box(house, Vector3(0.45, 0.7, 0.05), Color(0.55, 0.32, 0.16), Vector3(0, 0.35, 0.71))
	Kit.box(house, Vector3(0.35, 0.35, 0.05), Color(0.55, 0.8, 1.0), Vector3(0.5, 0.8, 0.71), 0.3, false)
	# 지붕: 세 겹 똥
	var brown := Color(0.6, 0.35, 0.15)
	Kit.sphere(house, 0.95, brown, Vector3(0, 1.45, 0), Vector3(1.0, 0.5, 0.9))
	Kit.sphere(house, 0.68, brown, Vector3(0, 1.88, 0), Vector3(1.0, 0.55, 0.9))
	Kit.sphere(house, 0.42, brown, Vector3(0, 2.22, 0), Vector3(1.0, 0.6, 0.9))
	Kit.spike(house, 0.16, 0.4, brown, Vector3(0.05, 2.42, 0), Vector3(0.3, 1, 0))
