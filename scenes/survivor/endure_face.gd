extends Node3D
## 똥건 "참았다가 한 방!" 얼굴 (2026-12-30). 몸 크기는 그대로 두고 얼굴색·입·눈썹·김만 바꿔요.
## 50%부터 이마가 발그레 + 콧김, 80%부터 새빨갛고 김이 모락모락, 들이받을 땐 크게 외치고, 끝나면 별이 빙글.
const Kit := preload("res://scripts/view3d/kit3d.gd")
const SkillFx := preload("res://scenes/survivor/skill_fx.gd")
const WARM := 0.5
const HOT := 0.8
const DIZZY := 1.3

var hero: Node3D
var _mode := ""
var _t := 0.0
var _heat := 0.0
var _dizzy := 0.0
var _faces := {}
var _snorts: Array[MeshInstance3D] = []
var _steams: Array[MeshInstance3D] = []
var _stars: Node3D
var _mats: Array[ShaderMaterial] = []
var _base: Array[Material] = []
static var _shader: Shader


func _process(delta: float) -> void:
	_t += delta
	var blow: bool = hero._act == "giant"
	var want := ""
	if hero.god:
		want = ""
		_dizzy = 0.0
	elif blow:
		want = "hot" if hero._act_u < 0.28 else "shout"
		_dizzy = DIZZY
	elif _dizzy > 0.0:
		_dizzy -= delta
		want = "dizzy"
	elif hero.endure >= HOT:
		want = "hot"
	elif hero.endure >= WARM:
		want = "warm"
	if want == "" and _mode == "" and _heat <= 0.0:
		return
	if want != _mode:
		_mode = want
		_show_face()
	var to: float = {"warm": 0.55, "hot": 1.0, "shout": 1.0}.get(_mode, 0.0)
	_heat = move_toward(_heat, to, delta * (3.0 if to > _heat else 1.1))
	_paint(hero.god)
	_steam()
	if _stars and _mode == "dizzy":
		_stars.rotation.y = _t * 5.0
		_stars.scale = Vector3.ONE * clampf(minf(_dizzy * 4.0, (DIZZY - _dizzy) * 6.0), 0.01, 1.0)


func _show_face() -> void:
	if _faces.is_empty():
		_build()
	for m in hero._smile_parts:
		m.visible = _mode == "" or _mode == "dizzy"
	for k in _faces:
		for n in _faces[k]:
			n.visible = k == _mode
	for n in _snorts + _steams:
		n.visible = false
	_stars.visible = _mode == "dizzy"


# ------------------------------------------------------------------ 만들기

func _build() -> void:
	var fy: float = hero._face_y
	# 50%: 꾹 다문 물결 입
	var w := PackedVector2Array()
	for i in 42:
		var up := i < 21
		var t := i / 20.0 if up else (41 - i) / 20.0
		w.append(Vector2(-0.22 + 0.44 * t, fy - 0.42 + 0.028 * sin(t * TAU * 1.5) + (0.028 if up else -0.028)))
	_faces["warm"] = [_patch(w, 0.05, Kit.INK)] + _brows(0.22, 0.24)
	# 80%: 이를 꽉
	var y := fy - 0.42
	var hot: Array = [_patch(_oval(Vector2(0, y), 0.335, 0.13), 0.03, Kit.INK), _patch(_oval(Vector2(0, y), 0.3, 0.1), 0.038, Color.WHITE),
		_patch(_rect(0, y, 0.3, 0.011), 0.046, Kit.INK)]
	for k in 5:
		hot.append(_patch(_rect((k - 2) * 0.108, y, 0.009, 0.085), 0.046, Kit.INK))
	hot.append(_vein(Vector3(0.3, fy + 0.4, 0.62), 0.15))
	_faces["hot"] = hot + _brows(0.5, 0.2)
	# 한 방: 크게 외치는 입
	_faces["shout"] = [_patch(_oval(Vector2(0, y), 0.33, 0.2), 0.03, Kit.INK), _patch(_oval(Vector2(0, y), 0.3, 0.17), 0.038, Color(0.55, 0.06, 0.1)),
		_patch(_oval(Vector2(0, y - 0.085), 0.19, 0.075), 0.046, Color(1, 0.5, 0.55)),
		_patch(PackedVector2Array([Vector2(-0.2, y + 0.118), Vector2(0.2, y + 0.118), Vector2(0.17, y + 0.06), Vector2(-0.17, y + 0.06)]), 0.046, Color.WHITE)] + _brows(0.5, 0.2)
	for i in 6:
		_snorts.append(cloud(self, Color(0.97, 0.97, 1.0)))
	for i in 8:
		_steams.append(cloud(self, Color(0.97, 0.97, 1.0)))
	_stars = Node3D.new()
	_stars.position = Vector3(0, fy + 0.8, 0)
	add_child(_stars)
	for k in 5:
		var a := TAU * k / 5.0
		var st := SkillFx.put(_stars, "star", Vector3(cos(a) * 0.85, 0.08 * sin(a * 2.0), sin(a) * 0.85), Color(1, 0.85, 0.2), 0.4)
		st.scale = Vector3.ONE * 0.36
		st.rotation.y = PI / 2 - a


