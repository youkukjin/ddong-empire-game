extends RefCounted
## 서바이버 캐릭터 3D 모습 (2026-11-28 사용자: "케릭터들도 만들고 초반에는 약한 똥들").
## 똥 왕자는 장에서 쓰던 Prince3D 그대로, 나머지는 크기·색·소품이 다른 똥들.
## 모두 pose, blink, god, turn_deg 를 가져서 서바이버 화면이 똑같이 다룰 수 있어요.

const Kit := preload("res://scripts/view3d/kit3d.gd")
const Prince3D := preload("res://scripts/view3d/prince_3d.gd")


static func make(id: String) -> Node3D:
	if id == "prince":
		var p := Prince3D.new()
		p.turn_deg = 0.0
		return p
	var h := HeroPoop.new()
	h.id = id
	return h


## 고른 장비가 몸에 보여요 (2026-11-28 사용자: "갑옷 착용하면 이미지도 갑옷 입은 이미지로").
## gear: {"armor": 단계, "cape": 단계, "crown": 단계, "thorns": 단계}. 바뀔 때만 다시 만들어요.
static func apply_gear(hero: Node3D, gear: Dictionary) -> void:
	var key := str(gear)
	if hero.get_meta("gear_key", "") == key:
		return
	hero.set_meta("gear_key", key)
	var holder: Node3D = hero.get("_body") if hero.get("_body") != null else hero
	var old := holder.get_node_or_null("Gear")
	if old:
		old.free()
	var g := Node3D.new()
	g.name = "Gear"
	holder.add_child(g)
	var is_prince := hero is Prince3D
	var h := 1.75 if is_prince else 1.35
	var w := 0.9 if is_prince else 0.72
	var steel := Color(0.75, 0.78, 0.84)
	var gold := Color(0.9, 0.68, 0.2)
	var armor := int(gear.get("armor", 0))
	if armor > 0:
		# 가슴 갑옷 + 어깨 보호대 (3단계부터 금테, 5단계는 투구 깃)
		Kit.sphere(g, w * 0.78, steel, Vector3(0, h * 0.42, 0.06), Vector3(1.0, 0.62, 0.9))
		Kit.box(g, Vector3(w * 0.08, h * 0.3, 0.06), gold if armor >= 3 else steel.darkened(0.2), Vector3(0, h * 0.42, w * 0.72))
		for sx in [-1.0, 1.0]:
			Kit.sphere(g, w * 0.26, steel.darkened(0.08), Vector3(sx * w * 0.72, h * 0.6, 0), Vector3(1, 0.7, 1))
			if armor >= 3:
				Kit.torus(g, w * 0.2, w * 0.27, gold, Vector3(sx * w * 0.72, h * 0.6, 0))
		if armor >= 5:
			Kit.spike(g, 0.08, 0.35, Color(0.85, 0.15, 0.2), Vector3(0, h * 1.02, -0.05), Vector3(0, 1, -0.4))
	var cape := int(gear.get("cape", 0))
	if cape > 0:
		var c := Kit.prism(g, Vector3(w * 1.5, h * 0.75, 0.08), Color(0.7, 0.14, 0.2), Vector3(0, h * 0.4, -w * 0.75))
		c.rotation.x = 0.2
		c.rotation.y = PI
		Kit.torus(g, w * 0.3, w * 0.42, gold, Vector3(0, h * 0.72, -w * 0.3)).rotation.x = 0.3
	var crown := int(gear.get("crown", 0))
	if crown > 0 and not is_prince:
		Kit.cylinder(g, 0.24, 0.22, 0.14, gold, Vector3(0, h * 1.02, 0), 0.2)
		for i in 5:
			var a := TAU * i / 5.0
			Kit.cylinder(g, 0.0, 0.07, 0.22, gold, Vector3(cos(a) * 0.2, h * 1.02 + 0.16, sin(a) * 0.2), 0.2)
	elif crown > 0:
		Kit.sphere(g, 0.1, Color(0.2, 0.5, 0.95), Vector3(0, 1.82, 0.33), Vector3.ONE, 1.0, false)
	_equip_models(g, gear.get("equip", []), h, w, is_prince)
	var thorns := int(gear.get("thorns", 0))
	if thorns > 0:
		for i in 10:
			var a := TAU * i / 10.0
			var d := Vector3(cos(a), 0.25, sin(a)).normalized()
			Kit.spike(g, 0.06, 0.28, Color(0.88, 0.86, 0.75), Vector3(cos(a) * w * 0.85, h * 0.28, sin(a) * w * 0.8), d)


