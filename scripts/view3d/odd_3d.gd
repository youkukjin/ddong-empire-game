extends Node3D
## 오늘의 황당 규칙 3D 그림 (2026-12-29, 직접 만든 모양). 웃는 똥 마스코트 + 규칙마다 다른 소품이 천천히 돌아요.
## 소품: 왕방귀=초록 방귀 구름 / 꼬마나라=작은 똥 뒤의 거대 똥 / 미끌미끌=얼음판 / 똥비=하늘에서 떨어지는 아이템 /
##       느릿느릿=커다란 시계 / 잔칫날=파티 모자와 황금 구슬 / 쓱싹=빗자루와 먼지. 다른 3D 모델처럼 kit3d 도우미로만 만들어요.
const Kit := preload("res://scripts/view3d/kit3d.gd")
const BROWN := Color(0.62, 0.4, 0.22)
const BROWN_LIGHT := Color(0.72, 0.48, 0.28)

var _t := 0.0
var _id := "kingfart"
var _spin: Node3D = null
var _bits: Array = []


## 똥 마스코트 (몸 세 겹 + 눈 + 볼터치 + 웃는 입)
static func mascot(parent: Node3D, scale_mul := 1.0, col := BROWN) -> Node3D:
	var m := Node3D.new()
	m.scale = Vector3.ONE * scale_mul
	parent.add_child(m)
	Kit.sphere(m, 0.95, col.darkened(0.05), Vector3(0, 0.55, 0), Vector3(1.0, 0.62, 1.0))
	Kit.sphere(m, 0.7, col, Vector3(0, 1.15, 0), Vector3(1.0, 0.68, 1.0))
	Kit.sphere(m, 0.44, col.lightened(0.06), Vector3(0, 1.62, 0), Vector3(1.0, 0.72, 1.0))
	Kit.cylinder(m, 0.0, 0.2, 0.4, col.lightened(0.1), Vector3(0, 1.98, 0))    # 꼭대기 꼬불꼬불
	Kit.eye(m, Vector3(-0.22, 1.2, 0.58), 0.13)
	Kit.eye(m, Vector3(0.22, 1.2, 0.58), 0.13)
	Kit.blush(m, Vector3(-0.42, 1.06, 0.55), 0.09)
	Kit.blush(m, Vector3(0.42, 1.06, 0.55), 0.09)
	Kit.box(m, Vector3(0.22, 0.05, 0.05), Color(0.35, 0.18, 0.12), Vector3(0, 1.02, 0.66))    # 입
	return m


