extends RefCounted
## [제안 그림] 똥건 "단추 펑!" 운동복. 몸(배·가슴 공)의 겉면을 재서 그 위에 얇은 천을 입혀요. 게임에는 안 들어가요.
const Kit := preload("res://scripts/view3d/kit3d.gd")
const AX := 0.05
const ELL := [[Vector3(0, .55, .05), Vector3(.875, .7, .63)], [Vector3(-.36, .78, .38), Vector3(.48, .32, .28)], [Vector3(.36, .78, .38), Vector3(.48, .32, .28)]]
const BTN_Y := [0.5, 0.325, 0.15]
const GOLD := Color(1.0, 0.8, 0.12)
static var _sh: Shader

## 천 재질: 게임 크레용 재질에 무늬(0 파랑 옆줄, 1 하트)와 당김 주름만 더해요
static func cloth(kind: int, strain := 0.0) -> ShaderMaterial:
	if not _sh:
		_sh = Shader.new()
		var c: String = Kit.TOON_CODE
		c = c.replace("varying vec3 wp;", """varying vec3 wp;
uniform int kind = 0;
uniform float strain = 0.0;
uniform vec4 col2 : source_color = vec4(1.0);
float heart(vec2 p) { p.y -= 0.25; p.x *= 0.95; float a = p.x*p.x + p.y*p.y - 0.42; return a*a*a - p.x*p.x*p.y*p.y*p.y; }
vec3 pat(vec2 uv) {
	vec3 c = albedo.rgb;
	if (kind == 0) {
		float d = abs(abs(uv.x) - 0.95);
		if (d < 0.035 || (d > 0.075 && d < 0.10)) c = col2.rgb;
	} else {
		vec2 g = uv * 4.6; float row = floor(g.y); g.x += mod(row, 2.0) * 0.5;
		vec2 q = (fract(g) - 0.5) * 2.7;
		if (heart(q) < 0.0) c = col2.rgb;
	}
	float w = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 p = vec2(uv.x, uv.y - (0.5 - float(i) * 0.175));
		float r = length(vec2(p.x, p.y * 1.3));
		float a = atan(p.y, abs(p.x));
		w += smoothstep(0.72, 0.97, sin(a * 13.0 + 1.57)) * smoothstep(0.62, 0.12, r) * step(abs(a), 0.75);
	}
	return c * (1.0 - 0.5 * strain * min(w, 1.0));
}""")
		c = c.replace("ALBEDO = albedo.rgb *", "ALBEDO = pat(UV) *").replace("EMISSION = albedo.rgb *", "EMISSION = pat(UV) *")
		_sh.code = c
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("albedo", Color(0.1, 0.42, 0.95) if kind == 0 else Color(1.0, 0.62, 0.78))
	m.set_shader_parameter("col2", Color(1, 1, 1) if kind == 0 else Color(0.92, 0.1, 0.25))
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("strain", strain)
	m.set_shader_parameter("grain", Kit.GRAIN)
	m.set_shader_parameter("rim_amount", 0.3)
	m.set_shader_parameter("gloss", 0.15)
	m.next_pass = Kit.outline_mat()
	return m

static func trim_col(kind: int) -> Color:
	return Color(1, 1, 1) if kind == 0 else Color(1, 0.97, 0.9)

## 몸 가운데 축에서 phi 방향으로 겉면까지 거리
static func reach(phi: float, y: float) -> float:
	var d := Vector2(sin(phi), cos(phi))
	var acc := 0.0
	for e in ELL:
		var c: Vector3 = e[0]
		var r: Vector3 = e[1]
		var h := 1.0 - pow((y - c.y) / r.y, 2)
		if h <= 0.0:
			continue
		var o := Vector2(-c.x / r.x, (AX - c.z) / r.z)
		var q := Vector2(d.x / r.x, d.y / r.z)
		var b := o.dot(q)
		var a := q.dot(q)
		var disc := b * b - a * (o.dot(o) - h)
		if disc <= 0.0:
			continue
		var t := (-b + sqrt(disc)) / a
		if t > 0.0:
			acc += pow(t, 14.0)    # 부드러운 최댓값: 가슴 골에 천이 팽팽히 걸쳐요
	# 6팩이 천을 뚫고 나오지 않게 배 앞은 조금 더 두툼하게
	var fa := absf(wrapf(phi, -PI, PI))
	return pow(acc, 1.0 / 14.0) + 0.05 * smoothstep(0.75, 0.35, fa) * smoothstep(0.62, 0.45, y)

