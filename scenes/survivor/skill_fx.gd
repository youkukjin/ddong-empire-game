extends RefCounted
## 스킬 효과용 3D 모양 모음 (2026-12-29 오빠 "뭐든 기가 막히게 다듬어줘", "남의 것 쓰지 말고").
## 전부 코드로 직접 만든 모양이에요. 한 모양은 메시 하나로 구워 두고 다시 써서 폰에서도 가벼워요.
## 색은 꼭짓점에 칠해져 있고(1.0을 넘으면 잘려요), 재질은 mat()이 만들어요. 사라지기는 Kit.fade()가 그대로 돼요.
const Kit := preload("res://scripts/view3d/kit3d.gd")
const MARBLE_COLS := [Color(1.0, 0.3, 0.45), Color(0.2, 0.65, 1.0), Color(1.0, 0.75, 0.1), Color(0.35, 0.85, 0.35)]

static var _meshes := {}
static var _mats := {}
static var _shader: Shader
static var _shader_a: Shader
static var _line_a: Shader


## 꼭짓점 색을 쓰는 툰 재질. tint는 곱하는 색, glow는 스스로 빛나는 세기
static func mat(tint := Color.WHITE, glow := 0.0, ink := true) -> ShaderMaterial:
	var key := "%s|%.2f|%s" % [tint.to_html(false), glow, ink]
	if _mats.has(key):
		return _mats[key]
	if not _shader:
		var code := Kit.TOON_CODE.replace("ALBEDO = albedo.rgb", "ALBEDO = albedo.rgb * COLOR.rgb").replace("EMISSION = albedo.rgb", "EMISSION = albedo.rgb * COLOR.rgb")
		_shader = Shader.new()
		_shader.code = code
		_shader_a = Shader.new()
		_shader_a.code = code.replace("specular_toon;", "specular_toon, depth_draw_always;\nuniform float alpha = 1.0;").replace("ROUGHNESS = 0.85;", "ROUGHNESS = 0.85;\n\tALPHA = alpha;")
		_line_a = Shader.new()
		_line_a.code = Kit.OUTLINE_CODE.replace("shadows_disabled;", "shadows_disabled;\nuniform float alpha = 1.0;").replace("ALBEDO = ink.rgb;", "ALBEDO = ink.rgb;\n\tALPHA = alpha;")
	var m := _make(_shader, tint, glow)
	if ink:
		m.next_pass = Kit.outline_mat()
	# Kit.fade가 찾는 단계별 반투명 재질을 미리 달아 둬요 (안 달면 꼭짓점 색이 사라져요)
	for step in range(1, Kit.FADE_STEPS):
		var a := 1.0 - float(step) / Kit.FADE_STEPS
		var f := _make(_shader_a, tint, glow)
		f.set_shader_parameter("alpha", a)
		if ink:
			var l := ShaderMaterial.new()
			l.shader = _line_a
			l.set_shader_parameter("ink", Kit.INK)
			l.set_shader_parameter("width_px", Kit.OUTLINE_PX)
			l.set_shader_parameter("alpha", a * a)
			f.next_pass = l
		m.set_meta("fade_%d" % step, f)
	_mats[key] = m
	return m


