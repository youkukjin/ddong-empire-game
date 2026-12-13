extends RefCounted
## 코믹 부적 6가지의 3D 모양 (2026-12-06). 부적 창에서 빙글 돌아요. 글자 대신 모습으로 보여 줘요.
const Kit := preload("res://scripts/view3d/kit3d.gd")


static func make(id: String) -> Node3D:
	var n := Node3D.new()
	match id:
		"tissue":    # 휴지 롤 + 한 칸 늘어진 휴지
			Kit.cylinder(n, 0.5, 0.5, 0.7, Color(0.97, 0.97, 1.0), Vector3(0, 0.35, 0), 0.3)
			Kit.cylinder(n, 0.18, 0.18, 0.74, Color(0.82, 0.66, 0.45), Vector3(0, 0.35, 0))
			Kit.box(n, Vector3(0.4, 0.55, 0.03), Color(1, 1, 1), Vector3(0.45, 0.15, 0.3), 0.3)
		"plunger":    # 황금 뚫어뻥
			Kit.cylinder(n, 0.07, 0.07, 1.1, Color(0.85, 0.6, 0.25), Vector3(0, 0.85, 0))
			var cup := Kit.sphere(n, 0.55, Color(1.0, 0.68, 0.08), Vector3(0, 0.3, 0), Vector3(1, 0.7, 1), 0.7)
			cup.material_override = Kit.mat(Color(1.0, 0.68, 0.08), 0.7, 0.3)
			Kit.sphere(n, 0.12, Color(1, 0.95, 0.6), Vector3(0.2, 0.55, 0.3), Vector3.ONE, 2.0, false)    # 반짝
		"signal":    # 황금 후광을 쓴 똥
			Kit.sphere(n, 0.5, Color(0.5, 0.3, 0.15), Vector3(0, 0.25, 0), Vector3(1.2, 0.6, 1.2))
			Kit.sphere(n, 0.38, Color(0.55, 0.33, 0.17), Vector3(0, 0.55, 0), Vector3(1.1, 0.65, 1.1))
			Kit.sphere(n, 0.24, Color(0.6, 0.36, 0.18), Vector3(0, 0.82, 0))
			_torus(n, Color(1, 0.85, 0.3), 0.3, 0.55, Vector3(0, 1.3, 0))
		"bidet":    # 비데 노즐과 물줄기
			Kit.box(n, Vector3(0.9, 0.35, 0.6), Color(0.95, 0.96, 1.0), Vector3(-0.2, 0.25, 0), 0.2)
			Kit.cylinder(n, 0.09, 0.09, 0.55, Color(0.75, 0.8, 0.9), Vector3(0.35, 0.3, 0))
			(n.get_child(n.get_child_count() - 1) as Node3D).rotation.z = PI / 2.0
			for i in 4:
				Kit.sphere(n, 0.1, Color(0.5, 0.82, 1.0), Vector3(0.75 + i * 0.28, 0.32 - i * 0.04 + (i % 2) * 0.08, 0), Vector3.ONE, 1.4, false)
		"freshener":    # 방향제 스프레이 병
			Kit.cylinder(n, 0.3, 0.3, 0.9, Color(0.6, 0.95, 0.75), Vector3(0, 0.45, 0), 0.3)
			Kit.cylinder(n, 0.2, 0.3, 0.2, Color(0.95, 0.95, 1.0), Vector3(0, 1.0, 0))
			Kit.cylinder(n, 0.1, 0.1, 0.16, Color(0.95, 0.5, 0.65), Vector3(0, 1.17, 0))
			for i in 3:
				Kit.sphere(n, 0.07, Color(1, 1, 1), Vector3(-0.35 - i * 0.12, 1.1 + i * 0.12, 0.1 * i), Vector3.ONE, 2.0, false)
		"clover":    # 네잎클로버 + 가운데 똥
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4.0
				Kit.sphere(n, 0.34, Color(0.4, 0.85, 0.35), Vector3(cos(a) * 0.36, 0.3, sin(a) * 0.36), Vector3(1, 0.4, 1), 0.2)
			Kit.sphere(n, 0.22, Color(0.5, 0.3, 0.15), Vector3(0, 0.4, 0), Vector3(1, 0.8, 1))
			Kit.cylinder(n, 0.05, 0.05, 0.6, Color(0.3, 0.6, 0.25), Vector3(0, -0.15, 0.45))
		"toothbrush":    # 칫솔과 치약 거품
			Kit.box(n, Vector3(0.14, 1.1, 0.12), Color(0.5, 0.85, 1.0), Vector3(0, 0.55, 0), 0.2)
			Kit.box(n, Vector3(0.3, 0.3, 0.14), Color(1, 1, 1), Vector3(0.08, 1.2, 0), 0.3)
			for i in 4:
				Kit.sphere(n, 0.06, Color(1, 0.5, 0.6), Vector3(0.0 + i * 0.07, 1.38, 0.08), Vector3(0.6, 1.4, 0.6))
			for i in 3:
				Kit.sphere(n, 0.1 + i * 0.02, Color(1, 1, 1), Vector3(0.35 + i * 0.1, 1.0 + i * 0.15, 0.1), Vector3.ONE, 0.6, false)
		"slipper":    # 삼선 슬리퍼
			Kit.sphere(n, 0.55, Color(1.0, 0.6, 0.35), Vector3(0, 0.12, 0), Vector3(0.9, 0.25, 1.5))
			Kit.sphere(n, 0.34, Color(1.0, 0.85, 0.3), Vector3(0, 0.3, 0.3), Vector3(1.2, 0.5, 0.8))
			Kit.sphere(n, 0.12, Color(1, 1, 1), Vector3(0.18, 0.45, 0.25), Vector3.ONE, 0.5)
		"helmet":    # 노란 안전모
			Kit.sphere(n, 0.58, Color(1.0, 0.85, 0.2), Vector3(0, 0.35, 0), Vector3(1, 0.8, 1), 0.2)
			Kit.cylinder(n, 0.75, 0.75, 0.08, Color(1.0, 0.8, 0.15), Vector3(0, 0.12, 0))
			Kit.box(n, Vector3(0.1, 0.5, 0.5), Color(1.0, 0.75, 0.1), Vector3(0, 0.62, 0))
			Kit.sphere(n, 0.1, Color(1, 1, 1), Vector3(0, 0.45, 0.55), Vector3.ONE, 0.5)
		"pacifier":    # 분홍 쪽쪽이
			Kit.torus(n, 0.12, 0.28, Color(1.0, 0.7, 0.85), Vector3(0, 0.75, 0))
			Kit.sphere(n, 0.4, Color(1.0, 0.8, 0.9), Vector3(0, 0.35, 0), Vector3(1.3, 0.35, 0.9), 0.3)
			Kit.cylinder(n, 0.1, 0.16, 0.4, Color(1.0, 0.92, 0.7), Vector3(0, 0.1, 0.25))
			Kit.sphere(n, 0.2, Color(1.0, 0.92, 0.7), Vector3(0, 0.0, 0.5))
		"bell":    # 황금 방귀 종
			Kit.sphere(n, 0.5, Color(1.0, 0.82, 0.3), Vector3(0, 0.45, 0), Vector3(1, 1.0, 1), 0.7)
			Kit.cylinder(n, 0.52, 0.6, 0.12, Color(1.0, 0.75, 0.2), Vector3(0, 0.02, 0), 0.5)
			Kit.sphere(n, 0.14, Color(0.7, 0.5, 0.2), Vector3(0, -0.1, 0))
			Kit.torus(n, 0.04, 0.14, Color(0.9, 0.7, 0.2), Vector3(0, 1.0, 0))
		"mirror":    # 손거울
			Kit.torus(n, 0.1, 0.5, Color(1.0, 0.6, 0.75), Vector3(0, 0.75, 0)).rotation.x = PI / 2
			Kit.cylinder(n, 0.4, 0.4, 0.06, Color(0.85, 0.95, 1.0), Vector3(0, 0.75, 0), 0.8).rotation.x = PI / 2
			Kit.cylinder(n, 0.07, 0.07, 0.6, Color(1.0, 0.6, 0.75), Vector3(0, 0.1, 0))
			Kit.sphere(n, 0.1, Color(1, 1, 1), Vector3(0.15, 0.9, 0.1), Vector3.ONE, 2.0, false)
		"honey":    # 꿀단지
			Kit.sphere(n, 0.55, Color(0.8, 0.5, 0.25), Vector3(0, 0.45, 0), Vector3(1, 0.95, 1))
			Kit.cylinder(n, 0.3, 0.3, 0.12, Color(0.65, 0.4, 0.2), Vector3(0, 0.95, 0))
			Kit.sphere(n, 0.32, Color(1.0, 0.75, 0.2), Vector3(0, 1.0, 0), Vector3(1, 0.3, 1), 0.8)
			Kit.sphere(n, 0.09, Color(1.0, 0.8, 0.25), Vector3(0.45, 0.6, 0.3), Vector3(0.8, 1.6, 0.8), 0.8)
		"dice":    # 주사위
			var d := Kit.box(n, Vector3(0.8, 0.8, 0.8), Color(0.97, 0.4, 0.4), Vector3(0, 0.45, 0), 0.2)
			d.rotation = Vector3(0.5, 0.6, 0.2)
			for k in [Vector3(0, 0.45, 0.42), Vector3(0.21, 0.66, 0.42), Vector3(-0.21, 0.24, 0.42), Vector3(0.0, 0.9, 0.0)]:
				var dot := Kit.sphere(n, 0.08, Color(1, 1, 1), k, Vector3(1, 1, 0.4), 0.4)
				dot.rotation = d.rotation
		"crown":    # 작은 금빛 왕관
			Kit.cylinder(n, 0.45, 0.4, 0.4, Color(1.0, 0.82, 0.25), Vector3(0, 0.3, 0), 0.6)
			for i in 5:
				var a := TAU * i / 5.0
				Kit.spike(n, 0.1, 0.4, Color(1.0, 0.85, 0.3), Vector3(cos(a) * 0.38, 0.5, sin(a) * 0.38), Vector3.UP)
				Kit.sphere(n, 0.07, Color(0.9, 0.2, 0.3), Vector3(cos(a) * 0.38, 0.95, sin(a) * 0.38), Vector3.ONE, 0.8, false)
	return n


static func _torus(parent: Node3D, col: Color, inner: float, outer: float, pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	m.mesh = tm
	m.material_override = Kit.mat(col, 2.5, 0.3, true, false)
	m.position = pos
	m.rotation.x = 0.7    # 기울여서 둥근 고리가 보여요
	parent.add_child(m)