static func _tri(y: float, f: float) -> float:
	return absf(fposmod(y * f, 1.0) - 0.5) * 2.0

## o: kind, strain, gap(단추 사이 벌어짐), torn(0/1), off
static func shell(body: Node3D, o: Dictionary) -> void:
	var kind: int = o.kind
	var torn: bool = o.get("torn", false)
	var gapw: float = o.get("gap", 0.02)
	var off: float = o.get("off", 0.05)
	var gap := func(y: float, side: float) -> float:
		if torn:
			return 0.6 + 0.24 * _tri(y + side * 0.03, 3.2) + 0.1 * y
		var k := 1.0
		for b in BTN_Y:
			k = minf(k, absf(y - b) / 0.0875)
		return 0.008 + gapw * sqrt(clampf(k, 0.0, 1.0)) * (1.0 if y < 0.6 else 0.6)
	var pt := func(u: float, v: float, ex: float) -> Vector3:
		var y0 := 0.075
		if torn:
			y0 = 0.06 + 0.1 * _tri(u, 9.0)
		var y := lerpf(y0, 0.95, v)
		var gr: float = gap.call(y, 1.0)
		var gl: float = gap.call(y, -1.0)
		var phi := lerpf(gr, TAU - gl, u)
		var r := reach(phi, y) + ex
		if torn:    # 찢어진 앞자락이 바깥으로 확 젖혀져요
			var near := minf(phi - gr, TAU - gl - phi)
			var fl := pow(clampf(1.0 - near / 0.75, 0.0, 1.0), 1.7) * (1.0 - v * 0.75)
			r += 0.8 * fl
			y += 0.05 * fl
		return Vector3(sin(phi) * r, y, AX + cos(phi) * r)
	var nu := 176
	var nv := 44
	var grid := []
	for layer in 2:
		var g := []
		for j in nv + 1:
			for i in nu + 1:
				var u := float(i) / nu
				# 앞쪽을 더 촘촘하게
				u = u - sin(u * TAU) * 0.0
				var v := float(j) / nv
				var p: Vector3 = pt.call(u, v, off if layer == 0 else off - 0.03)
				var pu: Vector3 = pt.call(minf(u + 0.002, 1), v, off) - pt.call(maxf(u - 0.002, 0), v, off)
				var pv: Vector3 = pt.call(u, minf(v + 0.004, 1), off) - pt.call(u, maxf(v - 0.004, 0), off)
				var n := pv.cross(pu).normalized()
				var phi2 := u * TAU
				if n.dot(Vector3(sin(phi2), 0, cos(phi2))) < 0.0:
					n = -n
				var a := phi2 if phi2 < PI else phi2 - TAU
				if not torn:
					a = atan2(p.x, p.z - AX)
				g.append([p, n if layer == 0 else -n, Vector2(a * 0.75, p.y)])
		grid.append(g)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := nu + 1
	for layer in 2:
		for j in nv:
			for i in nu:
				var q := [j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i]
				_quad(st, grid[layer][q[0]], grid[layer][q[1]], grid[layer][q[2]], grid[layer][q[3]])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = cloth(kind, o.get("strain", 0.0))
	body.add_child(mi)
	# 가장자리 단: 앞섶 두 줄 + 밑단
	var tr := 0.02 if not torn else 0.012
	if torn:
		return
	for side in [0, nu]:
		var line := PackedVector3Array()
		for j in nv + 1:
			line.append((grid[0][j * w + side][0] + grid[1][j * w + side][0]) * 0.5)
		tube(body, line, tr, trim_col(kind))
	var hem := PackedVector3Array()
	for i in nu + 1:
		hem.append((grid[0][i][0] + grid[1][i][0]) * 0.5)
	tube(body, hem, tr, trim_col(kind))

static func _quad(st: SurfaceTool, a: Array, b: Array, c: Array, d: Array) -> void:
	for t in [[a, b, c], [a, c, d]]:
		var fn: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0])
		var tt: Array = t if fn.dot(t[0][1] + t[1][1] + t[2][1]) < 0.0 else [t[0], t[2], t[1]]    # 시계 방향이 앞면
		for q in tt:
			st.set_normal(q[1])
			st.set_uv(q[2])
			st.add_vertex(q[0])

