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
		"ddonggun":
			bg = Color(0.98, 0.72, 0.52)
			rim = Color(0.55, 0.3, 0.15)
		"ddongyeon":
			bg = Color(0.32, 0.2, 0.62)
			rim = Color(1.0, 0.45, 0.9)
	var disc := Kit.cylinder(holder, 1.0, 1.0, 0.08, bg, Vector3.ZERO, 0.0, false)
	disc.rotation.x = PI / 2.0
	var ring := Kit.torus(holder, 0.92, 1.04, rim, Vector3(0, 0, 0.03), 0.3 if hid == "prince" else 0.0)
	ring.rotation.x = PI / 2.0
	match hid:
		"ddongyeon":
			# 별가루 반짝이 다섯 (왕관 금빛은 왕자 것이라 보라·분홍·하양 별만)
			for k in 5:
				var a5 := TAU * k / 5.0 + 0.5
				_slab(holder, _star(5, 0.16, 0.07), 0.04, [Color(1, 0.6, 0.95), Color(1, 1, 1), Color(0.7, 0.6, 1.0)][k % 3], Vector3(cos(a5), sin(a5), 0.08) * 1.02, Vector3.ZERO, 1.6, false)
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
			# 2026-12-08 주인님 "근육주먹 못생겼어": 살구빛 불끈 주먹 + 손가락 마디 + 엄지 + 빨간 밴드 + 알통
			var sk := Color(0.96, 0.62, 0.36)
			var ca := Color(0.5, 0.26, 0.14)
			Kit.sphere(p, 0.62, sk, Vector3(0, 0.45, -0.1), Vector3(1.0, 1.1, 0.9))
			Kit.cylinder(p, 0.36, 0.42, 0.7, sk, Vector3(0, 0.55, -0.45))
			Kit.cylinder(p, 0.62, 0.62, 0.3, Color(0.9, 0.18, 0.18), Vector3(0, 0.05, 0.0))
			Kit.sphere(p, 0.13, Color(1, 0.88, 0.25), Vector3(0, 0.05, 0.62), Vector3(1, 1, 0.5))
			Kit.sphere(p, 0.72, sk, Vector3(0, -0.55, 0.05), Vector3(1.3, 0.9, 1.05))
			for i in 4:
				var fx := -0.58 + i * 0.39
				Kit.sphere(p, 0.3, sk.lightened(0.05), Vector3(fx, -0.3, 0.5), Vector3(1, 0.85, 1))
				Kit.sphere(p, 0.28, sk.lightened(0.1), Vector3(fx, -0.78, 0.68), Vector3(1, 1, 0.85))
				if i < 3:
					Kit.box(p, Vector3(0.05, 0.7, 0.16), ca, Vector3(fx + 0.195, -0.55, 0.7))
			Kit.capsule(p, 0.2, 0.7, sk.darkened(0.04), Vector3(-0.05, -1.0, 0.7)).rotation.z = PI / 2 - 0.15
		"saber":
			# 광선검 베기: 분홍 광선검과 날아가는 초승달 빛 칼날
			var sn := Node3D.new()
			sn.rotation.z = -0.8
			sn.position = Vector3(-0.35, -0.05, 0)
			p.add_child(sn)
			Kit.cylinder(sn, 0.1, 0.1, 0.6, STEEL, Vector3(0, -0.65, 0))
			Kit.torus(sn, 0.08, 0.17, Color(0.55, 0.57, 0.65), Vector3(0, -0.32, 0)).rotation.x = PI / 2
			Kit.sphere(sn, 0.12, Color(1, 0.4, 0.85), Vector3(0, -0.98, 0), Vector3.ONE, 1.5, false)
			var bl := Kit.cylinder(sn, 0.1, 0.1, 1.5, Color(1, 0.7, 0.98), Vector3(0, 0.55, 0), 2.5, false)
			bl.material_override = Kit.mat(Color(1, 0.62, 0.95), 2.5, 0.3, true, false)
			Kit.sphere(sn, 0.1, Color(1, 0.8, 1), Vector3(0, 1.3, 0), Vector3.ONE, 2.5, false)
			var cres := PackedVector2Array()
			for k in 9:
				var ca := lerpf(-1.0, 1.0, k / 8.0)
				cres.append(Vector2(0.25 + cos(ca) * 0.5, sin(ca) * 0.5))
			for k in 9:
				var ca2 := lerpf(1.0, -1.0, k / 8.0)
				cres.append(Vector2(0.25 + cos(ca2) * 0.3 - 0.06 * (1.0 - absf(ca2)), sin(ca2) * 0.5 * (0.45 + absf(ca2) * 0.5)))
			_slab(p, cres, 0.06, Color(1, 0.55, 0.95), Vector3(0.05, 0.1, 0.05), Vector3.ZERO, 2.0, false)
			_slab(p, _star(5, 0.14, 0.06), 0.04, Color(1, 1, 1), Vector3(-0.8, 0.7, 0.1), Vector3.ZERO, 1.6, false)
		"ufo":
			# UFO 납치 광선: 은빛 접시 + 분홍 유리 지붕 + 아래로 빛 기둥에 끌려 올라가는 작은 똥
			Kit.cylinder(p, 0.08, 0.95, 0.75, Color(1, 0.55, 0.95, 1), Vector3(0, -0.3, 0), 1.2, false).material_override = Kit.mat(Color(1, 0.65, 0.95, 0.55), 1.2, 0.5, true, false)
			Kit.sphere(p, 0.62, Color(0.8, 0.82, 0.9), Vector3(0, 0.45, 0), Vector3(1.5, 0.38, 1.5))
			Kit.sphere(p, 0.3, Color(0.7, 0.95, 1.0), Vector3(0, 0.66, 0), Vector3(1, 0.9, 1), 0.8)
			for k in 5:
				var la := TAU * k / 5.0
				Kit.sphere(p, 0.07, Color(1, 0.9, 0.4), Vector3(cos(la) * 0.78, 0.44, sin(la) * 0.5), Vector3.ONE, 1.8, false)
			_poop(p, 0.3, POOP, Vector3(0, -0.72, 0.05))
		"satellite":
			# 별 위성: 둥근 코어를 도는 궤도 고리와 반짝이는 별 셋
			Kit.sphere(p, 0.3, Color(0.66, 0.3, 0.22), Vector3.ZERO)
			var orb := Kit.torus(p, 0.74, 0.79, Color(0.8, 0.76, 0.96), Vector3.ZERO, 0.8, false)
			orb.rotation.x = 1.15
			for k in 3:
				var sa := TAU * k / 3.0 + 0.4
				var sp := Vector3(cos(sa) * 0.77, 0, sin(sa) * 0.77)
				sp = Basis(Vector3.RIGHT, 1.15) * sp
				_slab(p, _star(5, 0.3, 0.14), 0.1, Color(1, 0.88, 0.35) if k != 1 else Color(1, 0.6, 0.95), sp, Vector3.ZERO, 1.4, false)
		"stardust":
			# 별가루 총: 큰 별 하나와 부채꼴로 날아가는 작은 별들
			_slab(p, _star(5, 0.5, 0.24), 0.14, Color(1, 0.88, 0.35), Vector3(-0.4, 0, 0), Vector3.ZERO, 1.4, false)
			for k in 4:
				var ya := -0.75 + k * 0.5
				_slab(p, _star(5, 0.2, 0.09), 0.08, [Color(1, 0.6, 0.95), Color(1, 1, 1), Color(0.7, 0.6, 1.0), Color(1, 0.88, 0.35)][k], Vector3(0.5 + (0.12 if k % 2 else 0.0), ya, 0.05), Vector3.ZERO, 1.4, false)
				Kit.box(p, Vector3(0.3, 0.04, 0.03), Color(1, 1, 1), Vector3(0.18, ya * 0.6, 0.05), 0.8, false)
		"psychic":
			# 염력 파동: 웃는 똥 얼굴에서 보라 고리가 겹겹이 퍼져요
			Kit.sphere(p, 0.42, Color(0.66, 0.3, 0.22), Vector3(0, 0, 0.1), Vector3(1, 0.95, 0.9))
			for sx in [-1.0, 1.0]:
				Kit.eye(p, Vector3(sx * 0.15, 0.06, 0.45), 0.1)
			Kit.sphere(p, 0.08, Color(0.55, 0.1, 0.12), Vector3(0, -0.14, 0.45), Vector3(1.9, 0.8, 0.4), 0.0, false)
			for k in 3:
				var rg := Kit.torus(p, 0.55 + k * 0.28, 0.6 + k * 0.28, Color(0.75, 0.55, 1.0), Vector3(0, 0, -0.1 - k * 0.05), 1.2 - k * 0.3, false)
		"gravity":
			# 중력 구슬: 보라 블랙홀에 작은 별과 똥이 빙글 빨려 들어가요
			Kit.sphere(p, 0.42, Color(0.1, 0.05, 0.22), Vector3.ZERO)
			for k in 3:
				var gr := Kit.torus(p, 0.55 + k * 0.2, 0.6 + k * 0.2, Color(0.55, 0.35, 0.95), Vector3.ZERO, 1.4 - k * 0.3, false)
				gr.rotation.x = 1.25
				gr.rotation.z = k * 0.5
			_slab(p, _star(5, 0.16, 0.07), 0.05, Color(1, 0.9, 0.5), Vector3(0.85, 0.35, 0.1), Vector3.ZERO, 1.6, false)
			_slab(p, _star(5, 0.12, 0.05), 0.05, Color(1, 0.6, 0.95), Vector3(-0.75, -0.4, 0.1), Vector3.ZERO, 1.6, false)
			_poop(p, 0.22, POOP, Vector3(-0.8, 0.45, 0.15))
		"headbutt":
			# 6팩 박치기: 찡그린 똥 머리가 앞으로 쾅! 노란 충격 별과 움직임 줄
			_poop(p, 0.85, Color(0.55, 0.36, 0.18), Vector3(0.1, -0.55, 0))
			for sx in [-1.0, 1.0]:
				Kit.eye(p, Vector3(sx * 0.2 + 0.1, -0.1, 0.5), 0.12)
				Kit.brow(p, Vector3(sx * 0.2 + 0.1, 0.08, 0.52), 0.24, sx * 0.45)
			_slab(p, _star(9, 0.42, 0.2), 0.05, Color(1, 0.85, 0.25), Vector3(-0.62, 0.5, 0.1), Vector3.ZERO, 1.4, false)
			_slab(p, _star(7, 0.26, 0.12), 0.05, Color(1, 1, 0.7), Vector3(0.78, 0.62, 0.1), Vector3.ZERO, 1.4, false)
			for k in 3:
				Kit.box(p, Vector3(0.45 - k * 0.08, 0.06, 0.04), Color(1, 1, 1), Vector3(-0.9 + k * 0.05, -0.2 - k * 0.2, 0.15), 0.6, false)
		"tackle":
			# 돌진 어깨치기: 앞으로 쑥 내민 우람한 어깨(살색)와 뒤로 길게 남는 속도 줄
			var skin := Color(0.98, 0.72, 0.52)
			Kit.sphere(p, 0.55, skin, Vector3(0.2, 0.05, 0), Vector3(1.2, 1.0, 0.95))
			Kit.sphere(p, 0.3, skin, Vector3(0.62, -0.18, 0.1))
			Kit.sphere(p, 0.22, skin, Vector3(0.0, 0.5, 0.05))
			for k in 4:
				Kit.box(p, Vector3(0.7 - k * 0.1, 0.07, 0.05), Color(1, 1, 1), Vector3(-0.72 - k * 0.05, 0.4 - k * 0.27, 0.2), 0.6, false)
			Kit.spike(p, 0.14, 0.45, Color(1, 0.85, 0.25), Vector3(0.95, 0.3, 0.15), Vector3(1, 0.2, 0))
		"pushup":
			# 팔굽혀 쿵: 땅에 짚은 살색 두 주먹, 갈라진 바닥과 먼지
			var skin2 := Color(0.98, 0.72, 0.52)
			var dirt := PackedVector2Array()
			for k in 16:
				var a := TAU * k / 16.0
				dirt.append(Vector2(cos(a), sin(a)) * (0.86 + 0.05 * sin(k * 2.7)))
			var g := Node3D.new()
			g.rotation.x = -0.75
			g.position = Vector3(0, -0.2, 0)
			p.add_child(g)
			_slab(g, dirt, 0.14, Color(0.62, 0.46, 0.3))
			for sx in [-1.0, 1.0]:
				Kit.sphere(g, 0.28, skin2, Vector3(sx * 0.35, 0.0, 0.25), Vector3(1.0, 1.0, 0.9))
				Kit.capsule(g, 0.16, 0.5, skin2, Vector3(sx * 0.35, 0.0, 0.62)).rotation.x = 0.3
			for k in 5:
				var a2 := TAU * k / 5.0 + 0.4
				var cr := Kit.box(g, Vector3(0.035, 0.24, 0.02), Color(0.3, 0.2, 0.12), Vector3(cos(a2), sin(a2), 0) * 0.55 + Vector3(0, 0, 0.075), 0.0, false)
				cr.rotation.z = a2 - PI / 2.0
			for k in 5:
				var a3 := TAU * k / 5.0 + 0.2
				Kit.sphere(g, 0.12, Color(0.88, 0.78, 0.6), Vector3(cos(a3) * 0.82, sin(a3) * 0.82, 0.12), Vector3.ONE, 0.0, false)
		"dungfly":
			# 똥파리: 반짝 눈 큰 까만 파리, 투명 날개, 둘레를 도는 작은 파리 둘
			Kit.sphere(p, 0.4, Color(0.1, 0.1, 0.14), Vector3(0, -0.05, 0), Vector3(1.0, 0.9, 1.15))
			Kit.sphere(p, 0.28, Color(0.14, 0.14, 0.2), Vector3(0, 0.3, 0.3))
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.16, Color(0.9, 0.15, 0.15), Vector3(sx * 0.2, 0.4, 0.5), Vector3.ONE, 0.5, false)
				Kit.sphere(p, 0.07, Color(1, 1, 1), Vector3(sx * 0.2, 0.44, 0.62), Vector3.ONE, 0.6, false)
				var w := Kit.sphere(p, 0.4, Color(0.85, 0.93, 1.0), Vector3(sx * 0.5, 0.35, -0.05), Vector3(0.45, 0.14, 1.1), 0.3, false)
				w.rotation.z = sx * -0.5
			var ring := Kit.torus(p, 0.72, 0.76, Color(0.55, 0.36, 0.18), Vector3(0, -0.05, 0), 0.0, false)
			ring.rotation.x = PI / 2.0
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.1, Color(0.1, 0.1, 0.14), Vector3(sx * 0.74, -0.05, 0.0), Vector3(1, 0.8, 1.3))
		"mob":
			# 똥 무리 응원: 눈 달린 작은 똥 셋이 나란히, 가운데는 깃발 들고
			for k in 3:
				_poop(p, 0.45 + (0.1 if k == 1 else 0.0), Color(0.55, 0.36, 0.18).lightened(0.05 * k), Vector3(-0.62 + k * 0.62, -0.62 - (0.0 if k == 1 else 0.05), 0.1 * k))
			for k in 3:
				for sx in [-1.0, 1.0]:
					Kit.eye(p, Vector3(-0.62 + k * 0.62 + sx * 0.1, -0.52 - (0.0 if k == 1 else 0.05), 0.4 + 0.1 * k), 0.06)
			Kit.cylinder(p, 0.03, 0.03, 0.9, WOOD, Vector3(0.0, 0.1, 0.1))
			_slab(p, PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0.14), Vector2(0, 0.3)]), 0.04, Color(0.9, 0.25, 0.25), Vector3(0.03, 0.4, 0.1))
		"musclearmor":
			# 근육 갑옷: 살색 가슴 근육 위에 쇠 가슴받이와 나사 넷
			var skin3 := Color(0.98, 0.72, 0.52)
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.42, skin3, Vector3(sx * 0.36, 0.1, 0), Vector3(1.1, 0.85, 0.8))
				Kit.sphere(p, 0.28, STEEL, Vector3(sx * 0.36, 0.12, 0.28), Vector3(1.1, 0.8, 0.5))
				Kit.sphere(p, 0.05, GOLD, Vector3(sx * 0.36, 0.12, 0.44), Vector3.ONE, 0.4, false)
			for k in 3:
				Kit.box(p, Vector3(0.5, 0.1, 0.12), STEEL, Vector3(0, -0.4 - k * 0.2, 0.2 - k * 0.02))
		"bomb":
			# 똥폭탄: 반질반질 까만 똥 폭탄, 쇠 뚜껑, 꼬불 심지 끝 반짝 불꽃, 동그란 눈
			_poop(p, 0.8, Color(0.28, 0.2, 0.14), Vector3(0, -0.55, 0))
			Kit.sphere(p, 0.08, Color(1, 1, 1), Vector3(-0.22, -0.18, 0.42), Vector3(1.4, 0.8, 0.5), 0.8, false)
			Kit.cylinder(p, 0.12, 0.14, 0.1, STEEL, Vector3(0.06, 0.28, 0))
			var fz := [Vector3(0.06, 0.32, 0), Vector3(0.14, 0.45, 0.02), Vector3(0.1, 0.56, 0.04), Vector3(0.22, 0.66, 0.04)]
			for i in 3:
				var seg := Kit.cylinder(p, 0.03, 0.03, 1.0, Color(0.85, 0.78, 0.55))
				Kit.stretch_between(seg, fz[i], fz[i + 1])
			_slab(p, _star(8, 0.17, 0.07), 0.04, Color(1, 0.75, 0.2), Vector3(0.24, 0.7, 0.06), Vector3.ZERO, 1.6, false)
			Kit.sphere(p, 0.06, Color(1, 1, 0.7), Vector3(0.24, 0.7, 0.1), Vector3.ONE, 2.5, false)
			for sx in [-1.0, 1.0]:
				Kit.eye(p, Vector3(sx * 0.16, -0.25, 0.45), 0.09)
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
			# 번개 똥: 몽실 먹구름 아래로 지그재그 노란 번개, 둘레 반짝
			for t in [[0, 0.55, 0.32], [-0.38, 0.45, 0.26], [0.38, 0.47, 0.27], [-0.18, 0.75, 0.24], [0.2, 0.74, 0.25]]:
				Kit.sphere(p, t[2], Color(0.55, 0.58, 0.72), Vector3(t[0], t[1], -0.1))
			Kit.sphere(p, 0.1, Color(0.85, 0.88, 0.98), Vector3(-0.22, 0.82, 0.1), Vector3(1.5, 0.6, 0.6), 0.5, false)
			var bolt := PackedVector2Array([Vector2(-0.12, 0.42), Vector2(0.24, 0.42), Vector2(0.06, 0.02), Vector2(0.3, 0.02), Vector2(-0.22, -0.9), Vector2(-0.04, -0.22), Vector2(-0.3, -0.22)])
			_slab(p, bolt, 0.12, Color(1, 0.85, 0.2), Vector3(0, 0, 0.15), Vector3(0, -0.25, 0), 0.7)
			_sparkle(p, Vector3(0.45, -0.35, 0.2), 0.1, Color(1, 0.95, 0.5))
			_sparkle(p, Vector3(-0.5, -0.1, 0.2), 0.08, Color(1, 0.95, 0.5))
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
			# 종이비행기: 접힌 두 날개(살짝 V), 가운데 아래로 접힌 용골, 날개 위 파란 줄, 뒤로 바람 줄
			var f := Vector3(1.0, 0.42, 0.55).normalized()    # 코가 가는 쪽
			var u0 := Vector3(0.0, 1.0, 0.5)
			var u := (u0 - f * u0.dot(f)).normalized()        # 날개 윗면이 보는 쪽
			var pl := Node3D.new()
			pl.basis = Basis(f.cross(u), f, u)                # 로컬 Y = 앞, Z = 위
			pl.position = Vector3(0.12, 0.02, 0)
			pl.scale = Vector3.ONE * 1.12
			p.add_child(pl)
			var nose := Vector2(0, 0.85)
			for sx in [-1.0, 1.0]:
				var w := Node3D.new()
				w.rotation.y = -sx * 0.32                     # 날개 끝이 살짝 들려 V자
				pl.add_child(w)
				_slab(w, PackedVector2Array([nose, Vector2(sx * 0.62, -0.58), Vector2(sx * 0.5, -0.62), Vector2(0, -0.5)]), 0.035, Color(1, 1, 1), Vector3(0, 0, 0.018))
				# 날개 바깥쪽 파란 줄 (아이가 칠한 것처럼)
				_slab(w, PackedVector2Array([Vector2(sx * 0.27, 0.24), Vector2(sx * 0.6, -0.55), Vector2(sx * 0.49, -0.57), Vector2(sx * 0.2, 0.2)]), 0.02, Color(0.3, 0.62, 1.0), Vector3(0, 0, 0.045), Vector3.ZERO, 0.0, false)
				# 접힌 자국
				var crease := Kit.box(w, Vector3(0.012, 0.9, 0.012), Color(0.75, 0.8, 0.9), Vector3(sx * 0.17, 0.05, 0.04), 0.0, false)
				crease.rotation.z = sx * 0.2
				# 날개 위 빨간 하트 스티커
				_slab(w, _heart(0.07), 0.02, Color(1, 0.35, 0.45), Vector3(sx * 0.33, -0.3, 0.05), Vector3.ZERO, 0.0, false)
			# 용골: 가운데에서 아래로 접힌 세모
			var keel := Node3D.new()
			keel.rotation.y = PI / 2.0
			pl.add_child(keel)
			_slab(keel, PackedVector2Array([nose + Vector2(0, -0.05), Vector2(0, -0.52), Vector2(0.26, -0.56), Vector2(0.2, -0.3)]), 0.035, Color(0.9, 0.93, 1.0))
			# 뒤로 휙 바람 줄
			for k in 3:
				var ln := Kit.capsule(p, 0.025, 0.42 - k * 0.08, Color(0.75, 0.9, 1.0), Vector3(-0.62 - k * 0.04, -0.28 + k * 0.17, -0.1), false)
				ln.rotation.z = PI / 2.0 + 0.45
		"squirt":
			# 장난감 물총: 둥근 파란 몸통, 노란 손잡이, 위 물통, 앞으로 쭉 나가는 물줄기
			var g := Node3D.new()
			g.position = Vector3(-0.18, 0.0, 0)
			g.rotation = Vector3(0.0, -0.35, 0.08)
			p.add_child(g)
			Kit.capsule(g, 0.2, 0.92, Color(0.3, 0.62, 1.0), Vector3(0, 0.08, 0)).rotation.z = PI / 2.0
			Kit.sphere(g, 0.07, Color(1, 1, 1), Vector3(-0.12, 0.22, 0.12), Vector3(2.2, 0.6, 0.6), 0.6, false)
			Kit.cylinder(g, 0.07, 0.09, 0.28, Color(1, 0.8, 0.2), Vector3(0.55, 0.08, 0)).rotation.z = PI / 2.0
			Kit.torus(g, 0.05, 0.1, Color(1, 0.45, 0.3), Vector3(0.7, 0.08, 0)).rotation.z = PI / 2.0
			# 물통 (물이 출렁)
			Kit.sphere(g, 0.2, Color(0.6, 0.88, 1.0), Vector3(-0.12, 0.38, 0), Vector3(1, 0.85, 1), 0.3)
			Kit.cylinder(g, 0.08, 0.08, 0.08, Color(1, 0.45, 0.3), Vector3(-0.12, 0.57, 0))
			var grip := Kit.capsule(g, 0.11, 0.5, Color(1, 0.78, 0.2), Vector3(-0.3, -0.22, 0))
			grip.rotation.z = -0.35
			Kit.torus(g, 0.05, 0.09, Color(1, 0.78, 0.2), Vector3(-0.06, -0.16, 0)).rotation.x = PI / 2.0
			for k in 4:
				var dx := 0.84 + k * 0.15
				Kit.sphere(g, 0.085 - k * 0.012, Color(0.45, 0.8, 1.0), Vector3(dx, 0.08 - k * k * 0.025, 0), Vector3(1.5, 1, 1), 0.5, false)
		"candy":
			# 사탕: 분홍 알에 하얀 줄무늬, 양쪽 비틀어 묶은 포장지
			Kit.sphere(p, 0.36, Color(1, 0.42, 0.68), Vector3.ZERO, Vector3(1, 1, 0.85), 0.2)
			for k in 3:
				var band := Kit.torus(p, 0.33, 0.375, Color(1, 1, 1), Vector3.ZERO, 0.2, false)
				band.rotation = Vector3(PI / 2.0, 0.0, -0.9 + k * 0.9)
				band.scale = Vector3(1, 1, 0.85)
			Kit.sphere(p, 0.08, Color(1, 1, 1), Vector3(-0.13, 0.15, 0.27), Vector3(1.3, 0.8, 0.5), 1.0, false)
			for sx in [-1.0, 1.0]:
				Kit.cylinder(p, 0.07, 0.07, 0.12, Color(1, 0.62, 0.82), Vector3(sx * 0.4, 0, 0)).rotation.z = PI / 2.0
				Kit.spike(p, 0.26, 0.32, Color(1, 0.72, 0.88), Vector3(sx * 0.78, 0, 0), Vector3(-sx, 0, 0))
				for k in 2:
					Kit.box(p, Vector3(0.02, 0.36, 0.02), Color(1, 0.5, 0.75), Vector3(sx * (0.6 + k * 0.1), 0, 0.12 + k * 0.04), 0.0, false).rotation.z = sx * 0.3
		"rope":
			# 줄넘기: 양손 노란 손잡이 + 머리 위로 크게 넘어가는 분홍 줄
			var pts: Array = []
			for i in 15:
				var t := float(i) / 14.0
				var x := lerpf(-0.6, 0.6, t)
				pts.append(Vector3(x, -0.12 + 0.95 * (1.0 - pow(2.0 * t - 1.0, 2.0)), 0.25 * sin(t * PI)))
			for i in 14:
				var seg := Kit.cylinder(p, 0.06, 0.06, 1.0, Color(1, 0.42, 0.68))
				Kit.stretch_between(seg, pts[i], pts[i + 1])
				Kit.sphere(p, 0.06, Color(1, 0.42, 0.68), pts[i + 1], Vector3.ONE, 0.0, false)
			for sx in [-1.0, 1.0]:
				var hd := Kit.capsule(p, 0.1, 0.48, Color(1, 0.82, 0.22), Vector3(sx * 0.6, -0.4, 0))
				hd.rotation.z = sx * 0.15
				Kit.sphere(p, 0.08, Color(1, 0.45, 0.6), Vector3(sx * 0.63, -0.66, 0))
				Kit.torus(p, 0.08, 0.12, Color(0.4, 0.7, 1.0), Vector3(sx * 0.59, -0.18, 0))
			_sparkle(p, Vector3(0, 0.28, 0.2), 0.12, Color(1, 0.9, 0.3))
		"marbles":
			# 유리구슬 무더기: 반짝이는 알록달록 구슬 여섯, 속에 꼬인 무늬
			var mc := [Color(0.95, 0.28, 0.32), Color(0.28, 0.6, 1.0), Color(1, 0.82, 0.2), Color(0.35, 0.82, 0.4), Color(0.72, 0.42, 0.95), Color(1, 0.55, 0.2)]
			var at := [Vector3(-0.45, -0.38, 0), Vector3(0, -0.42, 0.12), Vector3(0.45, -0.38, 0), Vector3(-0.22, 0.0, 0.02), Vector3(0.23, 0.0, 0.04), Vector3(0.0, 0.38, 0)]
			for i in 6:
				var c: Vector3 = at[i]
				Kit.sphere(p, 0.24, mc[i], c, Vector3.ONE, 0.25)
				var sw := Kit.torus(p, 0.12, 0.16, mc[i].lightened(0.55), c + Vector3(0, 0, 0.05), 0.3, false)
				sw.rotation = Vector3(1.1, 0.3 * i, 0.5)
				Kit.sphere(p, 0.07, Color(1, 1, 1), c + Vector3(-0.09, 0.1, 0.19), Vector3(1.2, 0.8, 0.5), 1.2, false)
				Kit.sphere(p, 0.03, Color(1, 1, 1), c + Vector3(0.1, -0.1, 0.2), Vector3.ONE, 1.2, false)
		"slingshot":
			# 새총: Y자 나무, 손잡이 빨간 감개, 고무줄이 당겨진 가죽 주머니에 꼬마 똥
			Kit.cylinder(p, 0.09, 0.09, 0.55, WOOD, Vector3(0, -0.6, 0))
			for k in 3:
				Kit.torus(p, 0.08, 0.11, Color(0.9, 0.25, 0.25), Vector3(0, -0.72 + k * 0.1, 0))
			var tips := [Vector3(-0.38, 0.32, 0), Vector3(0.38, 0.32, 0)]
			for tp in tips:
				var arm := Kit.cylinder(p, 0.08, 0.08, 1.0, WOOD)
				Kit.stretch_between(arm, Vector3(0, -0.32, 0), tp)
				Kit.sphere(p, 0.1, WOOD.lightened(0.15), tp)
			Kit.sphere(p, 0.1, WOOD, Vector3(0, -0.32, 0))
			var pouch := Vector3(0, -0.12, 0.42)
			for tp in tips:
				var band := Kit.cylinder(p, 0.04, 0.04, 1.0, Color(1, 0.35, 0.3))
				Kit.stretch_between(band, tp + Vector3(0, 0, 0.05), pouch)
			Kit.sphere(p, 0.16, Color(0.6, 0.38, 0.22), pouch, Vector3(1.4, 0.7, 0.8))
			_poop(p, 0.2, POOP, pouch + Vector3(0, 0.04, 0.02))
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.03, Color(1, 1, 1), pouch + Vector3(sx * 0.05, 0.12, 0.12), Vector3.ONE, 0.0, false)
		"banana":
			# 바나나 껍질: 네 갈래로 벗겨져 바닥에 늘어진 껍질 (안쪽 크림색, 끝은 갈색)
			var b := Node3D.new()
			b.rotation.x = 0.45
			b.position = Vector3(0, -0.15, 0)
			p.add_child(b)
			Kit.cylinder(b, 0.15, 0.19, 0.3, Color(1, 0.86, 0.22), Vector3(0, 0.12, 0))
			Kit.cylinder(b, 0.05, 0.07, 0.16, Color(0.45, 0.32, 0.14), Vector3(0, 0.33, 0))
			for k in 4:
				var arm := Node3D.new()
				arm.rotation.y = k * TAU / 4.0 + 0.4
				b.add_child(arm)
				var flap := Kit.sphere(arm, 0.5, Color(1, 0.86, 0.22), Vector3(0, -0.08, 0.36), Vector3(0.34, 0.1, 0.8))
				flap.rotation.x = 0.35
				var inner := Kit.sphere(arm, 0.42, Color(1, 0.96, 0.72), Vector3(0, -0.02, 0.32), Vector3(0.3, 0.06, 0.75), 0.0, false)
				inner.rotation.x = 0.35
				Kit.sphere(arm, 0.06, Color(0.4, 0.28, 0.12), Vector3(0, -0.2, 0.74), Vector3(1.2, 0.6, 1), 0.0, false)
				Kit.sphere(arm, 0.035, Color(0.55, 0.4, 0.15), Vector3(0.06, -0.06, 0.48), Vector3(1, 0.5, 1), 0.0, false)
		"spray":
			# 설사 분수: 앞으로 달리는 꼬마 똥이 뒤로 주르륵 뿜는 물방울 부채
			var g := Node3D.new()
			g.position = Vector3(0.38, -0.5, 0.05)
			g.rotation = Vector3(0, -0.35, -0.12)
			p.add_child(g)
			_poop(g, 0.52, Color(0.68, 0.44, 0.16))
			for sx in [-1.0, 1.0]:
				Kit.eye(g, Vector3(0.08 + sx * 0.1, 0.28, 0.27), 0.065)
			Kit.blush(g, Vector3(0.3, 0.18, 0.2), 0.05)
			Kit.sphere(g, 0.06, Color(0.6, 0.88, 1.0), Vector3(-0.12, 0.62, 0.15), Vector3(0.75, 1.3, 0.75), 0.4)
			var o := Vector3(0.05, -0.38, 0.05)
			for k in 4:
				var a := lerpf(-0.15, 1.15, k / 3.0)
				var d := Vector3(-cos(a), sin(a), 0.1).normalized()
				for i in 4:
					var r := 0.045 + i * 0.014
					var pos := o + d * (0.24 + i * 0.19) + Vector3(0, -0.02 * i * i, 0)
					Kit.sphere(p, r, Color(0.68, 0.45, 0.17), pos, Vector3(1.25, 1, 1), 0.15)
					if i >= 2:
						Kit.sphere(p, r * 0.35, Color(1, 0.95, 0.85), pos + Vector3(-r * 0.2, r * 0.4, r * 0.7), Vector3.ONE, 0.8, false)
			Kit.sphere(p, 0.42, Color(0.55, 0.36, 0.14), Vector3(-0.45, -0.68, 0), Vector3(1, 0.12, 0.6))
			for k in 2:
				Kit.capsule(p, 0.025, 0.24, Color(1, 1, 1), Vector3(0.78, -0.25 + k * 0.15, 0), false).rotation.z = PI / 2.0
		"flush":
			# 변기: 받침, 둥근 변기통, 분홍 시트, 파란 물 소용돌이, 뒤 물탱크와 손잡이
			var t := Node3D.new()
			t.rotation = Vector3(0.32, -0.45, 0)
			t.position = Vector3(0, -0.05, 0)
			p.add_child(t)
			var white := Color(0.97, 0.98, 1.0)
			Kit.cylinder(t, 0.2, 0.28, 0.35, white, Vector3(0, -0.6, 0.05))
			Kit.sphere(t, 0.45, white, Vector3(0, -0.32, 0.1), Vector3(1, 0.55, 0.85))
			var seat := Kit.torus(t, 0.27, 0.43, Color(1, 0.72, 0.8), Vector3(0, -0.14, 0.1))
			seat.scale = Vector3(1, 1, 0.85)
			Kit.cylinder(t, 0.29, 0.29, 0.03, Color(0.3, 0.65, 1.0), Vector3(0, -0.15, 0.1), 0.5)
			Kit.torus(t, 0.1, 0.14, Color(0.85, 0.95, 1.0), Vector3(0.02, -0.13, 0.1), 0.6, false)
			Kit.sphere(t, 0.04, Color(1, 1, 1), Vector3(-0.12, -0.1, 0.2), Vector3.ONE, 0.8, false)
			Kit.box(t, Vector3(0.78, 0.55, 0.28), white, Vector3(0, 0.2, -0.36))
			Kit.box(t, Vector3(0.84, 0.08, 0.32), Color(0.85, 0.9, 1.0), Vector3(0, 0.51, -0.36))
			Kit.box(t, Vector3(0.16, 0.05, 0.05), Color(0.75, 0.78, 0.85), Vector3(-0.24, 0.36, -0.2))
			Kit.sphere(t, 0.045, Color(0.75, 0.78, 0.85), Vector3(-0.33, 0.36, -0.2))
			for k in 3:
				Kit.sphere(t, 0.06 - k * 0.012, Color(0.5, 0.8, 1.0), Vector3(0.18 + k * 0.08, 0.0 + k * 0.12, 0.25), Vector3.ONE, 0.6, false)
		"slide":
			# 부글 설사길: 바닥에 S자로 흐르는 갈색 길, 위에 부글부글 거품
			var s := Node3D.new()
			s.rotation.x = 0.55
			s.position = Vector3(0, -0.15, 0)
			p.add_child(s)
			for i in 9:
				var t := float(i) / 8.0
				var c := Vector3(lerpf(-0.72, 0.72, t), 0, 0.32 * sin(t * TAU * 0.9))
				Kit.sphere(s, 0.2 + 0.04 * sin(i * 2.1), Color(0.58, 0.37, 0.14), c, Vector3(1, 0.22, 1))
			for i in 7:
				var t := (i + 0.5) / 7.0
				var c := Vector3(lerpf(-0.65, 0.65, t), 0.06 + (i % 3) * 0.03, 0.32 * sin(t * TAU * 0.9))
				var r := 0.06 + (i % 3) * 0.03
				Kit.sphere(s, r, Color(0.8, 0.58, 0.28), c, Vector3.ONE, 0.2)
				Kit.sphere(s, r * 0.35, Color(1, 0.95, 0.85), c + Vector3(-r * 0.3, r * 0.4, r * 0.5), Vector3.ONE, 0.8, false)
			Kit.torus(s, 0.08, 0.11, Color(0.8, 0.58, 0.28), Vector3(0.15, 0.2, -0.1)).rotation.x = PI / 2.0
		"plunger":
			# 뚫어뻥: 납작하고 둥근 빨간 고무컵 + 짧은 손잡이 + 동그란 노란 꼭지 (긴 막대 모양은 안 써요)
			var g := Node3D.new()
			g.rotation.z = -0.55
			g.position = Vector3(0.1, -0.05, 0)
			p.add_child(g)
			Kit.cylinder(g, 0.24, 0.46, 0.3, Color(0.92, 0.22, 0.25), Vector3(0, -0.32, 0))
			Kit.sphere(g, 0.25, Color(0.92, 0.22, 0.25), Vector3(0, -0.17, 0), Vector3(1, 0.7, 1))
			Kit.torus(g, 0.38, 0.5, Color(0.75, 0.14, 0.18), Vector3(0, -0.47, 0))
			Kit.sphere(g, 0.06, Color(1, 0.75, 0.75), Vector3(-0.16, -0.18, 0.2), Vector3(1, 1.6, 0.5), 0.6, false)
			Kit.cylinder(g, 0.07, 0.07, 0.42, Color(0.85, 0.6, 0.35), Vector3(0, 0.15, 0))
			Kit.torus(g, 0.06, 0.09, Color(0.3, 0.6, 1.0), Vector3(0, 0.1, 0))
			Kit.sphere(g, 0.15, Color(1, 0.82, 0.22), Vector3(0, 0.42, 0))
			for k in 3:
				var ln := Kit.capsule(p, 0.025, 0.3, Color(1, 1, 1), Vector3(-0.55 - k * 0.05, 0.25 - k * 0.2, -0.1), false)
				ln.rotation.z = -0.55 + PI / 2.0
		"geyser":
			# 설사 간헐천: 돌 테두리 구멍에서 사방으로 퐁퐁 튀는 둥근 물방울 (넓게 퍼지는 분수 모양)
			Kit.cylinder(p, 0.4, 0.4, 0.04, Color(0.28, 0.18, 0.1), Vector3(0, -0.55, 0))
			Kit.torus(p, 0.36, 0.56, Color(0.55, 0.5, 0.46), Vector3(0, -0.56, 0))
			for k in 6:
				var a := TAU * k / 6.0 + 0.3
				Kit.sphere(p, 0.1, Color(0.48, 0.44, 0.4), Vector3(cos(a) * 0.56, -0.5, sin(a) * 0.5), Vector3(1.2, 0.8, 1))
			Kit.sphere(p, 0.22, Color(0.66, 0.44, 0.17), Vector3(0, -0.42, 0), Vector3(1.4, 0.8, 1.2), 0.15)
			for k in 7:
				var a := lerpf(-1.15, 1.15, k / 6.0)
				var d := Vector3(sin(a), cos(a), 0.15)
				var dist := 0.55 + 0.12 * (k % 2)
				var pos := Vector3(0, -0.4, 0) + d * dist
				var r := 0.12 - 0.02 * (k % 2)
				Kit.sphere(p, r, Color(0.68, 0.45, 0.17), pos, Vector3.ONE, 0.15)
				Kit.sphere(p, r * 0.35, Color(1, 0.95, 0.85), pos + Vector3(-r * 0.3, r * 0.35, r * 0.7), Vector3.ONE, 0.8, false)
			for k in 3:
				var pos := Vector3(-0.18 + k * 0.18, -0.12 + (k % 2) * 0.08, 0.05)
				Kit.sphere(p, 0.08, Color(0.75, 0.52, 0.22), pos, Vector3.ONE, 0.15)
		"stink":
			# 방귀 폭발: 노란 펑 별 위에 뭉게뭉게 초록 방귀 구름 (눈 꼭 감은 얼굴)
			_slab(p, _star(10, 0.92, 0.6), 0.06, Color(0.95, 0.95, 0.45), Vector3(0, 0, -0.25), Vector3(0, 0, 0.15), 0.3)
			for t in [[0, 0, 0.42], [-0.38, -0.12, 0.3], [0.38, -0.1, 0.32], [-0.2, 0.3, 0.28], [0.22, 0.28, 0.3], [0, -0.3, 0.3]]:
				Kit.sphere(p, t[2], Color(0.55, 0.83, 0.3), Vector3(t[0], t[1], 0), Vector3.ONE, 0.1)
			_happy_face(p, Vector3(0, 0.02, 0.42), 0.09, true)
			for k in 3:
				_sparkle(p, Vector3(-0.7 + k * 0.7, 0.62 - (k % 2) * 0.15, 0.1), 0.09, Color(1, 1, 0.7))
		"mine":
			# 냄새 지뢰: 흙 속 둥근 지뢰, 둘레 못 자국, 꼭대기 빨간 단추, 꼬불 방귀 김
			Kit.sphere(p, 0.68, Color(0.55, 0.38, 0.22), Vector3(0, -0.55, 0), Vector3(1, 0.28, 0.9))
			Kit.sphere(p, 0.44, Color(0.45, 0.6, 0.25), Vector3(0, -0.4, 0), Vector3(1, 0.62, 1))
			Kit.torus(p, 0.4, 0.48, Color(0.32, 0.42, 0.18), Vector3(0, -0.42, 0))
			for k in 8:
				var a := TAU * k / 8.0
				Kit.sphere(p, 0.035, Color(0.8, 0.82, 0.75), Vector3(cos(a) * 0.44, -0.39, sin(a) * 0.44), Vector3.ONE, 0.0, false)
			Kit.cylinder(p, 0.12, 0.14, 0.08, Color(0.3, 0.3, 0.32), Vector3(0, -0.12, 0))
			Kit.sphere(p, 0.1, Color(1, 0.25, 0.2), Vector3(0, -0.06, 0), Vector3(1, 0.7, 1), 1.6, false)
			for k in 5:
				Kit.sphere(p, 0.08 + k * 0.025, Color(0.68, 0.9, 0.38), Vector3(0.12 * sin(k * 1.7), 0.08 + k * 0.17, 0.05), Vector3.ONE, 0.35)
		"gasball":
			# 방귀 풍선: 반짝이는 초록 풍선 (웃는 얼굴), 묶은 매듭, 꼬불꼬불 끈
			Kit.sphere(p, 0.46, Color(0.55, 0.85, 0.3), Vector3(0, 0.2, 0), Vector3(1, 1.12, 1), 0.15)
			Kit.sphere(p, 0.1, Color(1, 1, 1), Vector3(-0.2, 0.45, 0.34), Vector3(0.7, 1.4, 0.5), 1.0, false)
			Kit.spike(p, 0.09, 0.12, Color(0.45, 0.72, 0.22), Vector3(0, -0.4, 0), Vector3.UP)
			var sp := [Vector3(0, -0.4, 0), Vector3(0.08, -0.55, 0.02), Vector3(-0.06, -0.7, 0.04), Vector3(0.06, -0.84, 0.02), Vector3(-0.02, -0.96, 0)]
			for i in 4:
				var seg := Kit.cylinder(p, 0.022, 0.022, 1.0, Color(0.55, 0.42, 0.3), Vector3.ZERO, 0.0, false)
				Kit.stretch_between(seg, sp[i], sp[i + 1])
			_happy_face(p, Vector3(0, 0.18, 0.44), 0.1, false)
		"twister":
			# 방귀 회오리: 아래는 좁고 위로 넓어지는 초록 고리들, 둘레에 날리는 잎, 바닥 먼지
			for k in 8:
				var t := k / 7.0
				var r := lerpf(0.1, 0.52, t)
				var ring := Kit.torus(p, r, r + 0.09, Color(0.45, 0.7, 0.25).lerp(Color(0.78, 0.95, 0.5), t), Vector3(0.12 * sin(k * 0.9), -0.62 + k * 0.18, 0), 0.1)
				ring.rotation.x = 0.25
			for t in [[-0.25, -0.75, 0.12], [0.22, -0.74, 0.1], [0, -0.78, 0.14]]:
				Kit.sphere(p, t[2], Color(0.75, 0.68, 0.5), Vector3(t[0], t[1], 0.1), Vector3(1.4, 0.7, 1))
			for k in 3:
				var lf := Kit.sphere(p, 0.08, Color(0.35, 0.65, 0.25), Vector3(-0.68 + k * 0.62, 0.35 - k * 0.3 + (k % 2) * 0.6, 0.2), Vector3(1.6, 0.4, 0.8))
				lf.rotation.z = 0.6 * k
		"bombard":
			# 냄새 폭격: 날개 달린 초록 폭탄 셋이 비스듬히 떨어져요
			for at in [[Vector3(-0.42, 0.32, 0), 0.55], [Vector3(0.38, 0.46, -0.1), 0.48], [Vector3(0.0, -0.3, 0.1), 0.65]]:
				var bm := Node3D.new()
				bm.position = at[0]
				bm.rotation.z = 0.5
				bm.scale = Vector3.ONE * float(at[1])
				p.add_child(bm)
				Kit.sphere(bm, 0.3, Color(0.58, 0.82, 0.28), Vector3.ZERO, Vector3(1, 1.3, 1), 0.15)
				Kit.torus(bm, 0.28, 0.33, Color(1, 0.82, 0.25), Vector3(0, 0.08, 0))
				Kit.cylinder(bm, 0.1, 0.14, 0.2, Color(0.35, 0.45, 0.2), Vector3(0, 0.42, 0))
				for k in 2:
					var fin := _slab(bm, PackedVector2Array([Vector2(-0.3, 0.62), Vector2(0.3, 0.62), Vector2(0.12, 0.38), Vector2(-0.12, 0.38)]), 0.04, Color(1, 0.82, 0.25))
					fin.rotation.y = k * PI / 2.0
				Kit.sphere(bm, 0.07, Color(1, 1, 1), Vector3(-0.12, 0.12, 0.24), Vector3(0.8, 1.4, 0.5), 0.8, false)
				for k in 2:
					Kit.capsule(bm, 0.03, 0.4, Color(1, 1, 1), Vector3(-0.12 + k * 0.24, 0.95, -0.1), false)
		"beans":
			# 콩알탄: 벌어진 콩깍지 속에 동글동글 웃는 완두콩 넷, 하나는 톡 튀어나가요
			var b := Node3D.new()
			b.rotation = Vector3(0.5, 0.0, 0.12)
			b.position = Vector3(-0.06, -0.22, 0)
			p.add_child(b)
			Kit.sphere(b, 1.0, Color(0.38, 0.68, 0.22), Vector3(0, -0.06, 0), Vector3(0.82, 0.16, 0.3))
			for sz in [-1.0, 1.0]:
				var lip := Kit.capsule(b, 0.05, 1.45, Color(0.5, 0.8, 0.3), Vector3(0, 0.02, sz * 0.27))
				lip.rotation.z = PI / 2.0
			Kit.spike(b, 0.05, 0.25, Color(0.35, 0.55, 0.2), Vector3(-0.78, 0.0, 0), Vector3(-1, 0.6, 0))
			for k in 3:
				var c := Vector3(-0.42 + k * 0.34, 0.1, 0)
				Kit.sphere(b, 0.15, Color(0.6, 0.9, 0.32), c, Vector3.ONE, 0.1)
				for sx in [-1.0, 1.0]:
					Kit.sphere(b, 0.025, Color(0.1, 0.06, 0.04), c + Vector3(sx * 0.05, 0.06, 0.13), Vector3.ONE, 0.0, false)
			var fly := Vector3(0.52, 0.5, 0.15)
			Kit.sphere(p, 0.15, Color(0.6, 0.9, 0.32), fly, Vector3.ONE, 0.1)
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.025, Color(0.1, 0.06, 0.04), fly + Vector3(sx * 0.05, 0.03, 0.14), Vector3.ONE, 0.0, false)
			for k in 2:
				Kit.capsule(p, 0.025, 0.22, Color(1, 1, 1), Vector3(0.3 - k * 0.1, 0.26 + k * 0.1, 0.1), false).rotation.z = 0.8
			_sparkle(p, Vector3(0.8, 0.72, 0.1), 0.08, Color(1, 1, 0.6))
		"snowball":
			# 눈덩이: 울퉁불퉁 큰 눈덩이 (방긋 얼굴), 뒤로 굴러온 눈 자국
			Kit.sphere(p, 0.52, Color(0.97, 0.99, 1.0), Vector3(0.18, 0.0, 0), Vector3.ONE, 0.15)
			for k in 7:
				var a := TAU * k / 7.0 + 0.3
				Kit.sphere(p, 0.13, Color(0.9, 0.95, 1.0), Vector3(0.18 + cos(a) * 0.47, sin(a) * 0.47, -0.05), Vector3(1, 1, 0.7), 0.1)
			for t in [[-0.45, -0.42, 0.2], [-0.72, -0.5, 0.15], [-0.92, -0.56, 0.1]]:
				Kit.sphere(p, t[2], Color(0.88, 0.94, 1.0), Vector3(t[0], t[1], 0.05), Vector3(1.4, 0.6, 1))
			_happy_face(p, Vector3(0.18, 0.02, 0.5), 0.1, false)
			_sparkle(p, Vector3(0.7, 0.55, 0.2), 0.1, Color(0.8, 0.95, 1.0))
		"frost":
			# 꽁꽁 파동: 가운데 눈송이에서 퍼지는 얼음 고리 둘, 바깥 고리에 얼음 가시
			var f := Node3D.new()
			f.rotation.x = -0.55
			f.position = Vector3(0, -0.05, 0)
			p.add_child(f)
			_flake(f, 0.3, Color(0.9, 0.97, 1.0), 0.8)
			var r1 := Kit.torus(f, 0.42, 0.5, Color(0.6, 0.85, 1.0), Vector3.ZERO, 0.4)
			r1.rotation.x = PI / 2.0
			var r2 := Kit.torus(f, 0.74, 0.8, Color(0.75, 0.92, 1.0), Vector3.ZERO, 0.4)
			r2.rotation.x = PI / 2.0
			for k in 10:
				var a := TAU * k / 10.0
				_crystal(f, 0.06, 0.24, Color(0.85, 0.97, 1.0), Vector3(cos(a), sin(a), 0) * 0.78, Vector3(cos(a), sin(a), 0.9), 0.4)
		"icicle":
			# 고드름 비: 하늘색 얼음 구름 아래 매달린 고드름 넷, 똑 떨어지는 물방울
			for t in [[0, 0.55, 0.3], [-0.38, 0.48, 0.24], [0.38, 0.5, 0.25], [-0.2, 0.72, 0.22], [0.2, 0.72, 0.22]]:
				Kit.sphere(p, t[2], Color(0.88, 0.95, 1.0), Vector3(t[0], t[1], 0), Vector3.ONE, 0.1)
			var lens := [0.55, 0.85, 0.5, 0.7]
			for k in 4:
				var x := -0.45 + k * 0.3
				_crystal(p, 0.1, lens[k], Color(0.62, 0.88, 1.0), Vector3(x, 0.38, 0.12), Vector3.DOWN, 0.4)
				Kit.box(p, Vector3(0.02, lens[k] * 0.5, 0.02), Color(1, 1, 1), Vector3(x - 0.03, 0.3 - lens[k] * 0.25, 0.2), 0.8, false)
			Kit.sphere(p, 0.06, Color(0.55, 0.85, 1.0), Vector3(-0.15, -0.68, 0.12), Vector3(1, 1.4, 1), 0.6)
			_sparkle(p, Vector3(0.62, -0.25, 0.2), 0.09, Color(0.85, 0.97, 1.0))
		"shard":
			# 얼음 송곳: 네 갈래로 뻗은 각진 얼음 수정 + 가운데 반짝 보석
			var sh := Node3D.new()
			sh.rotation = Vector3(-0.35, 0.3, 0.1)
			p.add_child(sh)
			for k in 4:
				var a := PI / 4.0 + k * PI / 2.0
				var d := Vector3(cos(a), sin(a), 0)
				_crystal(sh, 0.16, 0.66, Color(0.55, 0.85, 1.0), d * 0.1, d, 0.35, 4)
				var glint := Kit.box(sh, Vector3(0.03, 1.0, 0.02), Color(1, 1, 1), Vector3.ZERO, 1.2, false)
				Kit.stretch_between(glint, d * 0.22 + Vector3(0, 0, 0.12), d * 0.6 + Vector3(0, 0, 0.04))
			Kit.sphere(sh, 0.17, Color(0.85, 0.97, 1.0), Vector3.ZERO, Vector3(1, 1, 0.7), 0.9, false)
		"blizzard":
			# 눈송이: 가지 여섯 개에 작은 V 가지, 가운데 육각형
			_flake(p, 0.82, Color(0.88, 0.96, 1.0), 0.5)
		"iceway":
			# 꽁꽁 빙판길: 반들반들 하늘색 빙판, 반짝 줄, 미끄러지는 꼬마 똥
			var w := Node3D.new()
			w.rotation.x = -0.75
			w.position = Vector3(0, -0.25, 0)
			p.add_child(w)
			var blob := PackedVector2Array()
			for k in 14:
				var a := TAU * k / 14.0
				blob.append(Vector2(cos(a) * (0.85 + 0.06 * sin(k * 2.3)), sin(a) * (0.55 + 0.05 * cos(k * 1.7))))
			_slab(w, blob, 0.12, Color(0.68, 0.9, 1.0), Vector3.ZERO, Vector3.ZERO, 0.35)
			for k in 3:
				var sh := Kit.box(w, Vector3(0.36 - k * 0.1, 0.04, 0.02), Color(1, 1, 1), Vector3(-0.35 + k * 0.08, 0.15 - k * 0.12, 0.07), 1.0, false)
				sh.rotation.z = 0.5
			for k in 4:
				var a := TAU * k / 4.0 + 0.5
				_crystal(w, 0.06, 0.2, Color(0.88, 0.98, 1.0), Vector3(cos(a) * 0.8, sin(a) * 0.5, 0.04), Vector3(0, 0, 1), 0.4)
			var pp := Node3D.new()
			pp.position = Vector3(0.3, -0.2, 0.15)
			pp.rotation.z = -0.4
			p.add_child(pp)
			_poop(pp, 0.32, POOP)
			for sx in [-1.0, 1.0]:
				Kit.sphere(pp, 0.04, Color(1, 1, 1), Vector3(sx * 0.07, 0.15, 0.18), Vector3.ONE, 0.0, false)
			for k in 2:
				Kit.capsule(p, 0.02, 0.22, Color(1, 1, 1), Vector3(0.62, -0.05 + k * 0.1, 0.1), false).rotation.z = PI / 2.0
		"boulder":
			# 굴러가는 바위: 울퉁불퉁 둥근 바위, 금 간 자국, 꼭대기 이끼, 뒤로 흙먼지
			Kit.sphere(p, 0.55, Color(0.6, 0.57, 0.54), Vector3(0.1, 0.0, 0), Vector3(1.05, 0.92, 1))
			for t in [[0.35, 0.28, 0.25, 0.52], [-0.25, -0.2, 0.28, 0.5], [0.4, -0.3, 0.22, 0.58]]:
				Kit.sphere(p, t[2], Color(t[3], t[3] * 0.96, t[3] * 0.93), Vector3(t[0], t[1], 0.25))
			var crack := [Vector3(-0.05, 0.38, 0.5), Vector3(0.05, 0.18, 0.55), Vector3(-0.05, 0.02, 0.56), Vector3(0.08, -0.15, 0.53)]
			for i in 3:
				var seg := Kit.box(p, Vector3(0.04, 1.0, 0.03), Color(0.3, 0.28, 0.27), Vector3.ZERO, 0.0, false)
				Kit.stretch_between(seg, crack[i], crack[i + 1])
			Kit.sphere(p, 0.28, Color(0.4, 0.68, 0.28), Vector3(0.05, 0.48, 0), Vector3(1.3, 0.35, 1))
			for t in [[-0.55, -0.48, 0.16], [-0.78, -0.5, 0.12], [-0.95, -0.42, 0.08]]:
				Kit.sphere(p, t[2], Color(0.82, 0.72, 0.55), Vector3(t[0], t[1], 0.1), Vector3.ONE, 0.0, false)
			for k in 2:
				var ln := Kit.capsule(p, 0.025, 0.3, Color(1, 1, 1), Vector3(-0.62, 0.15 - k * 0.2, 0.05), false)
				ln.rotation.z = PI / 2.0
		"quake":
			# 쿵쿵 지진: 풀 덮인 땅이 지그재그로 쩍 갈라지고, 흙덩이와 돌이 튀어요
			var q := Node3D.new()
			q.rotation.x = 0.4
			q.position = Vector3(0, -0.35, 0)
			p.add_child(q)
			for sx in [-1.0, 1.0]:
				var half := Node3D.new()
				half.position = Vector3(sx * 0.42, 0.05 if sx < 0 else -0.04, 0)
				half.rotation.z = -sx * 0.14
				q.add_child(half)
				Kit.box(half, Vector3(0.72, 0.3, 0.8), Color(0.55, 0.38, 0.22), Vector3.ZERO)
				Kit.box(half, Vector3(0.74, 0.08, 0.82), Color(0.42, 0.7, 0.3), Vector3(0, 0.17, 0))
			var zz := PackedVector2Array([Vector2(-0.06, 0.4), Vector2(0.06, 0.1), Vector2(-0.05, -0.15), Vector2(0.06, -0.4), Vector2(0.12, -0.4), Vector2(0.02, -0.15), Vector2(0.12, 0.1), Vector2(0.0, 0.4)])
			_slab(q, zz, 0.02, Color(0.15, 0.08, 0.05), Vector3(0, 0.2, 0), Vector3(-PI / 2.0, 0, 0), 0.0, false)
			for t in [[-0.15, 0.5, 0.1], [0.18, 0.62, 0.08], [0.02, 0.85, 0.06], [-0.3, 0.75, 0.07]]:
				var rk := Kit.box(p, Vector3(t[2], t[2], t[2]) * 1.6, Color(0.6, 0.55, 0.5), Vector3(t[0], t[1] - 0.3, 0.2))
				rk.rotation = Vector3(0.5, 0.7, 0.3)
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.13, Color(0.85, 0.75, 0.58), Vector3(sx * 0.18, -0.12, 0.3), Vector3.ONE, 0.0, false)
			for k in 3:
				var ln := Kit.box(p, Vector3(0.05, 0.22, 0.03), Color(1, 0.85, 0.3), Vector3(-0.35 + k * 0.35, 0.55 + (k % 2) * 0.12, 0), 0.6, false)
				ln.rotation.z = 0.5 - k * 0.5
		"gravel":
			# 자갈 던지기: 매끈한 자갈 무더기 + 휙 날아가는 자갈 셋
			var cols := [Color(0.62, 0.6, 0.57), Color(0.72, 0.66, 0.56), Color(0.5, 0.49, 0.48), Color(0.78, 0.74, 0.68), Color(0.58, 0.54, 0.5)]
			var at := [Vector3(-0.5, -0.55, 0), Vector3(-0.15, -0.58, 0.1), Vector3(0.22, -0.55, 0), Vector3(-0.32, -0.32, 0.05), Vector3(0.02, -0.33, 0.05)]
			for i in 5:
				Kit.sphere(p, 0.2, cols[i], at[i], Vector3(1.25, 0.75, 1))
				Kit.sphere(p, 0.05, Color(1, 1, 1), at[i] + Vector3(-0.08, 0.08, 0.17), Vector3(1.4, 0.7, 0.5), 0.6, false)
			for k in 3:
				var c := Vector3(0.15 + k * 0.28, 0.0 + k * 0.25, 0.1)
				Kit.sphere(p, 0.13 - k * 0.015, cols[(k + 1) % 5], c, Vector3(1.2, 0.85, 1))
				Kit.capsule(p, 0.022, 0.24, Color(1, 1, 1), c + Vector3(-0.22, -0.15, -0.05), false).rotation.z = PI / 2.0 + 0.6
		"stomp":
			# 쿵쿵 발구르기: 땅에 쿵! 찍힌 커다란 발자국(발바닥+발가락 셋), 퍼지는 충격 고리, 갈라진 금, 흙먼지
			var g := Node3D.new()
			g.rotation.x = -0.75
			g.position = Vector3(0, -0.1, 0)
			p.add_child(g)
			var dirt := PackedVector2Array()
			for k in 16:
				var a := TAU * k / 16.0
				dirt.append(Vector2(cos(a), sin(a)) * (0.86 + 0.05 * sin(k * 2.7)))
			_slab(g, dirt, 0.14, Color(0.62, 0.46, 0.3))
			var ring := Kit.torus(g, 0.66, 0.76, Color(1, 0.82, 0.35), Vector3(0, 0, 0.08), 0.5, false)
			ring.rotation.x = PI / 2.0
			Kit.sphere(g, 0.27, Color(0.36, 0.25, 0.16), Vector3(0, -0.12, 0.06), Vector3(0.95, 1.3, 0.2), 0.0, false)
			for k in 3:
				Kit.sphere(g, 0.1, Color(0.36, 0.25, 0.16), Vector3(-0.2 + k * 0.2, 0.33 + (0.05 if k == 1 else 0.0), 0.06), Vector3(1, 1.15, 0.2), 0.0, false)
			for k in 5:
				var a := TAU * k / 5.0 + 0.4
				var cr := Kit.box(g, Vector3(0.035, 0.24, 0.02), Color(0.3, 0.2, 0.12), Vector3(cos(a), sin(a), 0) * 0.5 + Vector3(0, 0, 0.075), 0.0, false)
				cr.rotation.z = a - PI / 2.0
			for k in 6:
				var a := TAU * k / 6.0 + 0.2
				Kit.sphere(g, 0.12 + (k % 2) * 0.04, Color(0.88, 0.78, 0.6), Vector3(cos(a) * 0.82, sin(a) * 0.82, 0.12), Vector3.ONE, 0.0, false)
			for k in 3:
				var ln := Kit.capsule(p, 0.03, 0.3, Color(1, 0.88, 0.4), Vector3(-0.4 + k * 0.4, 0.55 + (k % 2) * 0.12, 0.1), false)
				ln.rotation.z = (k - 1) * -0.35
		"spikes":
			# 돌가시 길: 땅에서 솟은 각진 돌가시 넷 (끝은 밝은 색), 발치에 돌 부스러기
			Kit.sphere(p, 0.85, Color(0.55, 0.4, 0.25), Vector3(0, -0.62, 0), Vector3(1, 0.18, 0.55))
			var hs := [0.6, 0.95, 0.75, 0.5]
			for k in 4:
				var base := Vector3(-0.55 + k * 0.37, -0.58, 0.05 * (k % 2))
				var d := Vector3(-0.15 + k * 0.1, 1, 0).normalized()
				_crystal(p, 0.19, hs[k], Color(0.58, 0.55, 0.52), base, d, 0.0, 5)
				_crystal(p, 0.08, hs[k] * 0.28, Color(0.85, 0.82, 0.78), base + d * hs[k] * 0.72, d, 0.0, 5)
				Kit.sphere(p, 0.07, Color(0.5, 0.47, 0.45), base + Vector3(0.14, 0.02, 0.12))
		"meteor":
			# 운석: 구멍 송송 바위가 활활 타는 불꼬리를 달고 비스듬히 떨어져요
			var dir := Vector3(-1.0, 1.0, -0.2).normalized()
			var rock := Vector3(0.3, -0.3, 0.1)
			# 불꼬리: 바깥 빨강, 가운데 주황, 속 노랑 원뿔 셋 + 옆으로 날름거리는 작은 불꽃
			for layer in [[0.35, 1.05, Color(1, 0.3, 0.12), -0.05, 1.2], [0.25, 0.8, Color(1, 0.6, 0.15), 0.03, 1.5], [0.14, 0.55, Color(1, 0.93, 0.5), 0.08, 2.0]]:
				var fl := Kit.spike(p, float(layer[0]), float(layer[1]), layer[2], rock + Vector3(0, 0, float(layer[3])), dir, false)
				fl.material_override = Kit.mat(layer[2], float(layer[4]), 0.55, false, false)
			for sd in [-1.0, 1.0]:
				var side: Vector3 = (dir + Vector3(dir.y, -dir.x, 0) * sd * 0.45).normalized()
				var tg := Kit.spike(p, 0.13, 0.5, Color(1, 0.45, 0.12), rock + dir * 0.2 + Vector3(dir.y, -dir.x, 0) * sd * 0.18 + Vector3(0, 0, -0.15), side, false)
				tg.material_override = Kit.mat(Color(1, 0.45, 0.12), 1.3, 0.55, false, false)
			Kit.sphere(p, 0.36, Color(0.45, 0.36, 0.3), rock)
			Kit.sphere(p, 0.2, Color(0.5, 0.4, 0.33), rock + Vector3(0.12, -0.1, 0.18))
			for t in [[0.12, 0.14, 0.08], [-0.13, -0.05, 0.07], [0.02, -0.2, 0.05]]:
				Kit.sphere(p, t[2], Color(0.28, 0.2, 0.16), rock + Vector3(t[0], t[1], 0.33), Vector3(1, 1, 0.4), 0.0, false)
			for k in 4:
				_sparkle(p, rock + Vector3(-0.45 + k * 0.3, 0.2 + (k % 2) * 0.45, 0.3), 0.06, Color(1, 0.85, 0.35))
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
		"barbell":
			# 아령 던지기: 가운데 쇠 막대 + 양쪽 묵직한 쇠 원판 (휙 날아가는 속도선)
			var bar := Kit.cylinder(p, 0.07, 0.07, 1.3, Color(0.78, 0.8, 0.86), Vector3(0, 0, 0), 0.0)
			bar.rotation.z = PI / 2.0
			for sx in [-1.0, 1.0]:
				var big := Kit.cylinder(p, 0.36, 0.36, 0.2, Color(0.32, 0.34, 0.42), Vector3(sx * 0.46, 0, 0))
				big.rotation.z = PI / 2.0
				var small := Kit.cylinder(p, 0.26, 0.26, 0.16, Color(0.5, 0.52, 0.6), Vector3(sx * 0.62, 0, 0))
				small.rotation.z = PI / 2.0
			for k in 2:
				Kit.box(p, Vector3(0.5, 0.04, 0.03), Color(1, 1, 1), Vector3(-0.1 - k * 0.25, 0.5 - k * 0.2, -0.3), 0.6, false)
		"poopshot":    # 새총 총알: 눈 달린 작은 똥 (날아가는 모양)
			_poop(p, 0.8, POOP, Vector3(0, -0.5, 0))
			for sx in [-1.0, 1.0]:
				Kit.sphere(p, 0.09, Color(1, 1, 1), Vector3(sx * 0.17, 0.0, 0.42))
		"trait_kid", "trait_runny", "trait_gassy", "trait_icy", "trait_rock", "trait_prince", "trait_ddonggun", "trait_ddongyeon":
			# 캐릭터 특성: 그 똥 캐릭터 모형 + 반짝이 별
			var h := HeroModels.make(id.trim_prefix("trait_"))
			h.position = Vector3(0, -0.9, 0)
			h.scale = Vector3.ONE * 1.05
			p.add_child(h)
			Kit.sphere(p, 0.1, GOLD, Vector3(0.65, 0.65, 0.2), Vector3.ONE, 1.8, false)
			Kit.sphere(p, 0.07, GOLD, Vector3(-0.7, 0.4, 0.2), Vector3.ONE, 1.8, false)
		_:
			_poop(p, 0.8, POOP, Vector3(0, -0.5, 0))