static func _make(sh: Shader, tint: Color, glow: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("albedo", Color(tint.r, tint.g, tint.b))
	m.set_shader_parameter("emission_energy", glow)
	m.set_shader_parameter("grain", Kit.GRAIN * 0.5)
	m.set_shader_parameter("rim_amount", 0.25)
	m.set_shader_parameter("gloss", 0.3)
	return m


## 모양 하나를 화면에 놓아요
static func put(parent: Node, id: String, pos: Vector3, tint := Color.WHITE, glow := 0.0, ink := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(id)
	mi.material_override = mat(tint, glow, ink)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)    # 같은 이름은 언제나 같은 모양
		_build(st, id, rng)
		_meshes[id] = st.commit()
	return _meshes[id]


## 판이 시작할 때 미리 만들어 둬요 (처음 쓰는 순간 멈칫하지 않게)
static func warm_up() -> void:
	for id in ["ice", "rocks", "earth", "spire", "helix", "crescent", "shock", "whirl", "hole", "splash", "drop", "flame", "gust", "crack", "saucer", "chip", "star", "poop", "shield", "mind", "bolt0", "bolt1", "bolt2", "bolt3"]:
		mesh(id)


static func _build(st: SurfaceTool, id: String, rng: RandomNumberGenerator) -> void:
	if id.begins_with("marble"):
		_marble(st, MARBLE_COLS[int(id.trim_prefix("marble"))])
		return
	if id.begins_with("bolt"):
		_bolt(st, rng)
		return
	match id:
		"ice":    # 얼음 수정 무더기: 큰 육각 수정 하나에 작은 것 넷이 기대요 (높이 1)
			var deep := Color(0.2, 0.55, 0.95)
			var tip := Color(0.88, 0.98, 1.0)
			_gem(st, rng, Vector3.ZERO, Vector3(0.05, 1, 0.05), 0.2, 1.0, deep, tip, 6, 0.0)
			for k in 4:
				var d := _dir(k * TAU / 4.0 + 0.5)
				_gem(st, rng, d * 0.14, Vector3.UP + d * 0.75, 0.12, 0.45 + 0.13 * (k % 3), deep, tip, 6, 0.0)
		"rocks", "earth":    # 땅을 뚫고 솟는 각진 바위 무더기 (높이 1)
			var low := Color(0.24, 0.21, 0.25) if id == "rocks" else Color(0.28, 0.14, 0.08)
			var high := Color(0.6, 0.55, 0.55) if id == "rocks" else Color(0.66, 0.4, 0.2)
			_gem(st, rng, Vector3.ZERO, Vector3(0.08, 1, 0), 0.27, 1.0, low, high, 5, 0.22, 0.4)
			for k in 5:
				var d := _dir(k * TAU / 5.0 + 0.3)
				_gem(st, rng, d * 0.26, Vector3.UP + d * 0.6, 0.18, 0.42 + 0.12 * (k % 3), low, high, 5, 0.22, 0.4)
		"spire":    # 돌가시: 하늘로 길게 솟은 뾰족 바위와 작은 가시 셋 (높이 1)
			var sl := Color(0.24, 0.21, 0.27)
			var sh2 := Color(0.66, 0.6, 0.6)
			_gem(st, rng, Vector3.ZERO, Vector3(0.1, 1, 0.05), 0.2, 1.0, sl, sh2, 5, 0.15, 0.25)
			for k in 3:
				var d := _dir(k * TAU / 3.0 + 0.6)
				_gem(st, rng, d * 0.17, Vector3.UP + d * 0.5, 0.11, 0.42 + 0.1 * k, sl, sh2, 5, 0.15, 0.25)
		"helix":    # 광선을 감는 나선 (길이 6 = y축, 반지름 1)
			for w in 2:
				var hp: Array = []
				var hr: Array = []
				for i in 61:
					var t := i / 60.0
					hp.append(_dir(t * TAU * 4.0 + w * PI) + Vector3(0, (t - 0.5) * 6.0, 0))
					hr.append(0.13)
				_sweep(st, hp, hr, Color.WHITE, Color.WHITE, 5)
		"crescent":    # 두툼한 초승달 칼바람: 바깥 날은 하얗고 안쪽은 금빛에서 주황 (반지름 1)
			var n := 22
			var pr: Array = []
			for i in n + 1:
				var t := float(i) / n
				var a := lerpf(-1.3, 1.3, t)
				var o := Vector3(sin(a), 0, cos(a))
				var s := pow(sin(PI * t), 0.8)
				pr.append([o, o * (1.0 - 0.2 * s) + Vector3(0, 0.13 * s, 0), o * (1.0 - 0.46 * s), o * (1.0 - 0.2 * s) - Vector3(0, 0.1 * s, 0)])
			var ec := [Color(1, 1, 1), Color(1, 0.78, 0.25), Color(1, 0.5, 0.12), Color(0.9, 0.5, 0.15)]
			for i in n:
				var ctr: Vector3 = (pr[i][1] + pr[i][3] + pr[i + 1][1] + pr[i + 1][3]) * 0.25
				for e in 4:
					var f := (e + 1) % 4
					_quad(st, pr[i][e], pr[i][f], pr[i + 1][f], pr[i + 1][e], ctr, ec[e], ec[f], ec[f], ec[e])
		"shock":    # 만화 충격파: 바깥으로 뾰족뾰족 튀어나간 왕관 고리 (반지름 1)
			var m := 36
			var gray := Color(0.62, 0.62, 0.62)
			for i in m:
				var d0 := _dir(TAU * i / m)
				var d1 := _dir(TAU * (i + 1) / m)
				var r0 := _tooth(i)
				var r1 := _tooth(i + 1)
				var u0 := d0 * (r0 - 0.07) + Vector3(0, 0.22 * r0, 0)
				var u1 := d1 * (r1 - 0.07) + Vector3(0, 0.22 * r1, 0)
				_quad(st, d0 * 0.74, d1 * 0.74, u1, u0, (d0 + d1) * 0.5 - Vector3(0, 1, 0), Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE)
				_quad(st, u0, u1, d1 * r1, d0 * r0, (d0 + d1) * 0.35, Color.WHITE, Color.WHITE, gray, gray)
		"whirl", "hole":    # 소용돌이 접시: 나선 줄기가 가운데로 빨려 들어가요 (반지름 1)
			_swirl(st, id == "whirl")
		"splash":    # 철퍽 솟은 걸쭉한 덩어리: 통통한 밑동에서 비틀리며 솟고 둘레가 울룩불룩 (높이 1, 색은 재질로)
			_sweep(st, _curve(9, func(t: float) -> Vector3: return Vector3(sin(t * 6.0) * 0.1 * t, t, cos(t * 6.0) * 0.1 * t)), [0.4, 0.36, 0.29, 0.22, 0.17, 0.14, 0.13, 0.1, 0.01], Color(0.62, 0.62, 0.62), Color.WHITE, 14)
			for k in 7:
				_ball(st, _dir(k * TAU / 7.0) * (0.42 + 0.06 * (k % 2)) + Vector3(0, 0.06, 0), 0.16 + 0.05 * (k % 3), Color(0.74, 0.74, 0.74), 12)
		"drop":    # 튀는 방울: 앞은 통통, 꼬리는 뾰족 (길이 1, 색은 재질로)
			_sweep(st, _curve(8, func(t: float) -> Vector3: return Vector3(0, t - 0.4, 0)), [0.18, 0.28, 0.3, 0.26, 0.18, 0.1, 0.05, 0.005], Color(0.8, 0.8, 0.8), Color.WHITE, 10)
		"flame":    # 바깥으로 너울거리는 불꽃 혀 (높이 1, 색은 재질로)
			var dk := Color(0.62, 0.62, 0.62)
			_sweep(st, _curve(9, func(t: float) -> Vector3: return Vector3(sin(t * 5.0) * 0.06, t * 0.95, cos(t * 5.0) * 0.06)), [0.34, 0.24, 0.18, 0.15, 0.14, 0.15, 0.17, 0.15, 0.03], dk, Color.WHITE, 12)
			for k in 6:
				var d := _dir(k * TAU / 6.0)
				var h := 0.62 + 0.12 * (k % 3)
				_sweep(st, _curve(9, func(t: float) -> Vector3: return d * (0.14 + 0.5 * t * t) + Vector3(0, h * sin(t * 2.1), 0)), [0.19, 0.16, 0.13, 0.11, 0.1, 0.11, 0.13, 0.12, 0.02], dk, Color.WHITE, 8)
		"gust":    # 돌진 바람 줄기: 앞은 가늘고 뒤는 사라지는 유선 일곱 가닥 (길이 1, 앞이 +z)
			for w in [[0.0, 0.0, 1.0, 0.06], [-0.36, 0.05, 0.8, 0.045], [0.36, 0.05, 0.8, 0.045], [-0.2, 0.35, 0.65, 0.035], [0.2, 0.35, 0.65, 0.035], [-0.5, 0.25, 0.5, 0.03], [0.5, 0.25, 0.5, 0.03]]:
				var gr: Array = []
				for i in 12:
					gr.append(float(w[3]) * sin(PI * clampf(i / 11.0 * 0.96 + 0.02, 0.0, 1.0)))
				_sweep(st, _curve(12, func(t: float) -> Vector3: return Vector3(w[0] * (1.0 - 0.45 * t * t), w[1], t * w[2])), gr, Color(1, 0.7, 0.35), Color(1, 1, 0.95), 6)
		"crack":    # 지그재그로 갈라진 땅 금: 굵은 줄기 7개와 잔가지 (반지름 1)
			for k in 7:
				var d := _dir(k * TAU / 7.0 + rng.randf_range(-0.15, 0.15))
				var len := rng.randf_range(0.7, 1.0)
				var last := Vector3.ZERO
				var lw := 0.075
				for i in range(1, 5):
					var t := i / 4.0
					var side := 0.0 if i == 4 else (0.09 if i % 2 else -0.09)
					var p := d * len * t + d.cross(Vector3.UP) * side
					var w := 0.075 * (1.0 - t) + 0.006
					_strip(st, last, p, lw, w)
					if i == 2:
						_strip(st, p, p + d.rotated(Vector3.UP, 0.8) * 0.2, w * 0.8, 0.004)
					last = p
					lw = w
		"saucer":    # UFO: 보라 쇠 접시 + 분홍 유리 뚜껑 + 노란 불빛 여덟 (지름 약 1)
			_lathe(st, [[0.0, -0.13], [0.16, -0.13], [0.3, -0.07], [0.52, 0.0], [0.5, 0.05], [0.3, 0.12], [0.22, 0.14]],
				[Color(1, 0.95, 0.6), Color(1, 0.8, 0.95), Color(0.3, 0.2, 0.5), Color(0.5, 0.32, 0.8), Color(0.62, 0.45, 0.95), Color(0.42, 0.26, 0.7), Color(0.42, 0.26, 0.7)], 24)
			_lathe(st, [[0.22, 0.13], [0.21, 0.22], [0.15, 0.3], [0.07, 0.345], [0.0, 0.355]],
				[Color(1, 0.3, 0.75), Color(1, 0.4, 0.8), Color(1, 0.6, 0.9), Color(1, 0.88, 1), Color.WHITE], 16)
			for k in 8:
				_ball(st, _dir(k * TAU / 8.0) * 0.44 + Vector3(0, 0.075, 0), 0.055, Color(1, 0.88, 0.2))
		"snow":    # 눈덩이: 울퉁불퉁 뭉친 눈과 푸른 그늘 (지름 1)
			_ball(st, Vector3.ZERO, 0.44, Color(0.9, 0.96, 1.0), 16)
			for k in 13:
				var y := 1.0 - 2.0 * (k + 0.5) / 13.0
				var a := k * 2.39996
				var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
				_ball(st, d * 0.31, 0.19, Color.WHITE if k % 3 else Color(0.5, 0.76, 1.0), 10)
		"rock":    # 굴러가는 바위: 각진 바위에 이끼 (지름 1)
			_rock_ball(st, rng, 0.5, Color(0.4, 0.35, 0.33), Color(0.7, 0.62, 0.55))
		"chip":    # 튀는 조각: 각진 보석 (길이 1, 색은 재질로)
			_gem(st, rng, Vector3(0, -0.05, 0), Vector3.UP, 0.3, 0.55, Color(0.7, 0.7, 0.7), Color.WHITE, 5, 0.12)
			_gem(st, rng, Vector3(0, 0.05, 0), Vector3.DOWN, 0.3, 0.45, Color(0.7, 0.7, 0.7), Color(0.6, 0.6, 0.6), 5, 0.12)
		"star":    # 통통한 별 (폭 1, 앞이 +z, 색은 재질로)
			for k in 10:
				var a := _star_pt(k)
				var b := _star_pt(k + 1)
				var sh := Color.WHITE if k % 2 else Color(0.82, 0.82, 0.82)
				_tri(st, a, b, Vector3(0, 0, 0.17), Vector3.ZERO, sh, sh, Color.WHITE)
				_tri(st, a, b, Vector3(0, 0, -0.17), Vector3.ZERO, sh, sh, sh)
		"poop":    # 꼬마 똥 조각: 돌돌 말린 똥 (높이 1, 색은 재질로)
			var sp: Array = []
			var sr: Array = []
			for i in 22:
				var t := i / 21.0
				sp.append(_dir(t * TAU * 2.4) * 0.3 * (1.0 - t) + Vector3(0, -0.4 + t * 0.85, 0))
				sr.append(0.2 * (1.0 - t) + 0.02)
			_sweep(st, sp, sr, Color(0.75, 0.75, 0.75), Color.WHITE, 6)
		"shield":    # 근육 갑옷 방패: 금테 두른 근육 방패, 바깥(+z)으로 볼록 (폭 1)
			var hx := [Vector2(0, 0.55), Vector2(0.45, 0.32), Vector2(0.4, -0.2), Vector2(0, -0.55), Vector2(-0.4, -0.2), Vector2(-0.45, 0.32)]
			var ins := Vector3(0, 0, -0.5)
			for i in 6:
				var a: Vector2 = hx[i]
				var b: Vector2 = hx[(i + 1) % 6]
				var a3 := Vector3(a.x, a.y, -0.05)
				var b3 := Vector3(b.x, b.y, -0.05)
				var ia := Vector3(a.x * 0.76, a.y * 0.76, 0.1)
				var ib := Vector3(b.x * 0.76, b.y * 0.76, 0.1)
				var g0 := Color(1, 0.62, 0.1)
				var g1 := Color(1, 0.92, 0.4)
				_quad(st, a3, b3, ib, ia, ins, g0, g0, g1, g1)
				var body := Color(0.9, 0.32, 0.16) if i % 2 else Color(1.0, 0.46, 0.22)
				_tri(st, ia, ib, Vector3(0, 0, 0.22), ins, body, body, Color(1, 0.72, 0.45))
				_tri(st, a3, b3, Vector3(0, 0, -0.06), Vector3(0, 0, 1), g0, g0, g0)
		"mind":    # 염력 파동: 휘어진 빛 띠 다섯이 바깥으로 감겨 나가요 (반지름 1)
			for k in 5:
				var mp: Array = []
				var mr: Array = []
				for i in 16:
					var t := i / 15.0
					mp.append(_dir(k * TAU / 5.0 + t * 1.9) * (0.45 + 0.55 * t) + Vector3(0, 0.1 + 0.16 * sin(t * PI), 0))
					mr.append(0.085 * sin(PI * clampf(t * 0.96 + 0.02, 0.0, 1.0)))
				_sweep(st, mp, mr, Color(0.5, 0.2, 1.0), Color(1.0, 0.6, 1.0), 7)


static func _curve(n: int, f: Callable) -> Array:
	var out: Array = []
	for i in n:
		out.append(f.call(float(i) / (n - 1)))
	return out


static func _dir(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


static func _tooth(i: int) -> float:
	return [1.12, 0.82, 0.98, 0.82][i % 4]


static func _star_pt(k: int) -> Vector3:
	var a := PI / 2.0 + k * PI / 5.0
	var r := 0.5 if k % 2 == 0 else 0.24
	return Vector3(cos(a) * r, sin(a) * r, 0)


static func _swirl(st: SurfaceTool, water: bool) -> void:
	var nr := 12
	var na := 60
	for i in nr:
		for k in na:
			var v: Array = []
			var c: Array = []
			for q in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var r := float(q[0]) / nr
				var an := TAU * float(q[1]) / na
				var arm := 0.5 + 0.5 * sin(an * (4.0 if water else 5.0) + r * 9.0)
				var lift := arm * arm * 0.12 * sin(PI * r)
				if water:
					v.append(_dir(an) * r + Vector3(0, 0.04 + 0.3 * r * r + lift, 0))
					var base := Color(0.04, 0.2, 0.6).lerp(Color(0.2, 0.62, 1.0), r)
					c.append(Color(0.96, 1.0, 1.0) if arm > 0.85 or r > 0.95 else base.lerp(Color(0.5, 0.85, 1.0), arm * 0.4))
				else:    # 블랙홀: 가장자리가 나선 모양으로 들쭉날쭉
					v.append(_dir(an) * r * (0.93 + 0.07 * arm) + Vector3(0, 0.05 + lift * 1.4, 0))
					var dark := Color(0.05, 0.01, 0.12).lerp(Color(0.38, 0.16, 0.8), r)
					c.append(Color(1.0, 0.62, 1.0) if arm > 0.88 else dark.lerp(Color(0.68, 0.32, 1.0), arm * 0.6))
			_quad(st, v[0], v[1], v[2], v[3], Vector3(0, -5, 0), c[0], c[1], c[2], c[3])


## 유리구슬: 하얀 물결 띠와 진한 띠가 감긴 구슬 (지름 1)
static func _marble(st: SurfaceTool, col: Color) -> void:
	var u := 28
	var w := 16
	for i in w:
		for k in u:
			var v: Array = []
			var c: Array = []
			for q in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var th := PI * float(q[0]) / w
				var ph := TAU * float(q[1]) / u
				v.append(Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)) * 0.5)
				var s := sin(ph * 2.0 + th * 4.0)
				c.append(Color.WHITE if s > 0.6 else (col.darkened(0.4) if s < -0.7 else col))
			_quad(st, v[0], v[1], v[2], v[3], Vector3.ZERO, c[0], c[1], c[2], c[3])