## 똥 옷장 장비 모양 (모자는 머리 위, 신발은 바닥 양쪽, 장신구는 목이나 옆)
static func _equip_models(g: Node3D, ids: Array, h: float, w: float, is_prince: bool) -> void:
	var top := h * (1.12 if is_prince else 1.0)
	for id in ids:
		match String(id):
			"hat_straw":
				Kit.cylinder(g, 0.55, 0.6, 0.05, Color(0.95, 0.82, 0.45), Vector3(0, top, 0))
				Kit.cylinder(g, 0.25, 0.3, 0.25, Color(0.95, 0.82, 0.45), Vector3(0, top + 0.14, 0))
				Kit.cylinder(g, 0.31, 0.31, 0.07, Color(0.85, 0.2, 0.2), Vector3(0, top + 0.06, 0))
			"hat_pirate":
				Kit.sphere(g, 0.38, Color(0.12, 0.1, 0.12), Vector3(0, top + 0.1, 0), Vector3(1.4, 0.55, 0.8))
				Kit.sphere(g, 0.09, Color(0.95, 0.95, 0.9), Vector3(0, top + 0.15, 0.3), Vector3.ONE, 0.2)
			"hat_propeller":
				Kit.sphere(g, 0.3, Color(0.3, 0.55, 0.95), Vector3(0, top + 0.02, 0), Vector3(1, 0.55, 1))
				Kit.cylinder(g, 0.03, 0.03, 0.2, Color(0.9, 0.9, 0.9), Vector3(0, top + 0.25, 0))
				for k in 2:
					Kit.box(g, Vector3(0.6, 0.03, 0.1), Color(1, 0.3, 0.3) if k == 0 else Color(1, 0.85, 0.2), Vector3(0, top + 0.36, 0)).rotation.y = k * PI / 2
			"hat_toilet":
				Kit.sphere(g, 0.42, Color(0.96, 0.96, 0.98), Vector3(0, top + 0.02, 0), Vector3(1, 0.45, 1.1))
				Kit.torus(g, 0.3, 0.42, Color(0.9, 0.9, 0.95), Vector3(0, top - 0.02, 0))
			"hat_cap":
				Kit.sphere(g, 0.36, Color(0.2, 0.45, 0.95), Vector3(0, top, 0), Vector3(1, 0.55, 1))
				Kit.box(g, Vector3(0.36, 0.04, 0.32), Color(0.2, 0.45, 0.95), Vector3(0, top - 0.02, 0.4))
			"hat_bucket":
				Kit.cylinder(g, 0.36, 0.28, 0.42, Color(0.65, 0.68, 0.72), Vector3(0, top + 0.12, 0)).material_override = Kit.metal(Color(0.65, 0.68, 0.72))
				Kit.torus(g, 0.3, 0.34, Color(0.4, 0.4, 0.45), Vector3(0, top + 0.34, 0)).rotation.x = PI / 2
			"hat_gasmask":
				Kit.sphere(g, 0.3, Color(0.3, 0.38, 0.25), Vector3(0, h * 0.62, w * 0.62), Vector3(1.1, 0.8, 0.6))
				for sx in [-1.0, 1.0]:
					Kit.cylinder(g, 0.1, 0.12, 0.18, Color(0.2, 0.22, 0.2), Vector3(sx * 0.2, h * 0.5, w * 0.78)).rotation.x = PI / 2
					Kit.sphere(g, 0.1, Color(0.7, 0.9, 1.0), Vector3(sx * 0.14, h * 0.7, w * 0.8), Vector3(1, 1, 0.4), 0.3)
			"hat_beanie":
				Kit.sphere(g, 0.36, Color(0.95, 0.35, 0.45), Vector3(0, top, 0), Vector3(1, 0.7, 1))
				Kit.torus(g, 0.3, 0.38, Color(1, 1, 1), Vector3(0, top - 0.06, 0))
				Kit.sphere(g, 0.12, Color(1, 1, 1), Vector3(0, top + 0.28, 0))
			"hat_miner":
				Kit.sphere(g, 0.4, Color(1, 0.8, 0.15), Vector3(0, top, 0), Vector3(1, 0.6, 1.05))
				Kit.cylinder(g, 0.1, 0.1, 0.08, Color(1, 1, 0.8), Vector3(0, top + 0.08, 0.38), 2.5).rotation.x = PI / 2
			"hat_tiara":
				Kit.torus(g, 0.22, 0.28, Color(0.95, 0.75, 0.2), Vector3(0, top + 0.05, 0))
				Kit.spike(g, 0.08, 0.6, Color(0.95, 0.95, 1.0), Vector3(0.12, top + 0.1, -0.05), Vector3(0.4, 1, -0.3))
				Kit.spike(g, 0.07, 0.5, Color(0.4, 0.6, 1.0), Vector3(-0.05, top + 0.1, -0.08), Vector3(-0.2, 1, -0.4))
			"shoe_rain", "shoe_boot", "shoe_royal":
				var bc: Color = {"shoe_rain": Color(1, 0.85, 0.1), "shoe_boot": Color(0.55, 0.58, 0.62), "shoe_royal": Color(0.95, 0.72, 0.2)}[String(id)]
				for sx in [-1.0, 1.0]:
					Kit.cylinder(g, 0.13, 0.15, 0.3, bc, Vector3(sx * w * 0.5, 0.15, w * 0.4))
					Kit.sphere(g, 0.15, bc, Vector3(sx * w * 0.5, 0.06, w * 0.52), Vector3(1, 0.55, 1.4))
			"shoe_flipper":
				for sx in [-1.0, 1.0]:
					Kit.box(g, Vector3(0.26, 0.04, 0.5), Color(1, 0.5, 0.1), Vector3(sx * w * 0.5, 0.03, w * 0.6))
			"shoe_skate":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.16, Color(1, 1, 1), Vector3(sx * w * 0.5, 0.14, w * 0.45), Vector3(1, 0.6, 1.4))
					Kit.box(g, Vector3(0.03, 0.06, 0.45), Color(0.8, 0.9, 1), Vector3(sx * w * 0.5, 0.02, w * 0.45)).material_override = Kit.metal(Color(0.8, 0.9, 1))
			"acc_lollipop":
				Kit.cylinder(g, 0.03, 0.03, 0.6, Color(1, 1, 1), Vector3(w * 0.95, h * 0.45, 0))
				Kit.cylinder(g, 0.2, 0.2, 0.06, Color(1, 0.4, 0.7), Vector3(w * 0.95, h * 0.8, 0)).rotation.x = PI / 2
				Kit.torus(g, 0.08, 0.12, Color(1, 1, 1), Vector3(w * 0.95, h * 0.8, 0.04)).rotation.x = PI / 2
			"acc_tissue":
				Kit.cylinder(g, 0.18, 0.18, 0.3, Color(1, 1, 1), Vector3(w * 0.95, h * 0.35, 0))
				Kit.cylinder(g, 0.06, 0.06, 0.32, Color(0.8, 0.7, 0.55), Vector3(w * 0.95, h * 0.35, 0))
			"acc_balloon":
				Kit.cylinder(g, 0.01, 0.01, 0.9, Color(0.9, 0.9, 0.9), Vector3(w * 0.9, h * 0.75, 0))
				Kit.sphere(g, 0.25, Color(0.6, 0.85, 0.25), Vector3(w * 0.9, h * 1.3, 0), Vector3(1, 1.2, 1), 0.2)
			"acc_icicle":
				Kit.cylinder(g, 0.04, 0.04, 0.8, Color(0.6, 0.8, 1), Vector3(-w * 0.95, h * 0.45, 0))
				Kit.spike(g, 0.12, 0.4, Color(0.75, 0.95, 1.0), Vector3(-w * 0.95, h * 0.85, 0), Vector3.UP).material_override = Kit.mat(Color(0.75, 0.95, 1.0), 0.8)
			"acc_pickaxe":
				Kit.cylinder(g, 0.04, 0.04, 0.8, Color(0.6, 0.4, 0.2), Vector3(-w * 0.95, h * 0.45, 0))
				var pk := Kit.box(g, Vector3(0.6, 0.08, 0.08), Color(0.6, 0.62, 0.68), Vector3(-w * 0.95, h * 0.85, 0))
				pk.material_override = Kit.metal(Color(0.6, 0.62, 0.68))
				pk.rotation.z = 0.2
			"acc_medal":
				Kit.box(g, Vector3(0.12, 0.25, 0.03), Color(0.85, 0.15, 0.2), Vector3(0, h * 0.55, w * 0.72))
				Kit.cylinder(g, 0.13, 0.13, 0.04, Color(0.95, 0.75, 0.2), Vector3(0, h * 0.42, w * 0.74), 0.5).rotation.x = PI / 2
			"shoe_slipper", "shoe_sneaker", "shoe_spring", "shoe_cork":
				var sc: Color = {"shoe_slipper": Color(0.2, 0.3, 0.75), "shoe_sneaker": Color(0.95, 0.3, 0.3), "shoe_spring": Color(0.55, 0.85, 0.35), "shoe_cork": Color(0.95, 0.55, 0.7)}[String(id)]
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.17, sc, Vector3(sx * w * 0.5, 0.08, w * 0.45), Vector3(1, 0.55, 1.5))
					if id == "shoe_slipper":
						for st in 3:
							Kit.box(g, Vector3(0.04, 0.03, 0.2), Color(1, 1, 1), Vector3(sx * w * 0.5 - 0.07 + st * 0.07, 0.17, w * 0.45), 0.0, false)
					if id == "shoe_sneaker":
						Kit.box(g, Vector3(0.28, 0.04, 0.05), Color(1, 1, 1), Vector3(sx * w * 0.5, 0.1, w * 0.6), 0.6, false)
					if id == "shoe_spring":
						Kit.torus(g, 0.06, 0.1, Color(0.8, 0.8, 0.85), Vector3(sx * w * 0.5, 0.0, w * 0.45))
			"acc_duck":
				var d := Vector3(w * 0.95, h * 0.25, 0.1)
				Kit.sphere(g, 0.2, Color(1, 0.85, 0.15), d, Vector3(1.2, 0.9, 1))
				Kit.sphere(g, 0.13, Color(1, 0.85, 0.15), d + Vector3(0.1, 0.2, 0))
				Kit.sphere(g, 0.06, Color(1, 0.5, 0.1), d + Vector3(0.24, 0.18, 0), Vector3(1.4, 0.6, 1))
			"acc_scarf":
				Kit.torus(g, w * 0.5, w * 0.72, Color(0.97, 0.97, 0.95), Vector3(0, h * 0.68, 0))
				Kit.box(g, Vector3(0.14, 0.35, 0.05), Color(0.97, 0.97, 0.95), Vector3(w * 0.3, h * 0.55, w * 0.6))
			"acc_plunger":
				Kit.cylinder(g, 0.04, 0.04, 0.8, Color(0.6, 0.4, 0.2), Vector3(-w * 0.95, h * 0.45, 0))
				Kit.sphere(g, 0.2, Color(0.95, 0.72, 0.2), Vector3(-w * 0.95, h * 0.85, 0), Vector3(1, 0.7, 1), 0.6)