## 두께 있는 납작한 판 (종이 날개, 번개, 별). poly는 XY 평면의 점이고 두께는 Z쪽이에요.
static func _slab(p: Node3D, poly: PackedVector2Array, depth: float, col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, emission := 0.0, ink := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := depth * 0.5
	var tris := Geometry2D.triangulate_polygon(poly)
	for i in range(0, tris.size(), 3):
		var a := poly[tris[i]]
		var b := poly[tris[i + 1]]
		var c := poly[tris[i + 2]]
		_face(st, Vector3(a.x, a.y, h), Vector3(b.x, b.y, h), Vector3(c.x, c.y, h), Vector3.BACK)
		_face(st, Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(c.x, c.y, -h), Vector3.FORWARD)
	var n := poly.size()
	var ccw := _area(poly) > 0.0
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var e := b - a
		var out2 := Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)
		var nn := Vector3(out2.x, out2.y, 0).normalized()
		var a0 := Vector3(a.x, a.y, h)
		var b0 := Vector3(b.x, b.y, h)
		var a1 := Vector3(a.x, a.y, -h)
		var b1 := Vector3(b.x, b.y, -h)
		_face(st, a0, b0, b1, nn)
		_face(st, a0, b1, a1, nn)
	st.index()    # 투사체로 구울 때(view3d_survivor._part) 번호 목록이 있어야 해요
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kit.mat(col, emission, 0.55, false, ink)
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5