func _patch(pts: PackedVector2Array, off: float, col: Color) -> MeshInstance3D:
	var m: MeshInstance3D = hero._ball_patch(pts, Vector3(0, 0.97, 0), Vector3(0.85, 0.493, 0.782), off, col)
	m.material_override = Kit.mat(col, 0.0, 0.5, true, false)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _oval(c: Vector2, w: float, h: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 28:
		var a := PI - TAU * i / 28.0
		p.append(c + Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.75) * w, signf(sin(a)) * pow(absf(sin(a)), 0.75) * h))
	return p


func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x - w, y + h), Vector2(x + w, y + h), Vector2(x + w, y - h), Vector2(x - w, y - h)])


func _brows(tilt: float, dy: float) -> Array:
	var out := []
	for sx in [-1.0, 1.0]:
		var c := Kit.capsule(self, 0.055, 0.34, Color(0.2, 0.07, 0.04), Vector3(sx * 0.22, hero._face_y + dy, 0.64), false)
		c.rotation.z = PI / 2 + sx * tilt
		out.append(c)
	return out


## 화난 핏줄: 가운데를 보고 꺾인 통통한 줄 네 개
func _vein(at: Vector3, r: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	for k in 4:
		var a := TAU * k / 4.0 + 0.2
		var x := Vector3(cos(a), sin(a), 0)
		var y := Vector3(-sin(a), cos(a), 0)
		for q in [[x, y], [y, x]]:
			var c := Kit.capsule(n, r * 0.17, r * 1.05, Color(0.36, 0.0, 0.05), (x + y) * r * 0.28 + (q[0] as Vector3) * r * 0.42, false)
			c.rotation.z = atan2((q[0] as Vector3).y, (q[0] as Vector3).x) - PI / 2
	return n


static var _cloud: Mesh
## 뭉게 김 한 덩이 (메시 하나)
static func cloud(par: Node, col: Color) -> MeshInstance3D:
	if _cloud == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[Vector3.ZERO, 1.0], [Vector3(0.75, 0.2, 0.1), 0.7], [Vector3(-0.7, 0.25, 0.0), 0.75], [Vector3(0.1, 0.7, 0.0), 0.72]]:
			SkillFx._ball(st, q[0], q[1], Color.WHITE, 12)
		_cloud = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _cloud
	mi.material_override = SkillFx.mat(col, 0.25)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(mi)
	return mi


# ------------------------------------------------------------------ 움직이기

