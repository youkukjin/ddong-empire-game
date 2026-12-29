extends RefCounted
## 쓰러졌을 때 결과 창 위에 크게 나오는 지친 캐릭터 그림 (2026-12-06 주인님: "게임오버시 캐릭터 사망 모션").
## 플레이한 영웅이 (입은 옷 그대로) 땀을 뻘뻘 흘리고, 눈이 X자가 되고, 별이 빙글빙글 돌며,
## 털썩 떨어져 납작하게 축 처져요. 귀여운 느낌을 지키려고 피나 무서운 표현은 없어요.
##   var v := DeathPortrait.make("prince", Vector2(300, 260))   # SubViewportContainer

const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")

const SWEAT := Color(0.55, 0.85, 1.0)
const INK := Color(0.1, 0.05, 0.04)


static func make(hid: String, size: Vector2, muscle := {}) -> SubViewportContainer:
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
	env.environment.ambient_light_color = Color(0.85, 0.8, 0.78)
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -25, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	var rig := Rig.new()
	rig.hid = hid
	rig.muscle = muscle
	rig.cam = cam
	rig.aspect = size.x / size.y
	vp.add_child(rig)
	return box


class Rig extends Node3D:
	var hid := "kid"
	var muscle := {}         # 똥건이 이번 판에 키운 근육
	var cam: Camera3D
	var aspect := 1.0
	var hero: Node3D
	var body: Node3D
	var gag: Node
	var _t := 0.0
	var _top := 1.2          # 머리 꼭대기 높이 (처지기 전)
	var _half := 0.6         # 몸 가로 반폭
	var _stars: Node3D
	var _drops: Array[MeshInstance3D] = []
	var _eyes_done := false

	func _ready() -> void:
		process_priority = 100    # 영웅 자신의 움직임보다 나중에 해서 처진 자세가 덮어써요
		hero = HeroModels.make_dressed(hid)
		hero.rotation.y = deg_to_rad(-18.0)
		add_child(hero)
		if hero.has_method("set_muscle"):
			hero.set_muscle(muscle, true)
		body = hero.get("_body")
		gag = HeroModels.gag_of(hero)
		if body == null:
			body = hero
		# 크기 재기: 몸 전체가 들어가게 카메라를 맞춰요
		var box := AABB()
		var first := true
		for n in hero.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var a: AABB = mi.global_transform * mi.get_aabb()
			box = a if first else box.merge(a)
			first = false
		_top = maxf(box.end.y, 1.0)
		_half = maxf(box.size.x * 0.5, 0.5)
		var h := _top + 0.9    # 위에 별·땀 자리
		var w := _half * 2.0 + 0.9
		var need := maxf(h, w / aspect)
		var grown: bool = not (muscle.values().max() in [null, 0])    # 근육이 커진 똥건은 조금 더 멀리, 늘어진 주먹까지 보이게
		var dist := need * 0.5 / tan(deg_to_rad(15.0)) * (1.12 if grown else 0.92)
		var cy := h * 0.5 - (0.4 if grown else 0.1)
		cam.look_at_from_position(Vector3(0, cy + 0.35, dist), Vector3(0, cy, 0), Vector3.UP)
		_x_eyes()
		_stars = Node3D.new()
		add_child(_stars)
		for k in 3:
			var st := Kit.sphere(_stars, 0.1, Color(1.0, 0.9, 0.35), Vector3(cos(TAU * k / 3.0), 0, sin(TAU * k / 3.0)) * (_half * 0.55 + 0.1), Vector3(1, 1, 1), 0.8, false)
			st.scale = Vector3(1.0, 1.0, 1.0)
		for k in 4:
			var d := Kit.sphere(self, 0.085, SWEAT, Vector3.ZERO, Vector3(0.75, 1.25, 0.75), 0.35)
			_drops.append(d)

	## 눈을 X자로 (눈알은 숨겨요)
	func _x_eyes() -> void:
		for n in hero.find_children("*", "Node3D", true, false):
			if not n.has_meta("eye_r"):
				continue
			var e := n as Node3D
			var r: float = e.get_meta("eye_r")
			for c in e.get_children():
				(c as Node3D).visible = false
			for sgn in [-1.0, 1.0]:
				var bar := Kit.box(e, Vector3(r * 1.7, r * 0.38, r * 0.3), INK, Vector3(0, 0, r * 0.4), 0.0, false)
				bar.rotation.z = sgn * PI / 4.0

	func _process(delta: float) -> void:
		_t += delta
		if body == null:
			return
		if gag:
			gag.set("_next", 1e9)    # 대기 몸짓이 처진 자세를 풀지 않게
		# 위에서 털썩 떨어져 통통 튕기다 납작하게 처져요
		var fall := clampf(_t / 0.45, 0.0, 1.0)
		var y := (1.0 - fall * fall) * 1.6
		if _t > 0.45:
			y += absf(sin((_t - 0.45) * 9.0)) * 0.28 * exp(-(_t - 0.45) * 4.5)
		var squash := 0.0
		if _t > 0.42:
			squash = exp(-(_t - 0.42) * 5.0) * 0.25
		var slump := smoothstep(0.4, 1.1, _t)
		var breathe := sin(_t * 2.2) * 0.012
		body.position = Vector3(0, y - 0.04 * slump, 0)
		body.rotation = Vector3(0.14 * slump, 0, 0.3 * slump + sin(_t * 1.6) * 0.03)
		body.scale = Vector3(1.0 + 0.1 * slump + squash, 0.86 - 0.02 * slump - squash + breathe, 1.0 + 0.1 * slump + squash)
		var ty := _top * 0.86 + 0.3
		_stars.position = Vector3(0, ty, 0)
		_stars.rotation.y = _t * 3.2
		for k in _drops.size():
			# 이마에서 맺혀 주르륵 흘러내려요
			var ph := fposmod(_t * 0.9 + k * 0.27, 1.0)
			var side := -1.0 if k % 2 == 0 else 1.0
			var d := _drops[k]
			d.visible = _t > 0.5
			d.position = Vector3(side * (_half * (0.62 + 0.1 * (k / 2))), _top * (0.88 - 0.35 * ph), _half * 0.5)
			d.scale = Vector3(0.75, 1.25, 0.75) * (0.4 + 0.9 * sin(ph * PI))