static func tube(parent: Node3D, line: PackedVector3Array, r: float, col: Color, taper := false, ink := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	var n := line.size()
	for i in n:
		var d := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3(0.13, 0.31, 0.94)).normalized()
		var y := d.cross(x)
		var rr := r * (sin(PI * (i + 0.15) / (n - 0.7)) if taper else 1.0)
		var ring := []
		for k in 9:
			var a := TAU * k / 8.0
			var nn := x * cos(a) + y * sin(a)
			ring.append([line[i] + nn * rr, nn, Vector2.ZERO])
		rings.append(ring)
	for i in n - 1:
		for k in 8:
			_quad(st, rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k])
	return Kit._add(parent, st.commit(), col, Vector3.ZERO, Vector3.ONE, 0.0, ink)

## 소매: 위팔 공을 감싸는 짧은 천. dir 쪽이 팔이 나오는 구멍
static func sleeve(arm: Node3D, c: Vector3, dir: Vector3, kind: int, cut := 0.15, torn := false) -> void:
	var b := Kit.basis_along(dir)
	var rr := 0.34 + 0.04
	var g := [[], []]
	var nu := 60
	var nv := 14
	for layer in 2:
		for j in nv + 1:
			for i in nu + 1:
				var a := TAU * i / nu
				var top := acos(cut) + (0.32 * _tri(float(i) / nu, 9.0) if torn else 0.0)
				var th := lerpf(PI, top, float(j) / nv)
				var n := b * Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
				var R := rr if layer == 0 else rr - 0.025
				if torn:
					R += 0.12 * pow(float(j) / nv, 3.0)
				var p := c + n * R * Vector3(0.97, 1, 0.97)
				g[layer].append([p, n if layer == 0 else -n, Vector2(0.3 + a * 0.3 if kind == 1 else 0.3, p.y)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := nu + 1
	for layer in 2:
		for j in nv:
			for i in nu:
				_quad(st, g[layer][j * w + i], g[layer][j * w + i + 1], g[layer][(j + 1) * w + i + 1], g[layer][(j + 1) * w + i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = cloth(kind)
	arm.add_child(mi)
	var line := PackedVector3Array()
	for i in nu + 1:
		line.append((g[0][nv * w + i][0] + g[1][nv * w + i][0]) * 0.5)
	tube(arm, line, 0.022, trim_col(kind))

static func sleeves(hero: Node3D, kind: int, torn := false) -> void:
	sleeve(hero._arm_l, Vector3(-.25, -.15, 0), Vector3(-0.35, -1, 0.1), kind, 0.1, torn)
	sleeve(hero._arm_r, Vector3(.2, .1, 0), Vector3(0.35, 1, 0), kind, 0.1, torn)

## 구멍 네 개 뚫린 금색 단추. 앞면이 dir 를 봐요
static func button(parent: Node3D, pos: Vector3, dir: Vector3, r := 0.07, col := GOLD) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	n.basis = Kit.basis_along(dir)
	Kit.cylinder(n, r, r, r * 0.45, col)
	Kit.torus(n, r * 0.68, r * 1.04, col.lightened(0.15), Vector3(0, r * 0.22, 0), 0.0, false)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		Kit.cylinder(n, r * 0.15, r * 0.15, 0.012, Color(0.35, 0.16, 0.03), Vector3(cos(a) * r * 0.3, r * 0.25, sin(a) * r * 0.3), 0.0, false)
	return n

static func buttons(body: Node3D, col := GOLD, tilt := 0.0, r := 0.066) -> Array:
	var out := []
	var i := 0
	for y in BTN_Y:
		var p := Vector3(0, y, AX + reach(0.0, y) + 0.075)
		var nrm := Vector3(0, (y - 0.55) * 0.8, 1).normalized()
		var t: float = tilt * [1.0, -1.0, 0.8][i]
		out.append(button(body, p, nrm + Vector3(t, absf(t) * 0.6, 0), r, col))
		i += 1
	return out

## 날아가는 천 조각 (휘고 가장자리가 뾰족뾰족)
static func scrap(parent: Node3D, pos: Vector3, rot: Vector3, s: float, kind: int, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var edge := []
	for k in 11:
		edge.append((1.0 if k % 2 == 0 else 0.62) * rng.randf_range(0.8, 1.15))
	edge.append(edge[0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var P := func(k: float, q: float, lay: float) -> Array:
		var ki := int(k)
		var e: float = edge[ki]
		var a := TAU * ki / 11.0
		var xy := Vector2(cos(a) * 1.25, sin(a) * 0.85) * e * q * s
		var bend := 1.4 / s * 0.45
		var z := xy.x * xy.x * bend
		var n := Vector3(-2.0 * xy.x * bend, 0, 1).normalized()
		return [Vector3(xy.x, xy.y, z) + n * lay * 0.018, n * lay, Vector2(xy.x + 0.9, xy.y + 0.3)]
	for lay in [1.0, -1.0]:
		for k in 11:
			for j in 4:
				_quad(st, P.call(k, j / 4.0, lay), P.call(k + 1, j / 4.0, lay), P.call(k + 1, (j + 1) / 4.0, lay), P.call(k, (j + 1) / 4.0, lay))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = cloth(kind)
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

## 카메라를 보는 만화 별 (입체로 도톰하게)
static func star(parent: Node3D, pos: Vector3, basis: Basis, r: float, inner: float, n: int, col: Color, sd := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ps := []
	for k in n * 2:
		var a := TAU * k / (n * 2.0)
		ps.append(Vector3(cos(a), sin(a), 0) * (r * rng.randf_range(0.82, 1.12) if k % 2 == 0 else inner))
	for k in n * 2:
		for q in [Vector3(0, 0, r * 0.08), ps[(k + 1) % (n * 2)], ps[k]]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Kit.mat(col, 0.0, 0.5, true, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(basis, pos)
	parent.add_child(mi)

## 표정: "tense" 이 악물기, "shout" 크게 외치기
static func face(hero: Node3D, kind: String) -> void:
	var fy: float = hero._face_y
	var jc := Vector3(0, .97, 0)
	var jr := Vector3(.85, .493, .782)
	var body: Node3D = hero._body
	if kind == "tense":
		var y := fy - 0.4
		hero._ball_patch(_oval(Vector2(0, y), 0.3, 0.125), jc, jr, 0.03, Kit.INK)
		hero._ball_patch(_oval(Vector2(0, y), 0.27, 0.098), jc, jr, 0.038, Color(1, 1, 1))
		hero._ball_patch(PackedVector2Array([Vector2(-.27, y + .01), Vector2(.27, y + .01), Vector2(.27, y - .01), Vector2(-.27, y - .01)]), jc, jr, 0.046, Kit.INK)
		for k in 4:
			var x := -0.165 + k * 0.11
			hero._ball_patch(PackedVector2Array([Vector2(x - .009, y + .085), Vector2(x + .009, y + .085), Vector2(x + .009, y - .085), Vector2(x - .009, y - .085)]), jc, jr, 0.046, Kit.INK)
	else:
		var y := fy - 0.42
		hero._ball_patch(_oval(Vector2(0, y), 0.33, 0.2), jc, jr, 0.03, Kit.INK)
		hero._ball_patch(_oval(Vector2(0, y), 0.3, 0.17), jc, jr, 0.038, Color(0.55, 0.06, 0.1))
		hero._ball_patch(_oval(Vector2(0, y - 0.085), 0.19, 0.075), jc, jr, 0.046, Color(1, 0.5, 0.55))
		hero._ball_patch(PackedVector2Array([Vector2(-.2, y + .118), Vector2(.2, y + .118), Vector2(.17, y + .06), Vector2(-.17, y + .06)]), jc, jr, 0.046, Color.WHITE)
	for sx in [-1.0, 1.0]:
		var b := Kit.box(body, Vector3(0.3, 0.075, 0.07), Kit.INK, Vector3(sx * 0.22, fy + 0.185, 0.62), 0.0, false)
		b.rotation.z = sx * 0.42

static func _oval(c: Vector2, w: float, h: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 28:
		var a := PI - TAU * i / 28.0
		p.append(c + Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.75) * w, signf(sin(a)) * pow(absf(sin(a)), 0.75) * h))
	return p
