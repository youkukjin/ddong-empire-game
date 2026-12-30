extends Node3D
## 똥건 "참았다가 한 방!" 부딪히는 순간 (2026-12-30). 만화 폭발, 불꽃 꼬리, 갈라진 길, 줄줄이 날아가는 졸개.
## 모양은 전부 코드로 만들고 메시는 한 번만 구워요. 0.9초 뒤 스스로 사라져요.
const Kit := preload("res://scripts/view3d/kit3d.gd")
const SkillFx := preload("res://scenes/survivor/skill_fx.gd")
const EndureFace := preload("res://scenes/survivor/endure_face.gd")
const PowerSaver := preload("res://scripts/power_saver.gd")
const LIFE := 0.95
const FLY_MAX := 9

var _t := 0.0
var _boom: Node3D
var _tail: Node3D
var _ground: Array = []      # {node, at, s}
var _mobs: Array = []        # {node, from, v, spin, s}
var _lines: Array = []
static var _mesh := {}


## d: 들이받는 쪽, hits: 맞은 적들, look: 무대 졸개 색
func start(view: Node3D, d: Vector3, hits: Array, look: Dictionary) -> void:
	var low := PowerSaver.low_fx()
	var side := Vector3(-d.z, 0, d.x)
	var o: Vector3 = view.hero3
	var tip := o + d * 2.2 + Vector3(0, 0.95, 0)
	# 뒤에서 터지는 만화 폭발 세 겹 (카메라를 보고, 똥건 뒤에 있어요)
	_boom = Node3D.new()
	add_child(_boom)
	_boom.global_transform = Transform3D(view.camera.global_basis, tip + d * 0.35)
	var i := 0
	for q in [[2.15, 1.08, Color(1, 0.27, 0.04), 3], [1.72, 0.9, Color(1, 0.8, 0.12), 4], [1.25, 0.68, Color(1, 1, 0.88), 5]]:
		var s := _flat(_boom, _star(q[0], q[1], int(q[3])), q[2])
		s.position.z = -1.1 + i * 0.1
		i += 1
	# 몸 뒤로 끌리는 불꽃
	_tail = Node3D.new()
	add_child(_tail)
	_tail.position = o + d * 1.3 + Vector3(0, 0.55, 0)
	_tail.rotation.y = atan2(d.x, d.z)
	for q in [[0.0, 0.0, 2.3, 0.42], [0.36, 0.2, 1.8, 0.27], [-0.36, 0.24, 1.9, 0.27]]:
		for w in [[1.0, Color(1.0, 0.25, 0.03)], [0.62, Color(1.0, 0.78, 0.1)]]:
			var f := _flat(_tail, _flame(), w[1])
			f.position = Vector3(float(q[0]), float(q[1]) + (0.1 if float(w[0]) < 1.0 else 0.0), 0)
			f.scale = Vector3(float(q[3]) * float(w[0]), float(q[3]) * float(w[0]), float(q[2]) * lerpf(0.75, 1.0, float(w[0])))
	# 갈라진 길과 흙, 먼지
	for k in 4:
		var cr := SkillFx.put(self, "crack", o + d * (k * 0.9 + 0.5) + Vector3(0, 0.05, 0), Color.WHITE, 0.0, false)
		cr.rotation.y = k * 1.3
		_ground.append({"node": cr, "s": 0.55 + k * 0.2, "up": 0.0})
	for k in (4 if low else 8):
		var sx := 1.0 if k % 2 else -1.0
		var u := (k / 2) / 3.0
		var rk := SkillFx.put(self, "earth", o + d * (u * 1.9 + 0.6) + side * sx * (0.95 + 0.25 * u), Color.WHITE)
		rk.rotation = Vector3(0, k * 1.1, sx * 0.4)
		_ground.append({"node": rk, "s": 0.28 + 0.1 * (k % 3), "up": 0.0})
		var pf := EndureFace.cloud(self, Color(0.86, 0.74, 0.6))
		pf.position = o - d * (u * 1.2 - 0.2) + side * sx * (0.45 + 0.25 * u) + Vector3(0, 0.12, 0)
		pf.rotation.z = k * 0.9
		_ground.append({"node": pf, "s": 0.16 + 0.12 * u, "up": 0.35})
	# 쓰러진 졸개가 진짜로 날아가요 (가까운 순서)
	var n := 0
	var dead: Array = hits.filter(func(h: Dictionary) -> bool: return h.dead and not h.boss)
	for h in dead:
		if n >= (4 if low else FLY_MAX):
			break
		var from: Vector3 = view.to3(h.pos, 0.35)
		var out: Vector3 = from - (o + d * 0.4)
		out.y = 0.0
		var lat := out.dot(side)
		# 똥건 얼굴을 가리지 않게 이마 앞과 양옆에서 튀어 나가요
		from += d * maxf(1.9 - out.dot(d), 0.0) * 0.75 + side * (0.4 + 0.16 * n) * (1.0 if lat >= 0.0 else -1.0) + d * 0.3 * (n % 3)
		var ki := 2 if String(h.kind) == "brute" else (1 if String(h.kind) == "runner" else 0)
		var m := MeshInstance3D.new()
		m.mesh = _mob(look, ki)
		m.material_override = SkillFx.mat(Color.WHITE)
		m.position = from
		add_child(m)
		_mobs.append({"node": m, "from": from, "v": d * (4.8 + 1.6 * (n % 3)) + side * (lat * 1.8 + (2.4 if lat >= 0.0 else -2.4)) + Vector3(0, 4.6 + 0.9 * (n % 4), 0),
			"spin": (7.0 + n % 3 * 2.0) * (1.0 if n % 2 else -1.0), "s": float(h.radius) * 3.2 * 0.01 / 1.4, "yaw": view.camera.global_rotation.y})
		n += 1
	for k in 5:    # 시원하게 뻗는 속도 줄
		var a := (k - 2) * 0.32
		var dir := d.rotated(Vector3.UP, a) + Vector3(0, 0.12, 0)
		var ln := _flat(self, _spear(), Color(1, 0.92, 0.55, 0.55))
		ln.position = tip + dir * 0.5
		ln.basis = Kit.basis_along(dir)
		_lines.append(ln)
	_step(0.0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	_step(_t)


func _step(t: float) -> void:
	var b := clampf(t / 0.09, 0.0, 1.0)
	_boom.scale = Vector3.ONE * (1.3 * (lerpf(0.45, 1.08, 1.0 - pow(1.0 - b, 3.0)) - 0.08 * clampf((t - 0.09) / 0.1, 0.0, 1.0)))
	_boom.rotate_object_local(Vector3.BACK, 0.004)
	var bf := clampf((t - 0.3) / 0.22, 0.0, 1.0)
	for s in _boom.get_children():
		Kit.fade(s, bf)
	_boom.visible = bf < 1.0
	_tail.scale = Vector3(1, 1, clampf(1.0 - (t - 0.12) / 0.35, 0.01, 1.0))
	_tail.visible = t < 0.46
	for g in _ground:
		var node: MeshInstance3D = g.node
		node.scale = Vector3.ONE * float(g.s) * (1.0 - pow(1.0 - minf(t / 0.12, 1.0), 2.0) + 0.02) * (1.0 + float(g.up) * t)
		Kit.fade(node, clampf((t - 0.45) / 0.45, 0.0, 1.0))
	for m in _mobs:
		var mi: MeshInstance3D = m.node
		var v: Vector3 = m.v
		mi.position = (m.from as Vector3) + v * t + Vector3(0, -6.5 * t * t, 0)
		mi.basis = (Basis(Vector3.UP, float(m.yaw)) * Basis(Vector3.BACK, float(m.spin) * t)).scaled(Vector3.ONE * float(m.s) * (1.0 + 0.05 * sin(minf(t / 0.7, 1.0) * PI)) * clampf((LIFE - t) / 0.15, 0.01, 1.0))
	for ln in _lines:
		var u := clampf(t / 0.28, 0.0, 1.0)
		ln.scale = Vector3(1.0 - u, 0.4 + 1.8 * u, 1.0 - u) + Vector3.ONE * 0.01
		ln.visible = u < 1.0


# ------------------------------------------------------------------ 모양

func _flat(par: Node3D, mesh: Mesh, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Kit.mat(col, 0.0, 0.5, true, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(mi)
	return mi


static func _star(r: float, inner: float, sd: int) -> Mesh:
	var key := "star%d" % sd
	if _mesh.has(key):
		return _mesh[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ps := []
	for k in 28:
		var a := TAU * k / 28.0
		ps.append(Vector3(cos(a), sin(a), 0) * (r * rng.randf_range(0.82, 1.12) if k % 2 == 0 else inner))
	for k in 28:
		for q in [Vector3(0, 0, r * 0.05), ps[(k + 1) % 28], ps[k]]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(q)
	_mesh[key] = st.commit()
	return _mesh[key]


## 뒤(-z)로 갈수록 가늘고 꿈틀거리는 불꽃 한 줄기 (길이 1, 굵기 1)
static func _flame() -> Mesh:
	if _mesh.has("flame"):
		return _mesh.flame
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in 17:
		var t := i / 16.0
		var rr := minf(1.0, sqrt(t * 6.0 + 0.05)) * pow(1.0 - t, 0.8) * (1.0 + 0.14 * sin(t * 22.0))
		var ring := []
		for k in 11:
			var a := TAU * k / 10.0
			ring.append(Vector3(cos(a) * rr + 0.3 * t * cos(t * 7.0), sin(a) * rr + 0.4 * t * sin(t * 6.0), -t))
		rings.append(ring)
	for i in 16:
		for k in 10:
			for q in [rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i][k], rings[i + 1][k + 1], rings[i + 1][k]]:
				st.add_vertex(q)
	_mesh["flame"] = st.commit()
	return _mesh.flame


static func _spear() -> Mesh:
	if not _mesh.has("spear"):
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.1
		c.height = 1.2
		c.radial_segments = 8
		_mesh["spear"] = c
	return _mesh.spear


## 놀란 졸개 한 마리 (메시 하나, 무대 색)
static func _mob(look: Dictionary, ki: int) -> Mesh:
	var key := "mob%d%s" % [ki, (look.body[ki] as Color).to_html()]
	if _mesh.has(key):
		return _mesh[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(0, -0.75, 0)
	for t in [[0.62, 0.32, 0.55], [0.48, 0.78, 0.6], [0.34, 1.12, 0.65]]:
		_ball(st, c + Vector3(0, t[1], 0), t[0], Vector3(1, t[2], 0.9), look.body[ki])
	_ball(st, c + Vector3(0.12, 1.62, 0), 0.36, Vector3(1, 0.56, 1), look.hat[ki])
	_ball(st, c + Vector3(0.18, 1.92, 0), 0.09, Vector3(1, 1.8, 1), look.top)
	for sx in [-1.0, 1.0]:
		_ball(st, c + Vector3(sx * 0.19, 1.02, 0.4), 0.18, Vector3(1, 1.1, 0.7), Color(1, 0.97, 0.88))
		_ball(st, c + Vector3(sx * 0.19, 1.02, 0.52), 0.06, Vector3.ONE, Color(0.1, 0.02, 0.02))
	_ball(st, c + Vector3(0, 0.72, 0.45), 0.13, Vector3(1, 1.3, 0.5), Color(0.3, 0.05, 0.06))
	_mesh[key] = st.commit()
	return _mesh[key]


static func _ball(st: SurfaceTool, at: Vector3, r: float, scl: Vector3, col: Color) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 8
	var arr := m.get_mesh_arrays()
	for k in arr[Mesh.ARRAY_INDEX]:
		st.set_color(col)
		st.set_normal(((arr[Mesh.ARRAY_NORMAL][k] as Vector3) / scl).normalized())
		st.add_vertex(at + (arr[Mesh.ARRAY_VERTEX][k] as Vector3) * scl)
