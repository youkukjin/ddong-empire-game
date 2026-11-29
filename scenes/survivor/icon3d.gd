extends RefCounted
## 스킬 그림을 3D 모형으로 (2026-11-28 사용자: "그림체를 3D로").
## 게임 속 인물과 같은 크레용 3D(테두리 선 있는 툰) 모형을 작은 화면에 띄워 빙글 돌려요.
##   var v := Icon3D.make_view("sword", Vector2(150, 150))   # SubViewportContainer
## 모형은 반지름 1 정도 안에 들어가게 만들어요.

const Kit := preload("res://scripts/view3d/kit3d.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")

const POOP := Color(0.56, 0.33, 0.15)
const GOLD := Color(0.9, 0.68, 0.2)
const STEEL := Color(0.78, 0.8, 0.86)
const WOOD := Color(0.5, 0.32, 0.18)


## 3D 그림 한 칸 (투명 바탕). spin: 빙글 도는 빠르기
static func make_view(id: String, size: Vector2, spin := 0.6) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size = size
	box.custom_minimum_size = size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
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
	sun.light_energy = 1.0
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, 3.9), Vector3(0, 0, 0), Vector3.UP)
	var pivot := Spinner.new()
	pivot.speed = spin
	vp.add_child(pivot)
	build(pivot, id)
	var hid := hero_of(id)
	if hid != "":
		pivot.scale = Vector3.ONE * 0.8    # 배지 안에 쏙 들어가게
		_badge(vp, hid)
	return box


## 이 스킬을 가진 캐릭터 (캐릭터 전용 스킬만, 겹치지 않아요)
static func hero_of(id: String) -> String:
	for hid in Rules.HERO_KITS:
		if Rules.HERO_KITS[hid].has(id):
			return String(hid)
	return ""


