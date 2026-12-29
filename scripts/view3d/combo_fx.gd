extends Node3D
## 합체 필살기 그림 (2026-12-29, 직접 만든 3D 조각들). scripts/combos.gd 의 kind·shape·col 로 모양이 달라져요.
##  blast = 조각이 사방으로 터져 나가요 / pull = 둘레에서 빙글빙글 빨려 들어갔다 쾅 / freeze = 땅에서 얼음 가시가 쑥쑥 /
##  rain = 하늘에서 조각이 와르르 떨어져 땅에서 퐁퐁. 화면을 덮을 만큼 퍼지고 1.6초 뒤에 스스로 사라져요.
const Kit := preload("res://scripts/view3d/kit3d.gd")
const LIFE := 1.7

var _t := 0.0
var _kind := "blast"
var _bits: Array = []    # {n: Node3D, t0, dur, a, r, h, spin}
var _r3 := 6.4


static func play(parent: Node3D, at: Vector3, info: Dictionary, radius3: float) -> void:
	var fx := new()
	fx.position = at
	parent.add_child(fx)
	fx._build(info, radius3)


func _piece(shape: String, col: Color, size: float) -> Node3D:
	match shape:
		"spike":
			return Kit.cylinder(self, 0.0, size * 0.5, size * 2.2, col, Vector3.ZERO, 0.5)
		"box":
			return Kit.box(self, Vector3(size, size, size), col, Vector3.ZERO, 0.35)
		"drop":
			return Kit.sphere(self, size * 0.55, col, Vector3.ZERO, Vector3(0.75, 1.35, 0.75), 0.5)
	return Kit.sphere(self, size * 0.7, col, Vector3.ZERO, Vector3.ONE, 0.5)


func _add(n: Node3D, t0: float, dur: float, a: float, r: float, h: float, spin := 0.0) -> void:
	n.visible = false
	_bits.append({"n": n, "t0": t0, "dur": dur, "a": a, "r": r, "h": h, "spin": spin})


func _build(info: Dictionary, r3: float) -> void:
	_r3 = r3
	_kind = String(info.kind)
	var col: Color = info.col
	var shape := String(info.shape)
	# 땅 번쩍 + 충격 고리 (모든 합체 공통, 흰 원판은 안 써요: 무기 색 고리만)
	for i in 2:
		var ring := Kit.torus(self, 0.9, 1.0, col.lightened(0.2 * i), Vector3(0, 0.08, 0), 1.2)
		_add(ring, 0.05 + 0.18 * i, 0.7, 0.0, r3 * (1.0 - 0.25 * i), 0.0)
		ring.set_meta("ring", true)
	match _kind:
		"blast":
			for k in 22:
				var p := _piece(shape, col if k % 3 else col.lightened(0.35), randf_range(0.22, 0.4))
				_add(p, 0.05 + randf() * 0.1, 1.1, TAU * k / 22.0 + randf() * 0.2, r3 * randf_range(0.55, 1.05), randf_range(1.5, 3.2), randf_range(-8.0, 8.0))
		"pull":
			for k in 28:
				var p := _piece(shape, col if k % 2 else col.darkened(0.25), randf_range(0.2, 0.36))
				_add(p, randf() * 0.15, 0.8, TAU * k / 28.0 * 2.3, r3 * randf_range(0.5, 1.0), randf_range(0.3, 2.0), 6.0)
			var core := Kit.sphere(self, 1.0, col.lightened(0.3), Vector3(0, 1.0, 0), Vector3.ONE, 1.0)    # 다 모이면 쾅
			_add(core, 0.8, 0.8, 0.0, r3 * 0.6, 1.0)
			core.set_meta("core", true)
		"freeze":
			for k in 20:
				var p := _piece("spike", col if k % 2 else Color(0.95, 0.99, 1.0), randf_range(0.3, 0.55))
				var a := randf() * TAU
				_add(p, 0.05 + randf() * 0.35, 1.3, a, r3 * sqrt(randf()) * 0.95, 0.0)
				p.set_meta("grow", true)
		"rain":
			for k in 34:
				var p := _piece(shape, col if k % 3 else col.lightened(0.3), randf_range(0.28, 0.5))
				_add(p, randf() * 0.8, 0.55, randf() * TAU, r3 * sqrt(randf()) * 0.95, 9.0)
				p.set_meta("fall", true)


func _process(delta: float) -> void:
	_t += delta
	for b in _bits:
		var n: Node3D = b.n
		var u: float = (_t - float(b.t0)) / float(b.dur)
		if u < 0.0:
			continue
		n.visible = true
		var a: float = b.a
		var r: float = b.r
		var h: float = b.h
		var uc := clampf(u, 0.0, 1.0)
		if n.has_meta("ring"):
			n.scale = Vector3.ONE * maxf(r * (0.15 + 0.85 * sqrt(uc)), 0.01)
			if u > 1.0:
				n.visible = false
			continue
		if n.has_meta("core"):
			n.scale = Vector3.ONE * r * sin(uc * PI) * 1.4 + Vector3.ONE * 0.01
			if u > 1.0:
				n.visible = false
			continue
		if n.has_meta("grow"):
			var life := clampf(1.0 - maxf(u - 1.0, 0.0) / 0.5, 0.0, 1.0)    # 다 자라면 잠깐 서 있다가 사라져요
			n.position = Vector3(cos(a) * r, 0.0, sin(a) * r)
			n.scale = Vector3.ONE * (minf(uc * 2.0, 1.0) * 1.6 * life + 0.01)
			if u > 1.5:
				n.visible = false
			continue
		if n.has_meta("fall"):
			var y := lerpf(h, 0.3, uc * uc)
			n.position = Vector3(cos(a) * r, y, sin(a) * r)
			n.rotation.x += delta * 6.0
			if u >= 1.0:    # 땅에 닿으면 퐁 하고 커졌다 사라져요
				var w := clampf((u - 1.0) / 0.35, 0.0, 1.0)
				n.position.y = 0.3
				n.scale = Vector3.ONE * (1.0 + w * 1.6) * (1.0 - w) + Vector3.ONE * 0.01
				if w >= 1.0:
					n.visible = false
			continue
		match _kind:
			"pull":
				var rr := r * (1.0 - uc)
				var aa := a + uc * 5.0
				n.position = Vector3(cos(aa) * rr, h * (1.0 - uc * 0.5), sin(aa) * rr)
				n.scale = Vector3.ONE * (1.0 - 0.7 * uc)
				if u >= 1.0:
					n.visible = false
			_:
				var rr2 := r * uc
				n.position = Vector3(cos(a) * rr2, h * sin(uc * PI) + 0.2, sin(a) * rr2)
				n.scale = Vector3.ONE * (1.0 - 0.8 * uc * uc)
				if u >= 1.0:
					n.visible = false
		n.rotation.y += delta * float(b.spin)
		n.rotation.z += delta * float(b.spin) * 0.5
	if _t > LIFE + 0.2:
		queue_free()