## 번개 줄기: 뾰족하게 꺾이며 곁가지가 뻗어요 (높이 7, 이름 끝 숫자마다 다른 모양)
static func _bolt(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var pts: Array = [Vector3.ZERO]
	var rad: Array = [0.05]
	for i in range(1, 8):
		pts.append(Vector3((0.32 if i % 2 else -0.32) * rng.randf_range(0.6, 1.3), i, rng.randf_range(-0.15, 0.15)))
		rad.append(0.19 + 0.02 * i)
	_sweep(st, pts, rad, Color(1, 1, 0.92), Color(1, 0.85, 0.3), 4)
	for b in [2, 4, 5]:
		var s := 1.0 if b % 2 else -1.0
		var p: Vector3 = pts[b]
		_sweep(st, [p, p + Vector3(0.45 * s, -0.25, 0.1), p + Vector3(0.6 * s, -0.75, 0), p + Vector3(1.0 * s, -1.0, 0.1)], [0.13, 0.11, 0.08, 0.005], Color(1, 0.95, 0.5), Color(1, 0.8, 0.25), 4)


# ---------------------------------------------------------------- 도형 재료

## 세모 하나. inside(모양 안쪽 점)의 반대쪽이 바깥이에요
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, inside: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	var arr := [[a, ca], [b, cb], [c, cc]]
	if n.dot((a + b + c) / 3.0 - inside) > 0.0:    # 고도는 시계 방향이 앞면이에요
		arr = [[a, ca], [c, cc], [b, cb]]
	else:
		n = -n
	for v in arr:
		st.set_color(v[1])
		# 꼭짓점 쪽으로 살짝 벌려요: 각은 살고 외곽선은 끊기지 않아요
		st.set_normal((n * 0.7 + (v[0] - inside).normalized() * 0.5).normalized())
		st.add_vertex(v[0])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	_tri(st, a, b, c, inside, ca, cb, cc)
	_tri(st, a, c, d, inside, ca, cc, cd)


## 각진 기둥 보석: 밑동 → 어깨 → 뾰족한 끝. 면마다 밝기가 달라 반짝여 보여요
static func _gem(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, dir: Vector3, r: float, h: float, low: Color, high: Color, sides: int, jag: float, shoulder := 0.62) -> void:
	var b := Kit.basis_along(dir)
	var base: Array = []
	var sh: Array = []
	for i in sides:
		var d := _dir(TAU * i / sides)
		base.append(at + b * (d * r * 0.8))
		sh.append(at + b * (d * r * (1.0 + rng.randf_range(-jag, jag)) + Vector3(0, h * (shoulder + rng.randf_range(-jag, jag) * 0.4), 0)))
	var top := at + b * Vector3(rng.randf_range(-jag, jag) * r, h, rng.randf_range(-jag, jag) * r)
	var mid := at + b * Vector3(0, h * 0.4, 0)
	for i in sides:
		var j := (i + 1) % sides
		var s := 0.16 * (i % 2) + 0.06 * (i % 3)
		var c0 := low.lerp(high, 0.05 + s)
		var c1 := low.lerp(high, 0.4 + s)
		var c2 := low.lerp(high, 0.7 + s)
		_quad(st, base[i], base[j], sh[j], sh[i], mid, c0, c0, c1, c1)
		_tri(st, sh[i], sh[j], top, mid, c2, c2, high)


## 점들을 따라가는 둥근 줄기 (두께가 점마다 달라요)
static func _sweep(st: SurfaceTool, pts: Array, rad: Array, c0: Color, c1: Color, sides := 8) -> void:
	var rings: Array = []
	var n := pts.size()
	for i in n:
		var dir: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := dir.cross(Vector3.BACK if absf(dir.y) > 0.8 else Vector3.UP).normalized()
		var y := x.cross(dir).normalized()
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides
			ring.append((pts[i] as Vector3) + (x * cos(a) + y * sin(a)) * float(rad[i]))
		rings.append(ring)
	for i in n - 1:
		var ca := c0.lerp(c1, float(i) / (n - 1))
		var cb := c0.lerp(c1, float(i + 1) / (n - 1))
		var ctr: Vector3 = (pts[i] + pts[i + 1]) * 0.5
		for k in sides:
			var j := (k + 1) % sides
			if sides < 6:    # 번개처럼 각진 것
				_quad(st, rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], ctr, ca, ca, cb, cb)
				continue
			var c0p: Vector3 = pts[i]
			var c1p: Vector3 = pts[i + 1]
			var va := [rings[i][k], c0p, ca]
			var vb := [rings[i][j], c0p, ca]
			var vc := [rings[i + 1][j], c1p, cb]
			var vd := [rings[i + 1][k], c1p, cb]
			var geo := (vb[0] - va[0] as Vector3).cross(vc[0] - va[0])
			var flip := geo.dot((va[0] + vc[0]) * 0.5 - ctr) > 0.0    # 고도는 시계 방향이 앞면이에요
			for q in ([va, vc, vb, va, vd, vc] if flip else [va, vb, vc, va, vc, vd]):
				st.set_color(q[2])
				st.set_normal(((q[0] as Vector3) - (q[1] as Vector3)).normalized())
				st.add_vertex(q[0])
	for e in [0, n - 1]:    # 양 끝 막기
		var ec := c0 if e == 0 else c1
		var ins: Vector3 = pts[1] if e == 0 else pts[n - 2]
		for k in sides:
			_tri(st, rings[e][k], rings[e][(k + 1) % sides], pts[e], ins, ec, ec, ec)