## 약한 똥 캐릭터 (몸통 세 겹 + 얼굴 + 캐릭터마다 다른 소품)
class HeroPoop extends Node3D:
	var id := "kid"
	var turn_deg := 0.0
	var pose := 0           # Prince3D.Pose 와 같은 숫자 (0 쉬기, 1 휘두르기, 4 아야)
	var blink := 0.0
	var god := false
	var _body: Node3D
	var _tiers: Array[MeshInstance3D] = []
	var _glow: MeshInstance3D
	var _t := 0.0
	var _col := Color(0.62, 0.4, 0.2)
	var _god_form: Node3D          # 각성하면 나타나는 똥마다 다른 모습 (2026-11-29 사용자: "각성도 똥마다 모양도 바꿔줘")
	var _orbit: Node3D
	var _was_god := false
	var _god_col := Color(1, 0.8, 0.25)

	func _ready() -> void:
		Kit.shadow(self, 0.8)
		_body = Node3D.new()
		add_child(_body)
		var s := 0.8
		match id:
			"kid":
				_col = Color(0.72, 0.5, 0.26)
				s = 0.72
			"runny":
				_col = Color(0.8, 0.62, 0.25)
				s = 0.78
			"gassy":
				_col = Color(0.5, 0.48, 0.22)
			"icy":
				_col = Color(0.62, 0.82, 0.95)
			"rock":
				_col = Color(0.52, 0.5, 0.52)
				s = 0.95
		var stack := [[0.0, 0.85, 0.58], [0.56, 0.66, 0.62], [1.0, 0.45, 0.66]]
		if id == "runny":
			stack = [[0.0, 0.95, 0.4], [0.42, 0.7, 0.5], [0.78, 0.45, 0.6]]
		for t in stack:
			_tiers.append(Kit.sphere(_body, t[1] * s, _col, Vector3(0, (0.42 + t[0]) * s, 0), Vector3(1, t[2], 0.92)))
		var top: float = (0.42 + float(stack[2][0])) * s + 0.3 * s
		_tiers.append(Kit.sphere(_body, 0.18 * s, _col, Vector3(0.05, top, 0), Vector3(1, 1.1, 1)))
		var face_y: float = (0.42 + float(stack[1][0])) * s + 0.05
		var er := 0.15 * s if id != "kid" else 0.19 * s
		Kit.eye(_body, Vector3(-0.2 * s, face_y, 0.55 * s), er)
		Kit.eye(_body, Vector3(0.2 * s, face_y, 0.55 * s), er)
		match id:
			"kid":
				# 동그란 큰 눈, 머리에 새싹
				Kit.blush(_body, Vector3(-0.38 * s, face_y - 0.15, 0.5 * s), 0.08)
				Kit.blush(_body, Vector3(0.38 * s, face_y - 0.15, 0.5 * s), 0.08)
				Kit.cylinder(_body, 0.03, 0.03, 0.25, Color(0.3, 0.6, 0.25), Vector3(0, top + 0.2, 0))
				for sx in [-1.0, 1.0]:
					var leaf := Kit.sphere(_body, 0.12, Color(0.4, 0.75, 0.3), Vector3(sx * 0.12, top + 0.33, 0), Vector3(1.4, 0.4, 0.8))
					leaf.rotation.z = sx * 0.4
			"runny":
				# 땀방울과 꽉 쥔 입, 흘러내린 자국
				# 2026-11-29 사용자: "쌩쌩이는 땀방울 세 방울 이런식" → 이마 옆에 땀방울 세 개
				for d in [Vector3(0.42, 0.42, 0.3), Vector3(0.55, 0.22, 0.4), Vector3(0.36, 0.05, 0.5)]:
					Kit.sphere(_body, 0.11, Color(0.6, 0.88, 1.0), Vector3(d.x * s, face_y + d.y, d.z * s), Vector3(0.8, 1.35, 0.8), 0.4)
				Kit.box(_body, Vector3(0.22, 0.05, 0.05), Color(0.2, 0.05, 0.04), Vector3(0, face_y - 0.2, 0.6 * s), 0.0, false)
				# 오리발 사이의 동그란 덩어리는 빼요 (2026-11-29 사용자 질문: 어린이 게임이라 성적 연상 모양은 없애요). 바깥 두 개만 남겨요
				for k in [0, 2]:
					Kit.sphere(_body, 0.12, _col, Vector3(-0.5 + k * 0.5, 0.05, 0.6) * s, Vector3(1, 0.4, 1.6))
			"gassy":
				# 둘레에 초록 방귀 뭉치, 볼 빵빵
				for k in 3:
					Kit.sphere(_body, 0.18, Color(0.55, 0.75, 0.3), Vector3(-0.5 + k * 0.25, 0.25 + k * 0.12, -0.55))
				Kit.sphere(_body, 0.12, _col.darkened(0.15), Vector3(0, face_y - 0.2, 0.55 * s), Vector3(1.3, 0.8, 0.6))
			"icy":
				# 얼음 왕관 가시와 파란 볼
				for k in 5:
					var a := TAU * k / 5.0
					Kit.spike(_body, 0.06, 0.28, Color(0.85, 0.97, 1.0), Vector3(cos(a) * 0.2, top, sin(a) * 0.2), Vector3(cos(a) * 0.3, 1, sin(a) * 0.3))
				Kit.box(_body, Vector3(0.2, 0.05, 0.05), Color(0.15, 0.2, 0.4), Vector3(0, face_y - 0.2, 0.55 * s), 0.0, false)
			"rock":
				# 바위 조각, 굵은 눈썹, 이끼
				for k in 6:
					var a := k * 1.1
					Kit.box(_body, Vector3(0.22, 0.18, 0.22), _col.darkened(0.25), Vector3(cos(a) * 0.65, 0.35 + (k % 3) * 0.35, sin(a) * 0.6) * s).rotation = Vector3(a, a * 0.5, 0)
				Kit.brow(_body, Vector3(-0.2 * s, face_y + 0.2, 0.6 * s), 0.25, -0.3)
				Kit.brow(_body, Vector3(0.2 * s, face_y + 0.2, 0.6 * s), 0.25, 0.3)
				Kit.sphere(_body, 0.3, Color(0.35, 0.5, 0.22), Vector3(0.1, top, 0), Vector3(1.2, 0.35, 1.0))
		_build_god_form(s, top, face_y)
		_glow = Kit.sphere(self, 1.2, _god_col, Vector3(0, 0.8, 0), Vector3.ONE, 2.0, false)
		_glow.material_override = Kit.mat(Color(_god_col.r, _god_col.g, _god_col.b, 0.22), 2.0, 0.5, true, false)
		_glow.visible = false

	## 각성 모습: 꼬마 = 황금 왕똥(큰 왕관·망토), 설사 = 소용돌이 물보라와 불꽃 눈썹, 방귀 = 초록 핵 구름이 빙글빙글,
	## 얼음 = 빛나는 얼음 결정 왕관과 눈꽃, 돌 = 용암이 갈라져 빛나는 거인 주먹
	func _build_god_form(s: float, top: float, face_y: float) -> void:
		_god_form = Node3D.new()
		_body.add_child(_god_form)
		_orbit = Node3D.new()
		_god_form.add_child(_orbit)
		match id:
			"kid":
				_god_col = Color(1, 0.8, 0.2)
				Kit.cylinder(_god_form, 0.34, 0.3, 0.26, Color(1, 0.8, 0.15), Vector3(0, top + 0.22, 0), 0.8)
				for k in 5:
					var a := TAU * k / 5.0
					Kit.spike(_god_form, 0.07, 0.25, Color(1, 0.8, 0.15), Vector3(cos(a) * 0.28, top + 0.38, sin(a) * 0.28), Vector3.UP)
					Kit.sphere(_god_form, 0.05, Color(0.9, 0.1, 0.2), Vector3(cos(a) * 0.33, top + 0.24, sin(a) * 0.33), Vector3.ONE, 1.0)
				var cape := Kit.prism(_god_form, Vector3(1.3, 1.1, 0.08), Color(0.85, 0.1, 0.15), Vector3(0, 0.7 * s, -0.6 * s))
				cape.rotation.x = -0.2
				for k in 6:
					Kit.sphere(_orbit, 0.09, Color(1, 0.9, 0.3), Vector3(cos(TAU * k / 6.0), 0.9, sin(TAU * k / 6.0)) * 1.0, Vector3.ONE, 2.5, false)
			"runny":
				_god_col = Color(0.95, 0.6, 0.15)
				for sx in [-1.0, 1.0]:
					var fl := Kit.spike(_god_form, 0.08, 0.35, Color(1, 0.45, 0.1), Vector3(sx * 0.2 * s, face_y + 0.18, 0.55 * s), Vector3(sx * 0.6, 1, 0.3), false)
					fl.material_override = Kit.mat(Color(1, 0.45, 0.1), 2.5)
				for k in 8:
					var a := TAU * k / 8.0
					Kit.sphere(_orbit, 0.12, Color(0.75, 0.5, 0.15), Vector3(cos(a) * 0.95, 0.15 + (k % 2) * 0.15, sin(a) * 0.95), Vector3(1, 0.6, 1.6))
			"gassy":
				_god_col = Color(0.55, 1.0, 0.3)
				for k in 4:
					var a := TAU * k / 4.0
					var c := Kit.sphere(_orbit, 0.32, Color(0.55, 0.85, 0.25), Vector3(cos(a) * 1.05, 0.7 + (k % 2) * 0.35, sin(a) * 1.05))
					c.material_override = Kit.mat(Color(0.55, 0.85, 0.25), 0.8)
				var ring := Kit.torus(_god_form, 0.75, 0.88, Color(1, 0.9, 0.2), Vector3(0, 0.15, 0), 2.0)
				ring.scale = Vector3(1.2, 1, 1.2)
				Kit.sphere(_god_form, 0.1, Color(0.2, 0.2, 0.2), Vector3(0, face_y - 0.2, 0.6 * s), Vector3(1.6, 1.2, 0.6))
			"icy":
				_god_col = Color(0.55, 0.9, 1.0)
				for k in 7:
					var a := TAU * k / 7.0
					var cr := Kit.spike(_god_form, 0.09, 0.55 + (k % 2) * 0.25, Color(0.7, 0.95, 1.0), Vector3(cos(a) * 0.22, top + 0.05, sin(a) * 0.22), Vector3(cos(a) * 0.5, 1, sin(a) * 0.5), false)
					cr.material_override = Kit.mat(Color(0.7, 0.95, 1.0), 1.8)
				for k in 6:
					var a := TAU * k / 6.0
					var f := Kit.box(_orbit, Vector3(0.22, 0.04, 0.04), Color(1, 1, 1), Vector3(cos(a), 0.9 + sin(a * 2.0) * 0.2, sin(a)) * 1.0, 2.0, false)
					var f2 := Kit.box(_orbit, Vector3(0.04, 0.04, 0.22), Color(1, 1, 1), f.position, 2.0, false)
					f2.rotation.y = 0.0
			"rock":
				_god_col = Color(1, 0.45, 0.1)
				for k in 8:
					var a := k * 0.8
					var crack := Kit.box(_god_form, Vector3(0.05, 0.3, 0.05), Color(1, 0.5, 0.1), Vector3(cos(a) * 0.62, 0.3 + (k % 4) * 0.25, sin(a) * 0.58) * s, 2.5, false)
					crack.rotation = Vector3(0, -a, 0.4 * (1 if k % 2 else -1))
				for sx in [-1.0, 1.0]:
					var fist := Kit.sphere(_god_form, 0.32, _col.darkened(0.3), Vector3(sx * 0.85 * s, 0.6 * s, 0.25), Vector3(1, 0.9, 1))
					Kit.box(fist, Vector3(0.1, 0.1, 0.4), Color(1, 0.5, 0.1), Vector3(0, 0.1, 0.25), 2.5, false)
		_god_form.visible = false

	func _process(delta: float) -> void:
		_t += delta
		var hop := absf(sin(_t * (12.0 if id == "runny" else 8.0))) * 0.08
		_body.position.y = hop
		_body.scale = Vector3(1.0 + hop * 0.5, 1.0 - hop * 0.6, 1.0 + hop * 0.5)
		if pose == 1:
			_body.rotation.x = -0.25
		elif pose == 4:
			_body.rotation.x = 0.35
		else:
			_body.rotation.x = lerpf(_body.rotation.x, 0.0, minf(delta * 10.0, 1.0))
		# 대기 연출 (2026-11-29 사용자: 대기 동작을 똥마다 다르게 → "대기 모션이 안 보여": 크게, 똥마다 확실히 다르게)
		var wz := 0.0
		var wy := 0.0
		var wx := 0.0
		var px := 0.0
		var py := 0.0
		var sq := 0.0      # +면 납작, -면 길쭉
		if pose == 0 and not god:
			match id:
				"kid":
					# 쪼꼬미: 통통 뛰며 고개를 까딱까딱
					var j := absf(sin(_t * 3.2))
					py = j * 0.28
					sq = (0.12 if j < 0.25 else -0.06)
					wz = sin(_t * 3.2) * 0.25
				"runny":
					# 쌩쌩이: 제자리에서 다다다 발 구르며 좌우로 들썩
					px = sin(_t * 14.0) * 0.07
					py = absf(sin(_t * 14.0)) * 0.1
					wz = sin(_t * 14.0) * 0.16
					wx = -0.12    # 앞으로 살짝 숙여 달릴 준비
				"gassy":
					# 뿌웅이: 숨을 크게 들이마셔 부풀었다가, 2초마다 엉덩이를 쑥 내밀며 뿡!
					var cyc := fmod(_t, 2.4)
					sq = -sin(_t * 2.6) * 0.1
					if cyc > 2.0:
						var k := sin((cyc - 2.0) / 0.4 * PI)
						wx = 0.35 * k
						sq = 0.15 * k
						px = sin(_t * 50.0) * 0.03 * k
				"icy":
					# 꽁꽁이: 추워서 부들부들 떨다가 잠깐 멈춰요
					var cold := 1.0 if fmod(_t, 2.0) < 1.3 else 0.0
					px = sin(_t * 45.0) * 0.035 * cold
					wz = sin(_t * 1.5) * 0.14 + sin(_t * 40.0) * 0.05 * cold
					sq = 0.05 * cold
				"rock":
					# 우직돌: 쿵 쿵 무겁게 좌우로 몸을 실어요
					var st := sin(_t * 1.8)
					wz = st * 0.2
					py = maxf(0.0, absf(st) - 0.7) * 0.4
					sq = (0.1 if absf(st) < 0.2 else 0.0)
					wy = sin(_t * 0.9) * 0.3
		var f := minf(delta * 20.0, 1.0)
		_body.rotation.z = lerpf(_body.rotation.z, wz, f)
		_body.rotation.y = lerpf(_body.rotation.y, wy, f)
		if pose == 0:
			_body.rotation.x = lerpf(_body.rotation.x, wx, f)
		_body.position.x = lerpf(_body.position.x, px, f)
		_body.position.y += py
		_body.scale *= Vector3(1.0 + sq * 0.6, 1.0 - sq, 1.0 + sq * 0.6)
		visible = blink <= 0.0 or int(_t * 16.0) % 2 == 0
		_glow.visible = god
		_god_form.visible = god
		if god != _was_god:
			_was_god = god
			var tint: Color = _col.lerp(_god_col, 0.25 if id == "rock" else 0.55) if god else _col
			for m in _tiers:
				m.material_override = Kit.mat(tint, 0.5 if god else 0.0)
		if god:
			_glow.scale = Vector3.ONE * (1.0 + sin(_t * 6.0) * 0.08)
			_orbit.rotation.y = _t * (6.0 if id == "runny" else 2.5)