## 캐릭터 전용 스킬 뒤의 둥근 배지 (2026-11-29 사용자: "케릭마다 특별한 스킬, 다른 케릭과 다르게, 고유 특성 확실히").
## 똥마다 바탕색과 둘레 장식이 달라요: 쪼꼬미 새싹·장난감 구슬, 쌩쌩이 땀방울 셋·바람 줄,
## 뿌웅이 방귀 뭉게, 꽁꽁이 얼음 가시, 우직돌 돌덩이·이끼, 금똥왕 금테와 왕관.
static func _badge(vp: Node, hid: String) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0, -0.12, -0.85)
	holder.rotation.x = -0.24    # 카메라 쪽으로 살짝 들어요
	vp.add_child(holder)
	var bg := Color(1, 0.86, 0.45)
	var rim := Color(0.95, 0.55, 0.6)
	match hid:
		"runny":
			bg = Color(1, 0.78, 0.35)
			rim = Color(0.35, 0.65, 1.0)
		"gassy":
			bg = Color(0.62, 0.78, 0.35)
			rim = Color(0.35, 0.5, 0.18)
		"icy":
			bg = Color(0.7, 0.9, 1.0)
			rim = Color(0.95, 1.0, 1.0)
		"rock":
			bg = Color(0.62, 0.6, 0.58)
			rim = Color(0.38, 0.36, 0.35)
		"prince":
			bg = Color(0.5, 0.28, 0.65)
			rim = Color(1.0, 0.78, 0.2)
	var disc := Kit.cylinder(holder, 1.0, 1.0, 0.08, bg, Vector3.ZERO, 0.0, false)
	disc.rotation.x = PI / 2.0
	var ring := Kit.torus(holder, 0.92, 1.04, rim, Vector3(0, 0, 0.03), 0.3 if hid == "prince" else 0.0)
	ring.rotation.x = PI / 2.0
	match hid:
		"kid":
			# 새싹 한 쌍 + 장난감 구슬 셋
			Kit.cylinder(holder, 0.03, 0.03, 0.22, Color(0.3, 0.6, 0.25), Vector3(0, 1.08, 0.08))
			for sx in [-1.0, 1.0]:
				var leaf := Kit.sphere(holder, 0.11, Color(0.4, 0.78, 0.3), Vector3(sx * 0.11, 1.2, 0.08), Vector3(1.4, 0.45, 0.8))
				leaf.rotation.z = sx * 0.45
			for k in 3:
				var a := PI * 1.15 + k * 0.32
				var cols := [Color(0.95, 0.3, 0.3), Color(0.3, 0.6, 1.0), Color(0.35, 0.8, 0.35)]
				Kit.sphere(holder, 0.1, cols[k], Vector3(cos(a), sin(a), 0.1) * 0.98)
		"runny":
			# 이마에 맺힌 듯 땀방울 셋 + 쌩 바람 줄 셋
			for d in [Vector3(0.62, 0.78, 0.12), Vector3(0.82, 0.55, 0.12), Vector3(0.95, 0.28, 0.12)]:
				Kit.sphere(holder, 0.1, Color(0.6, 0.88, 1.0), d, Vector3(0.75, 1.3, 0.75), 0.4)
			for k in 3:
				Kit.box(holder, Vector3(0.36 - k * 0.07, 0.05, 0.04), Color(1, 1, 1), Vector3(-0.95 + k * 0.04, -0.2 + k * 0.2, 0.12))
		"gassy":
			# 둘레에 방귀 뭉게 다섯
			for k in 5:
				var a := PI * 0.1 + k * 0.42
				Kit.sphere(holder, 0.15 + (k % 2) * 0.04, Color(0.55, 0.85, 0.3), Vector3(cos(a), -sin(a), 0.08) * 0.98)
		"icy":
			# 바깥으로 뾰족한 얼음 가시 여덟
			for k in 8:
				var a := TAU * k / 8.0
				var dir := Vector3(cos(a), sin(a), 0)
				Kit.spike(holder, 0.06, 0.22, Color(0.88, 0.98, 1.0), dir * 1.0, dir)
		"rock":
			# 울퉁불퉁 돌덩이 테두리 + 이끼
			for k in 7:
				var a := TAU * k / 7.0 + 0.2
				var b := Kit.box(holder, Vector3(0.2, 0.17, 0.12), Color(0.45, 0.43, 0.42), Vector3(cos(a), sin(a), 0.06) * 1.0)
				b.rotation.z = a
			Kit.sphere(holder, 0.22, Color(0.35, 0.55, 0.22), Vector3(0, 1.0, 0.06), Vector3(1.4, 0.45, 0.6))
		"prince":
			# 위에 금왕관 (보석 셋)
			Kit.cylinder(holder, 0.26, 0.22, 0.16, Color(1, 0.78, 0.2), Vector3(0, 1.08, 0.08), 0.6)
			for k in 3:
				var x := -0.17 + k * 0.17
				Kit.spike(holder, 0.06, 0.16, Color(1, 0.78, 0.2), Vector3(x, 1.18, 0.08), Vector3.UP)
				Kit.sphere(holder, 0.04, [Color(0.9, 0.1, 0.2), Color(0.2, 0.5, 1.0), Color(0.2, 0.8, 0.3)][k], Vector3(x, 1.08, 0.2), Vector3.ONE, 1.0, false)


class Spinner extends Node3D:
	var speed := 0.6
	var t := 0.0
	func _process(delta: float) -> void:
		t += delta
		rotation.y = sin(t * speed) * 0.7
		position.y = sin(t * 2.0) * 0.05


static func _poop(p: Node3D, s: float, col: Color, pos := Vector3.ZERO) -> void:
	for t in [[0.0, 0.62, 0.62], [0.42, 0.46, 0.66], [0.75, 0.3, 0.72]]:
		Kit.sphere(p, t[1] * s, col, pos + Vector3(0, t[0] * s, 0), Vector3(1, t[2], 1))
	Kit.spike(p, 0.1 * s, 0.25 * s, col, pos + Vector3(0, 0.9 * s, 0), Vector3(0.4, 1, 0))