## 콧김은 볼 옆으로 푸슉푸슉, 김은 머리 위로 피어올라요
func _steam() -> void:
	var fy: float = hero._face_y
	if _mode == "warm" or _mode == "hot":
		var big := 1.0 if _mode == "hot" else 0.78
		for i in _snorts.size():
			var sx := -1.0 if i % 2 else 1.0
			var u := fposmod(_t * (1.5 if _mode == "hot" else 0.9) - (i / 2) * 0.13, 1.0) / 0.75
			var n := _snorts[i]
			n.visible = u < 1.0
			if n.visible:
				var go := 1.0 - pow(1.0 - u, 2.0)
				n.position = Vector3(sx * (0.5 + 0.75 * go * big), fy - 0.2 + 0.22 * go, 0.6)
				n.rotation.z = i * 0.9
				n.scale = Vector3.ONE * (0.05 + 0.14 * go) * big * minf((1.0 - u) * 4.0, 1.0)
	if _mode == "hot":
		for i in _steams.size():
			var sx2 := -1.0 if i % 2 else 1.0
			var u2 := fposmod(_t * 0.8 + (i / 2) * 0.25, 1.0)
			var n2 := _steams[i]
			n2.visible = true
			n2.position = Vector3(sx2 * (0.42 + 0.3 * u2) + sin(u2 * 6.0 + i) * 0.06, fy + 0.6 + 1.1 * u2, -0.05)
			n2.rotation.z = i * 0.9 + u2
			n2.scale = Vector3.ONE * (0.06 + 0.13 * u2) * minf((1.0 - u2) * 4.0, 1.0)


## 머리 덩이 색: 이마 가운데에서부터 빨갛게 번져요. 몸 기준 자리로 계산해서 움직여도 안 흔들려요
func _paint(god: bool) -> void:
	if god or _heat <= 0.0:
		if not god:    # 각성이면 각성 색을 hero가 이미 칠했어요
			for i in _base.size():
				if hero._tiers[i].material_override == _mats[i]:
					hero._tiers[i].material_override = _base[i]
		_base.clear()
		_heat = 0.0
		return
	if _shader == null:
		var c: String = Kit.TOON_CODE
		c = c.replace("varying vec3 wp;", "varying vec3 wp;\nvarying vec3 bp;\nuniform vec3 tp; uniform vec3 ts; uniform vec3 hc; uniform float hr = 0.5; uniform float ha = 0.0; uniform vec4 hcol : source_color;")
		c = c.replace("void vertex() {", "void vertex() {\n\tbp = VERTEX * ts + tp;")
		c = c.replace("void fragment() {", "void fragment() {\n\tfloat hh = ha * (1.0 - smoothstep(hr * 0.35, hr, length((bp - hc) * vec3(0.8, 1.0, 0.8))));\n\tvec3 base = mix(albedo.rgb, hcol.rgb, hh);")
		c = c.replace("ALBEDO = albedo.rgb *", "ALBEDO = base *").replace("EMISSION = albedo.rgb * emission_energy;", "EMISSION = base * hh * emission_energy;")
		_shader = Shader.new()
		_shader.code = c
	if _base.is_empty():
		_mats.clear()
		for t in hero._tiers:
			var old: Material = t.material_override
			_base.append(old)
			var m := ShaderMaterial.new()
			m.shader = _shader
			for k in ["albedo", "grain", "rim_amount", "gloss"]:
				m.set_shader_parameter(k, old.get_shader_parameter(k))
			m.set_shader_parameter("tp", t.position)
			m.set_shader_parameter("ts", t.scale)
			m.set_shader_parameter("hc", Vector3(0, hero._face_y + 0.38, 0.42))
			m.next_pass = Kit.outline_mat()
			_mats.append(m)
			t.material_override = m
	var glow := (0.28 + 0.12 * sin(_t * 9.0)) * _heat if _mode != "shout" else 0.5
	for m in _mats:
		m.set_shader_parameter("ha", minf(_heat * 1.6, 1.0))
		m.set_shader_parameter("hr", 0.9 + 2.0 * maxf(_heat - 0.55, 0.0))
		m.set_shader_parameter("emission_energy", glow)
		m.set_shader_parameter("hcol", Color(1.0, 0.17, 0.1).lerp(Color(1.0, 0.08, 0.03), _heat))