func setup(id: String) -> void:
	_id = id
	_spin = Node3D.new()
	add_child(_spin)
	match id:
		"kingfart":
			mascot(_spin, 0.9)
			for i in 7:    # 초록 방귀 구름이 몽글몽글 퍼져요
				var a := float(i) * TAU / 7.0
				var c := Kit.sphere(_spin, 0.55 + 0.1 * float(i % 3), Color(0.72, 0.88, 0.45), Vector3(sin(a) * 1.5, 0.5 + 0.2 * float(i % 2), cos(a) * 1.5 - 0.2), Vector3(1, 0.8, 1), 0.15)
				_bits.append(c)
		"tiny":
			mascot(_spin, 1.7).position = Vector3(0, 0, -1.2)    # 거대 똥
			var s := mascot(_spin, 0.4, Color(0.8, 0.55, 0.3))
			s.position = Vector3(0.9, 0, 1.3)    # 작은 나
		"slippery":
			Kit.box(_spin, Vector3(3.6, 0.3, 3.0), Color(0.62, 0.84, 1.0), Vector3(0, 0.1, 0), 0.25)
			Kit.box(_spin, Vector3(3.2, 0.06, 2.6), Color(0.9, 0.97, 1.0), Vector3(0, 0.28, 0), 0.4)
			var m := mascot(_spin, 0.8)
			m.position = Vector3(0, 0.3, 0)
			m.rotation.z = 0.25
			_bits.append(m)
		"rain":
			mascot(_spin, 0.8).position = Vector3(0, 0, 0.3)
			var cols := [Color(0.95, 0.3, 0.35), Color(0.35, 0.6, 0.95), Color(1.0, 0.82, 0.25), Color(0.5, 0.85, 0.45), Color(0.85, 0.5, 0.9)]
			for i in 5:
				var d := Kit.sphere(_spin, 0.26, cols[i], Vector3(-1.5 + float(i) * 0.75, 2.6 - float(i % 3) * 0.5, -0.4 + float(i % 2) * 0.8), Vector3.ONE, 0.5)
				d.set_meta("y0", d.position.y)
				d.set_meta("ph", float(i) * 1.3)
				_bits.append(d)
		"slow":
			mascot(_spin, 0.8).position = Vector3(-0.9, 0, 0.3)
			var clock := Node3D.new()
			clock.position = Vector3(1.2, 1.5, 0)
			_spin.add_child(clock)
			Kit.cylinder(clock, 1.0, 1.0, 0.28, Color(0.98, 0.95, 0.88), Vector3.ZERO).rotation.x = PI / 2.0
			Kit.torus(clock, 0.92, 1.08, Color(0.85, 0.35, 0.3), Vector3(0, 0, 0.0)).rotation.x = PI / 2.0
			Kit.box(clock, Vector3(0.1, 0.62, 0.06), Color(0.3, 0.2, 0.15), Vector3(0, 0.3, 0.2))
			var hand := Kit.box(clock, Vector3(0.08, 0.45, 0.06), Color(0.3, 0.2, 0.15), Vector3(0.18, 0.0, 0.2))
			hand.rotation.z = -1.1
			_bits.append(hand)
		"feast":
			var m := mascot(_spin, 0.9)
			Kit.cylinder(m, 0.0, 0.4, 0.8, Color(0.95, 0.4, 0.55), Vector3(0, 2.15, 0))    # 파티 모자
			Kit.sphere(m, 0.1, Color(1.0, 0.85, 0.3), Vector3(0, 2.6, 0), Vector3.ONE, 0.5)
			for i in 6:
				var a := float(i) * TAU / 6.0
				var g := Kit.sphere(_spin, 0.2, Color(1.0, 0.82, 0.25), Vector3(sin(a) * 1.7, 0.6 + 0.5 * float(i % 2), cos(a) * 1.7), Vector3.ONE, 0.6)
				g.set_meta("ph", float(i))
				_bits.append(g)
		"sweep":
			mascot(_spin, 0.8).position = Vector3(-0.8, 0, 0)
			var br := Node3D.new()
			br.position = Vector3(1.3, 0.2, 0)
			br.rotation.z = -0.35
			_spin.add_child(br)
			Kit.cylinder(br, 0.06, 0.06, 2.4, Color(0.7, 0.5, 0.3), Vector3(0, 1.2, 0))
			Kit.box(br, Vector3(0.9, 0.55, 0.3), Color(1.0, 0.85, 0.35), Vector3(0, 0.1, 0))
			for i in 4:
				var d := Kit.sphere(_spin, 0.14, Color(0.85, 0.8, 0.72), Vector3(0.2 + float(i) * 0.3, 0.2, 0.9), Vector3.ONE)
				d.set_meta("ph", float(i))
				_bits.append(d)


func _process(delta: float) -> void:
	_t += delta
	if _spin == null:
		return
	_spin.rotation.y = sin(_t * 0.8) * 0.5
	for b in _bits:
		if not is_instance_valid(b):
			continue
		var ph: float = float(b.get_meta("ph", 0.0))
		match _id:
			"kingfart":
				b.scale = Vector3(1, 0.8, 1) * (1.0 + 0.12 * sin(_t * 2.0 + b.position.x))
			"slippery":
				b.position.x = sin(_t * 1.6) * 0.9
				b.rotation.z = 0.25 * cos(_t * 1.6)
			"rain":
				var y0: float = float(b.get_meta("y0"))
				b.position.y = y0 - fposmod(_t * 1.2 + ph, 2.4) + 0.2
			"slow":
				b.rotation.z = -1.1 - _t * 0.3
			"feast":
				b.position.y = 0.9 + 0.35 * sin(_t * 2.2 + ph)
			"sweep":
				b.position.x = 0.2 + fposmod(_t * 0.5 + ph * 0.3, 1.4)
				b.scale = Vector3.ONE * (1.0 - fposmod(_t * 0.5 + ph * 0.3, 1.4) / 1.8)