## 물레로 돌린 모양: prof = [[반지름, 높이], ...]
static func _lathe(st: SurfaceTool, prof: Array, cols: Array, sides: int) -> void:
	for i in prof.size() - 1:
		var y0 := Vector3(0, prof[i][1], 0)
		var y1 := Vector3(0, prof[i + 1][1], 0)
		for k in sides:
			var d0 := _dir(TAU * k / sides)
			var d1 := _dir(TAU * (k + 1) / sides)
			_quad(st, d0 * prof[i][0] + y0, d1 * prof[i][0] + y0, d1 * prof[i + 1][0] + y1, d0 * prof[i + 1][0] + y1, Vector3(0, 0.03, 0), cols[i], cols[i], cols[i + 1], cols[i + 1])


static func _ball(st: SurfaceTool, at: Vector3, r: float, col: Color, seg := 8) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = seg / 2
	var arr := m.get_mesh_arrays()
	for k in arr[Mesh.ARRAY_INDEX]:
		st.set_color(col)
		st.set_normal(arr[Mesh.ARRAY_NORMAL][k])
		st.add_vertex(at + arr[Mesh.ARRAY_VERTEX][k])


## 각진 바위 공: 면마다 색이 조금씩 다르고 군데군데 이끼
static func _rock_ball(st: SurfaceTool, rng: RandomNumberGenerator, r: float, low: Color, high: Color) -> void:
	var nu := 8
	var nv := 5
	var g: Array = []
	for i in nv + 1:
		var row: Array = []
		for k in nu:
			var th := PI * float(i) / nv
			var ph := TAU * (k + 0.5 * (i % 2)) / nu
			var rr := r * (rng.randf_range(0.86, 1.06) if i > 0 and i < nv else 0.92)
			row.append(Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)) * rr)
		g.append(row)
	for i in nv:
		for k in nu:
			var j := (k + 1) % nu
			var c := low.lerp(high, rng.randf())
			if rng.randf() < 0.14:
				c = Color(0.42, 0.6, 0.25)
			_quad(st, g[i][k], g[i][j], g[i + 1][j], g[i + 1][k], Vector3.ZERO, c, c, c, c)


## 땅 위 납작한 금 한 토막 (위를 봐요)
static func _strip(st: SurfaceTool, a: Vector3, b: Vector3, wa: float, wb: float) -> void:
	var s := (b - a).normalized().cross(Vector3.UP)
	var c := Color(0.13, 0.06, 0.04)
	_quad(st, a + s * wa, a - s * wa, b - s * wb, b + s * wb, Vector3(0, -9, 0), c, c, c, c)