static func build(p: Node3D, id: String) -> void:
	match id:
		"sword":
			var n := Node3D.new()
			n.rotation.z = -0.75
			p.add_child(n)
			Kit.box(n, Vector3(0.2, 1.3, 0.06), STEEL, Vector3(0, 0.35, 0), 0.1)
			Kit.spike(n, 0.1, 0.25, STEEL, Vector3(0, 1.0, 0), Vector3.UP)
			Kit.box(n, Vector3(0.6, 0.1, 0.14), GOLD, Vector3(0, -0.32, 0))
			Kit.cylinder(n, 0.07, 0.07, 0.4, WOOD, Vector3(0, -0.57, 0))
			Kit.sphere(n, 0.1, GOLD, Vector3(0, -0.8, 0))
		"chain":
			Kit.sphere(p, 0.45, Color(0.45, 0.6, 0.4), Vector3(0.25, 0.25, 0))
			for i in 8:
				var d := Vector3(cos(i * 0.785), sin(i * 0.785), 0.3 * (i % 2 * 2 - 1)).normalized()
				Kit.spike(p, 0.08, 0.28, STEEL, Vector3(0.25, 0.25, 0) + d * 0.4, d)
			for i in 3:
				Kit.torus(p, 0.06, 0.12, STEEL, Vector3(-0.3 - i * 0.2, -0.25 - i * 0.18, 0)).rotation.x = PI / 2 * (i % 2)
			Kit.cylinder(p, 0.08, 0.08, 0.35, WOOD, Vector3(-0.95, -0.8, 0)).rotation.z = 0.7
		"fist":
			Kit.sphere(p, 0.55, Color(0.85, 0.3, 0.25), Vector3(0, 0.1, 0), Vector3(1.1, 0.95, 0.9))
			for i in 4:
				Kit.sphere(p, 0.17, Color(0.9, 0.35, 0.28), Vector3(-0.36 + i * 0.24, 0.5, 0.3))
			Kit.capsule(p, 0.14, 0.45, Color(0.9, 0.35, 0.28), Vector3(-0.55, 0.05, 0.3)).rotation.z = 0.5
			Kit.cylinder(p, 0.38, 0.42, 0.35, Color(0.95, 0.92, 0.85), Vector3(0, -0.6, 0))
		"bomb":
			_poop(p, 0.8, Color(0.3, 0.2, 0.12), Vector3(0, -0.5, 0))
			Kit.cylinder(p, 0.04, 0.04, 0.35, Color(0.85, 0.8, 0.6), Vector3(0.15, 0.45, 0)).rotation.z = -0.4
			Kit.sphere(p, 0.13, Color(1, 0.6, 0.15), Vector3(0.25, 0.68, 0), Vector3.ONE, 2.5, false)
		"flies":
			for k in 3:
				var c := Vector3(-0.5 + k * 0.5, 0.25 - (k % 2) * 0.45, 0)
				Kit.sphere(p, 0.2, Color(0.2, 0.32, 0.2), c, Vector3(1.3, 1, 1))
				Kit.sphere(p, 0.12, Color(0.75, 0.15, 0.1), c + Vector3(0.22, 0.04, 0.05))
				for sx in [-1.0, 1.0]:
					Kit.sphere(p, 0.18, Color(0.92, 0.96, 1.0), c + Vector3(-0.05, 0.2, sx * 0.12), Vector3(1.2, 0.3, 0.8), 0.3)
		"beam":
			Kit.cylinder(p, 0.06, 0.08, 1.2, WOOD, Vector3(-0.2, -0.35, 0)).rotation.z = 0.35
			Kit.spike(p, 0.26, 0.55, Color(0.6, 0.3, 0.9), Vector3(0.05, 0.35, 0), Vector3.UP)
			Kit.spike(p, 0.26, 0.3, Color(0.5, 0.22, 0.8), Vector3(0.05, 0.36, 0), Vector3.DOWN)
			Kit.sphere(p, 0.09, Color(1, 0.9, 1), Vector3(0.0, 0.5, 0.18), Vector3.ONE, 1.2, false)
			Kit.torus(p, 0.3, 0.38, GOLD, Vector3(0.05, 0.1, 0)).rotation.x = PI / 2
		"boomerang":
			for sx in [-1.0, 1.0]:
				var arm := Kit.box(p, Vector3(0.95, 0.22, 0.12), Color(0.65, 0.42, 0.2), Vector3(sx * 0.35, 0.1, 0))
				arm.rotation.z = sx * -0.55
				Kit.box(p, Vector3(0.5, 0.06, 0.13), Color(1, 0.82, 0.3), Vector3(sx * 0.45, 0.04, 0.01)).rotation.z = sx * -0.55
		"cloud":
			for t in [[0, 0, 0.45], [-0.5, -0.1, 0.33], [0.5, -0.1, 0.35], [-0.25, 0.32, 0.32], [0.3, 0.3, 0.3]]:
				Kit.sphere(p, t[2], Color(0.6, 0.76, 0.32), Vector3(t[0], t[1], 0))
		"lightning":
			for t in [[0.5, 0.45, 0.42], [0.0, -0.4, 0.28], [-0.5, 0.45, 0.25]]:
				Kit.sphere(p, t[2], Color(0.55, 0.55, 0.62), Vector3(t[0] * 0.7, 0.55, -0.1))
			var pts := [Vector3(0.15, 0.4, 0.2), Vector3(-0.3, -0.1, 0.2), Vector3(0.25, -0.2, 0.2), Vector3(-0.2, -0.95, 0.2)]
			for i in 3:
				var seg := Kit.box(p, Vector3(0.24, 0.24, 0.1), Color(1, 0.85, 0.2), Vector3.ZERO, 0.8)
				Kit.stretch_between(seg, pts[i], pts[i + 1])
		"thorns":
			_poop(p, 0.75, Color(0.45, 0.5, 0.35), Vector3(0, -0.5, 0))
			for i in 10:
				var d := Vector3(cos(i * 1.3), 0.3 + (i % 3) * 0.3, sin(i * 1.3)).normalized()
				Kit.spike(p, 0.07, 0.3, Color(0.85, 0.85, 0.75), Vector3(0, -0.1, 0) + d * 0.45, d)
		"puddle":
			Kit.cylinder(p, 0.85, 0.9, 0.1, Color(0.42, 0.26, 0.12), Vector3(0, -0.4, 0))
			for t in [[-0.3, 0.12], [0.25, 0.18], [0.05, 0.1]]:
				Kit.sphere(p, t[1], Color(0.6, 0.42, 0.2), Vector3(t[0], -0.25, 0.2))
			_poop(p, 0.45, POOP, Vector3(0, -0.3, -0.3))
		"ice":
			_poop(p, 0.75, Color(0.65, 0.88, 1.0), Vector3(0, -0.55, 0))
			for i in 5:
				var d := Vector3(cos(i * 1.26), 0.9, sin(i * 1.26)).normalized()
				Kit.spike(p, 0.09, 0.45, Color(0.85, 0.97, 1.0), Vector3(0, 0.0, 0) + d * 0.35, d)
		"power":
			Kit.sphere(p, 0.42, Color(0.85, 0.2, 0.2), Vector3(0, -0.3, 0), Vector3.ONE, 0.6)
			Kit.cylinder(p, 0.13, 0.16, 0.35, Color(0.9, 0.9, 0.95), Vector3(0, 0.2, 0))
			Kit.cylinder(p, 0.15, 0.15, 0.14, WOOD, Vector3(0, 0.43, 0))
		"swift":
			Kit.box(p, Vector3(0.8, 0.3, 0.4), Color(0.3, 0.55, 0.85), Vector3(0, -0.3, 0))
			Kit.sphere(p, 0.22, Color(0.3, 0.55, 0.85), Vector3(0.35, -0.25, 0), Vector3(1.2, 0.8, 1))
			Kit.box(p, Vector3(0.85, 0.08, 0.42), Color(0.95, 0.95, 0.9), Vector3(0, -0.48, 0))
			for k in 3:
				Kit.box(p, Vector3(0.5 - k * 0.1, 0.12, 0.04), Color(1, 1, 1), Vector3(-0.45, 0.05 + k * 0.16, 0.2)).rotation.z = 0.5
		"heart":
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.38, Color(0.9, 0.22, 0.3), Vector3(sx * 0.27, 0.2, 0))
			var tip := Kit.spike(p, 0.5, 0.75, Color(0.9, 0.22, 0.3), Vector3(0, 0.12, 0), Vector3.DOWN)
			tip.scale.z = 0.75
		"magnet":
			for sx in [-1.0, 1.0]:
				Kit.box(p, Vector3(0.28, 0.7, 0.28), Color(0.85, 0.2, 0.2), Vector3(sx * 0.35, 0.05, 0))
				Kit.box(p, Vector3(0.29, 0.22, 0.29), STEEL, Vector3(sx * 0.35, -0.42, 0))
			Kit.box(p, Vector3(0.98, 0.28, 0.28), Color(0.85, 0.2, 0.2), Vector3(0, 0.5, 0))
		"dumbbell":
			Kit.cylinder(p, 0.06, 0.06, 1.5, STEEL, Vector3.ZERO).rotation.z = PI / 2
			for sx in [-1.0, 1.0]:
				Kit.cylinder(p, 0.34, 0.34, 0.2, Color(0.25, 0.25, 0.3), Vector3(sx * 0.55, 0, 0)).rotation.z = PI / 2
		"cape":
			var cp := Kit.prism(p, Vector3(1.1, 1.2, 0.12), Color(0.75, 0.15, 0.2), Vector3(0, -0.15, 0))
			cp.rotation.x = 0.15
			Kit.torus(p, 0.15, 0.28, GOLD, Vector3(0, 0.5, 0.05))
		"plane":
			var pl := Kit.prism(p, Vector3(1.2, 0.5, 0.9), Color(1, 1, 1), Vector3(0, 0, 0))
			pl.rotation = Vector3(0.3, 0.6, PI)
			Kit.box(p, Vector3(0.05, 0.3, 0.8), Color(0.85, 0.85, 0.9), Vector3(0, -0.1, 0)).rotation.y = 0.6
		"squirt":
			Kit.box(p, Vector3(0.8, 0.3, 0.25), Color(0.3, 0.6, 1.0), Vector3(-0.1, 0.1, 0))
			Kit.box(p, Vector3(0.2, 0.5, 0.22), Color(1, 0.8, 0.2), Vector3(-0.35, -0.25, 0))
			for k in 3:
				Kit.sphere(p, 0.1 - k * 0.02, Color(0.5, 0.8, 1.0), Vector3(0.45 + k * 0.2, 0.15, 0), Vector3.ONE, 0.6)
		"candy":
			Kit.sphere(p, 0.4, Color(1, 0.4, 0.7), Vector3.ZERO, Vector3(1, 1, 0.8), 0.3)
			for sx in [-1.0, 1.0]:
				Kit.spike(p, 0.25, 0.35, Color(1, 0.4, 0.7), Vector3(sx * 0.45, 0, 0), Vector3(-sx, 0, 0))
			Kit.torus(p, 0.15, 0.25, Color(1, 1, 1), Vector3(0, 0, 0.3)).rotation.x = PI / 2
		"rope":
			Kit.torus(p, 0.5, 0.6, Color(1, 0.45, 0.7), Vector3(0, 0, 0)).rotation.x = PI / 2
			for sx in [-1.0, 1.0]:
				Kit.capsule(p, 0.1, 0.4, Color(0.95, 0.85, 0.3), Vector3(sx * 0.6, -0.45, 0))
		"flush":
			Kit.cylinder(p, 0.5, 0.35, 0.4, Color(0.95, 0.95, 1.0), Vector3(0, -0.2, 0))
			Kit.torus(p, 0.3, 0.5, Color(0.9, 0.92, 1.0), Vector3(0, 0.05, 0))
			Kit.cylinder(p, 0.32, 0.32, 0.04, Color(0.35, 0.7, 1.0), Vector3(0, 0.02, 0), 0.8)
		"slide":
			var sl := Kit.box(p, Vector3(1.2, 0.08, 0.5), Color(0.7, 0.5, 0.2), Vector3(0, 0, 0))
			sl.rotation.z = 0.4
			Kit.sphere(p, 0.18, POOP, Vector3(0.3, 0.3, 0.1))
		"plunger":
			Kit.cylinder(p, 0.05, 0.05, 0.9, WOOD, Vector3(0, 0.25, 0))
			Kit.sphere(p, 0.35, Color(0.85, 0.15, 0.15), Vector3(0, -0.3, 0), Vector3(1, 0.6, 1))
		"geyser":
			Kit.cylinder(p, 0.15, 0.35, 0.9, Color(0.65, 0.45, 0.15), Vector3(0, -0.1, 0))
			for k in 4:
				Kit.sphere(p, 0.15, Color(0.7, 0.5, 0.2), Vector3(cos(k * 1.6) * 0.35, 0.45 + k * 0.05, sin(k * 1.6) * 0.2))
		"gasball":
			Kit.sphere(p, 0.45, Color(0.55, 0.85, 0.3), Vector3(0, 0.15, 0), Vector3(1, 1.15, 1), 0.3)
			Kit.cylinder(p, 0.01, 0.01, 0.6, Color(0.9, 0.9, 0.9), Vector3(0, -0.6, 0))
		"twister":
			for k in 5:
				Kit.torus(p, 0.15 + k * 0.08, 0.22 + k * 0.08, Color(0.6, 0.8, 0.35), Vector3(k * 0.04, -0.5 + k * 0.25, 0))
		"bombard":
			for k in 3:
				Kit.sphere(p, 0.2, Color(0.7, 0.85, 0.25), Vector3(-0.35 + k * 0.35, 0.3 - (k % 2) * 0.3, 0), Vector3(0.8, 1.2, 0.8), 0.3)
				Kit.spike(p, 0.1, 0.2, Color(0.4, 0.5, 0.2), Vector3(-0.35 + k * 0.35, 0.55 - (k % 2) * 0.3, 0), Vector3.UP)
		"beans":
			for k in 5:
				Kit.sphere(p, 0.14, Color(0.45, 0.7, 0.2), Vector3(-0.5 + k * 0.25, sin(k) * 0.2, 0), Vector3(1.3, 0.8, 0.8))
		"icicle":
			for k in 3:
				Kit.spike(p, 0.14, 0.8, Color(0.7, 0.92, 1.0), Vector3(-0.35 + k * 0.35, 0.4, 0), Vector3.DOWN).material_override = Kit.mat(Color(0.7, 0.92, 1.0), 0.6)
		"shard":
			for k in 4:
				Kit.spike(p, 0.1, 0.55, Color(0.6, 0.9, 1.0), Vector3.ZERO, Vector3(cos(k * PI / 2), sin(k * PI / 2), 0))
		"blizzard":
			for k in 6:
				var a := k * TAU / 6.0
				Kit.box(p, Vector3(0.7, 0.07, 0.07), Color(0.95, 0.98, 1.0), Vector3.ZERO, 0.5).rotation.z = a / 2.0
		"iceway":
			Kit.cylinder(p, 0.6, 0.6, 0.08, Color(0.7, 0.92, 1.0), Vector3(0, -0.3, 0), 0.4)
			Kit.spike(p, 0.08, 0.3, Color(0.85, 0.97, 1.0), Vector3(0.2, -0.25, 0.2), Vector3.UP)
		"gravel":
			for k in 4:
				Kit.sphere(p, 0.18 + (k % 2) * 0.05, Color(0.5, 0.48, 0.45), Vector3(-0.3 + (k % 2) * 0.4, -0.2 + (k / 2) * 0.4, 0), Vector3(1.2, 0.9, 1))
		"stomp":
			Kit.sphere(p, 0.35, Color(0.52, 0.5, 0.52), Vector3(0, 0.1, 0), Vector3(1.3, 0.7, 1.6))
			Kit.torus(p, 0.5, 0.6, Color(0.6, 0.5, 0.4), Vector3(0, -0.3, 0))
		"spikes":
			for k in 3:
				Kit.spike(p, 0.16, 0.5 + k * 0.15, Color(0.55, 0.5, 0.45), Vector3(-0.4 + k * 0.4, -0.45, 0), Vector3.UP)
		"meteor":
			Kit.sphere(p, 0.35, Color(0.4, 0.3, 0.25), Vector3(0.15, -0.1, 0))
			Kit.spike(p, 0.3, 0.8, Color(1, 0.5, 0.15), Vector3(-0.2, 0.3, 0), Vector3(-0.7, 1, 0), false).material_override = Kit.mat(Color(1, 0.5, 0.15), 2.0)
		"marbles":
			var mc := [Color(0.95, 0.25, 0.3), Color(0.25, 0.6, 1.0), Color(1, 0.85, 0.2), Color(0.35, 0.85, 0.4), Color(0.75, 0.4, 0.95)]
			for i in 5:
				var a := i * TAU / 5.0
				Kit.sphere(p, 0.26, mc[i], Vector3(cos(a) * 0.45, sin(a) * 0.45, 0), Vector3.ONE, 0.4)
				Kit.sphere(p, 0.07, Color(1, 1, 1), Vector3(cos(a) * 0.45 - 0.08, sin(a) * 0.45 + 0.1, 0.22), Vector3.ONE, 1.0, false)
		"slingshot":
			Kit.cylinder(p, 0.08, 0.08, 0.7, WOOD, Vector3(0, -0.55, 0))
			for sx in [-1.0, 1.0]:
				Kit.cylinder(p, 0.07, 0.07, 0.6, WOOD, Vector3(sx * 0.25, 0.05, 0)).rotation.z = -sx * 0.4
			Kit.box(p, Vector3(0.55, 0.05, 0.05), Color(0.85, 0.3, 0.25), Vector3(0, 0.25, 0.05))
			Kit.sphere(p, 0.15, POOP, Vector3(0, 0.25, 0.2))
		"banana":
			for i in 3:
				var a := -0.9 + i * 0.9
				var b := Kit.capsule(p, 0.13, 0.75, Color(1, 0.86, 0.2), Vector3(sin(a) * 0.3, -0.1 + cos(a) * 0.15, 0))
				b.rotation.z = a
			Kit.cylinder(p, 0.08, 0.1, 0.2, Color(0.45, 0.35, 0.15), Vector3(0, 0.45, 0))
		"spray":
			_poop(p, 0.55, Color(0.68, 0.45, 0.15), Vector3(-0.35, -0.55, 0))
			for i in 5:
				Kit.sphere(p, 0.12 + i * 0.02, Color(0.6, 0.4, 0.12), Vector3(0.05 + i * 0.18, -0.25 + i * 0.12 - i * i * 0.015, 0.1), Vector3(1.3, 1, 1), 0.2)
		"stink":
			_poop(p, 0.6, Color(0.45, 0.5, 0.25), Vector3(0, -0.5, 0))
			Kit.torus(p, 0.55, 0.72, Color(0.6, 0.9, 0.3), Vector3(0, -0.2, 0), 0.8)
			for i in 4:
				var a := i * TAU / 4.0 + 0.4
				Kit.sphere(p, 0.18, Color(0.65, 0.9, 0.35), Vector3(cos(a) * 0.75, 0.2 + sin(a) * 0.3, 0.1), Vector3.ONE, 0.5, false)
		"mine":
			Kit.cylinder(p, 0.5, 0.55, 0.25, Color(0.35, 0.45, 0.2), Vector3(0, -0.35, 0))
			Kit.sphere(p, 0.35, Color(0.4, 0.55, 0.22), Vector3(0, -0.15, 0), Vector3(1, 0.6, 1))
			Kit.sphere(p, 0.1, Color(1, 0.3, 0.2), Vector3(0, 0.12, 0), Vector3.ONE, 2.0, false)
			for i in 3:
				Kit.sphere(p, 0.12 + i * 0.04, Color(0.65, 0.9, 0.35), Vector3(0.1 - i * 0.08, 0.35 + i * 0.2, 0), Vector3.ONE, 0.4, false)
		"snowball":
			Kit.sphere(p, 0.6, Color(0.96, 0.98, 1.0), Vector3(0.1, -0.1, 0), Vector3.ONE, 0.2)
			Kit.sphere(p, 0.25, Color(0.85, 0.92, 1.0), Vector3(-0.6, -0.45, 0.1))
			Kit.sphere(p, 0.14, Color(0.85, 0.92, 1.0), Vector3(-0.95, -0.6, 0.1))
		"frost":
			for i in 6:
				var a := i * TAU / 6.0
				var sp := Kit.box(p, Vector3(0.1, 0.8, 0.06), Color(0.7, 0.9, 1.0), Vector3(cos(a) * 0.35, sin(a) * 0.35, 0), 0.8)
				sp.rotation.z = a - PI / 2
			Kit.sphere(p, 0.18, Color(0.9, 0.97, 1.0), Vector3.ZERO, Vector3.ONE, 1.0)
		"boulder":
			Kit.sphere(p, 0.62, Color(0.55, 0.52, 0.5), Vector3(0, -0.05, 0), Vector3(1.05, 0.9, 1))
			Kit.sphere(p, 0.2, Color(0.45, 0.42, 0.4), Vector3(0.3, 0.25, 0.4))
			for i in 3:
				Kit.sphere(p, 0.1, Color(0.7, 0.6, 0.45), Vector3(-0.75 - i * 0.15, -0.55, 0), Vector3.ONE, 0.0, false)
		"quake":
			Kit.box(p, Vector3(1.4, 0.2, 0.8), Color(0.5, 0.38, 0.25), Vector3(0, -0.6, 0))
			for i in 3:
				Kit.spike(p, 0.22, 0.7 + i * 0.15, Color(0.6, 0.47, 0.32), Vector3(-0.4 + i * 0.4, -0.5, 0), Vector3(-0.2 + i * 0.2, 1, 0))
		"twin":    # 쌍둥이 똥: 똑같은 똥 둘
			_poop(p, 0.5, POOP, Vector3(-0.32, -0.45, 0))
			_poop(p, 0.5, POOP.lightened(0.12), Vector3(0.32, -0.45, 0))
			Kit.box(p, Vector3(0.16, 0.05, 0.05), Color(1, 0.85, 0.3), Vector3(0, 0.25, 0.2), 1.2, false)
			Kit.box(p, Vector3(0.05, 0.16, 0.05), Color(1, 0.85, 0.3), Vector3(0, 0.25, 0.2), 1.2, false)
		"crown":
			Kit.cylinder(p, 0.55, 0.5, 0.35, GOLD, Vector3(0, -0.2, 0))
			for i in 5:
				var a := i * TAU / 5.0
				Kit.spike(p, 0.12, 0.35, GOLD, Vector3(cos(a) * 0.48, 0.1, sin(a) * 0.48), Vector3.UP)
				Kit.sphere(p, 0.07, Color(0.85, 0.15, 0.25) if i % 2 else Color(0.2, 0.5, 0.9), Vector3(cos(a) * 0.53, -0.18, sin(a) * 0.53), Vector3.ONE, 0.6)
		"armor":
			Kit.sphere(p, 0.55, STEEL, Vector3(0, -0.1, 0), Vector3(1, 1.1, 0.6))
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.25, STEEL.darkened(0.1), Vector3(sx * 0.55, 0.35, 0))
			Kit.box(p, Vector3(0.08, 0.7, 0.08), GOLD, Vector3(0, -0.1, 0.32))
		"luck":
			for i in 4:
				var a := i * PI / 2 + PI / 4
				Kit.sphere(p, 0.3, Color(0.35, 0.65, 0.3), Vector3(cos(a) * 0.3, sin(a) * 0.3 + 0.15, 0), Vector3(1, 1, 0.4))
			Kit.cylinder(p, 0.04, 0.05, 0.6, Color(0.3, 0.5, 0.25), Vector3(0.1, -0.45, 0)).rotation.z = 0.3
		"milk":
			Kit.cylinder(p, 0.32, 0.36, 0.9, Color(0.97, 0.97, 0.94), Vector3(0, -0.2, 0))
			Kit.cylinder(p, 0.18, 0.3, 0.2, Color(0.97, 0.97, 0.94), Vector3(0, 0.35, 0))
			Kit.cylinder(p, 0.2, 0.2, 0.14, POOP, Vector3(0, 0.5, 0))
			Kit.cylinder(p, 0.37, 0.37, 0.22, POOP, Vector3(0, -0.2, 0))
		"book":
			Kit.box(p, Vector3(1.0, 0.18, 0.75), Color(0.45, 0.25, 0.15), Vector3(0, -0.12, 0))
			Kit.box(p, Vector3(0.92, 0.14, 0.7), Color(0.95, 0.9, 0.75), Vector3(0.02, 0.02, 0))
			Kit.sphere(p, 0.12, GOLD, Vector3(0, 0.3, 0), Vector3.ONE, 1.5)
			p.rotation.x = 0.4
		"trait_hp":
			_poop(p, 0.8, POOP, Vector3(0, -0.55, 0))
			Kit.box(p, Vector3(0.9, 0.35, 0.6), STEEL, Vector3(0, -0.35, 0.05))
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.13, Color(0.9, 0.22, 0.3), Vector3(0.45 + sx * 0.1, 0.65, 0.2))
		"trait_atk":
			_poop(p, 0.8, Color(0.75, 0.22, 0.12), Vector3(0, -0.55, 0))
			for i in 3:
				Kit.spike(p, 0.16, 0.5, Color(1, 0.55, 0.12), Vector3(-0.25 + i * 0.25, 0.25, 0), Vector3(-0.2 + i * 0.2, 1, 0))
			for sx in [-1.0, 1.0]:
				Kit.fierce_eye(p, Vector3(sx * 0.18, -0.05, 0.42), 0.1)
		"coins":
			for i in 4:
				Kit.cylinder(p, 0.4, 0.4, 0.12, GOLD, Vector3(i * 0.05, -0.5 + i * 0.14, 0), 0.3)
			Kit.cylinder(p, 0.4, 0.4, 0.12, GOLD, Vector3(0.5, 0.0, 0.1), 0.3).rotation.x = PI / 2
		"trait_kid", "trait_runny", "trait_gassy", "trait_icy", "trait_rock", "trait_prince":
			# 캐릭터 특성: 그 똥 캐릭터 모형 + 반짝이 별
			var h := HeroModels.make(id.trim_prefix("trait_"))
			h.position = Vector3(0, -0.9, 0)
			h.scale = Vector3.ONE * 1.05
			p.add_child(h)
			Kit.sphere(p, 0.1, GOLD, Vector3(0.65, 0.65, 0.2), Vector3.ONE, 1.8, false)
			Kit.sphere(p, 0.07, GOLD, Vector3(-0.7, 0.4, 0.2), Vector3.ONE, 1.8, false)
		_:
			_poop(p, 0.8, POOP, Vector3(0, -0.5, 0))