## 세모 하나를 n 쪽을 보게 붙여요 (Godot 앞면은 시계 방향)
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for q in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(q)


static func _star(points: int, r_out: float, r_in: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := PI / 2.0 + PI * i / points
		var r := r_out if i % 2 == 0 else r_in
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


static func _heart(s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		out.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * s / 16.0)
	return out


## 반짝이 (네 갈래 별)
static func _sparkle(p: Node3D, pos: Vector3, s: float, col: Color) -> void:
	_slab(p, _star(4, s, s * 0.32), s * 0.25, col, pos, Vector3.ZERO, 1.2, false)


## 각진 얼음·돌 수정 (면이 sides개인 뾰족 원뿔). 끝이 dir 쪽을 봐요.
static func _crystal(p: Node3D, r: float, length: float, col: Color, pos: Vector3, dir: Vector3, emission := 0.0, sides := 6) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = length
	m.radial_segments = sides
	m.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Kit.mat(col, emission)
	mi.basis = Kit.basis_along(dir)
	mi.position = pos + dir.normalized() * length * 0.5
	p.add_child(mi)
	return mi


## 눈송이: 가지 여섯 개, 가지마다 V 잔가지 둘, 가운데 육각형 (XY 평면)
static func _flake(p: Node3D, r: float, col: Color, emission: float) -> void:
	var hexa := PackedVector2Array()
	for k in 6:
		hexa.append(Vector2(cos(TAU * k / 6.0), sin(TAU * k / 6.0)) * r * 0.2)
	_slab(p, hexa, r * 0.08, col, Vector3.ZERO, Vector3.ZERO, emission)
	var w := r * 0.09
	for k in 6:
		var a := PI / 2.0 + TAU * k / 6.0
		var arm := Node3D.new()
		arm.rotation.z = a - PI / 2.0
		p.add_child(arm)
		Kit.box(arm, Vector3(w, r, w * 0.7), col, Vector3(0, r * 0.5, 0), emission)
		for t in [[0.55, 0.32], [0.8, 0.2]]:
			for sx in [-1.0, 1.0]:
				var tw := Kit.box(arm, Vector3(w * 0.8, r * t[1], w * 0.6), col, Vector3(0, r * t[0], 0), emission)
				tw.rotation.z = sx * 0.8
				tw.translate_object_local(Vector3(0, r * t[1] * 0.5, 0))
		Kit.sphere(arm, w * 0.9, col.lightened(0.2), Vector3(0, r, 0), Vector3.ONE, emission + 0.3, false)


## 귀여운 얼굴: 반짝 눈 둘 + 볼터치. closed면 꼭 감은 > < 눈
static func _happy_face(p: Node3D, c: Vector3, s: float, closed: bool) -> void:
	for sx in [-1.0, 1.0]:
		if closed:
			for k in [-1.0, 1.0]:
				var ln := Kit.box(p, Vector3(s * 0.9, s * 0.22, s * 0.2), Color(0.12, 0.08, 0.06), c + Vector3(sx * s * 1.4, k * s * 0.22, 0), 0.0, false)
				ln.rotation.z = -sx * k * 0.5
		else:
			Kit.eye(p, c + Vector3(sx * s * 1.4, s * 0.3, 0), s * 0.75)
		Kit.blush(p, c + Vector3(sx * s * 2.4, -s * 0.5, -s * 0.1), s * 0.5)
	var mouth := Kit.torus(p, s * 0.18, s * 0.34, Color(0.45, 0.12, 0.12), c + Vector3(0, -s * 0.75, 0), 0.0, false)
	mouth.rotation.x = PI / 2.0
