extends RefCounted
const I18n := preload("res://scripts/i18n.gd")
## 서바이버 캐릭터 3D 모습 (2026-11-28 사용자: "케릭터들도 만들고 초반에는 약한 똥들").
## 똥 왕자는 장에서 쓰던 Prince3D 그대로, 나머지는 크기·색·소품이 다른 똥들.
## 모두 pose, blink, god, turn_deg 를 가져서 서바이버 화면이 똑같이 다룰 수 있어요.

const Save := preload("res://scripts/save_data.gd")
const Skins := preload("res://scripts/skins.gd")
const SkinModels := preload("res://scripts/view3d/skin_models.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const Gags := preload("res://scripts/gags.gd")
const Prince3D := preload("res://scripts/view3d/prince_3d.gd")


static func make(id: String) -> Node3D:
	var n: Node3D
	if id == "prince":
		var p := Prince3D.new()
		p.turn_deg = 0.0
		n = p
	else:
		var h := HeroPoop.new()
		h.id = id
		if Skins.on():    # 똥 모양 스킨 (2026-12-13 수집): 고른 몸 색·장식
			h.skin_color = Skins.body_color(id)
			h.skin_cols = Skins.body_cols(id)
			h.skin_deco = Skins.deco_shape(id)
		n = h
	# 캐릭터마다 웃긴 몸짓 (2026-11-29 사용자: 대기·맞을 때·각성 코믹 연출)
	var g := Gag.new()
	g.name = "Gag"
	g.id = id
	n.add_child(g)
	return n


## 캐릭터의 몸짓 담당 (없으면 null)
static func gag_of(hero: Node3D) -> Gag:
	return hero.get_node_or_null("Gag") as Gag if hero else null


## 옷장에서 이 영웅에게 입힌 옷 (대기 화면·영웅 고르기 등 메뉴 영웅에 쓰기)
static func worn_ids(hid: String) -> Array:
	var R = load("res://scenes/survivor/survivor_rules.gd")
	var out: Array = []
	for slot in R.EQUIP_SLOTS:
		var eid: String = Save.equipped(slot, hid)
		if eid != "" and Save.equip_owned(eid) and R.equip_fits(eid, hid):
			out.append(eid)
	return out


## 메뉴용: 영웅을 만들고 입은 옷을 입혀요
static func make_dressed(hid: String) -> Node3D:
	var h := make(hid)
	# 몸(_body)과 머리 높이(_top)는 화면에 올라온 뒤(ready)에 만들어져서, 그 뒤에 입혀야 모자가 제자리에 보여요
	h.ready.connect(func(): apply_gear(h, {"equip": worn_ids(hid)}), CONNECT_ONE_SHOT)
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
	for gn in hero.get_meta("glove_nodes", []):    # 팔에 매단 장갑도 함께 치워요
		if is_instance_valid(gn):
			gn.free()
	hero.set_meta("glove_nodes", [])
	hero.set_meta("hat_nodes", [])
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
		if not is_prince:    # 똥 왕자는 원래 망토가 있어요 (몸짓 담당이 달아 줘요)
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
	_equip_models(g, gear.get("equip", []), h, w, is_prince, String(hero.get("id")) if hero.get("id") != null else "", float(hero.get("_top")) if hero.get("_top") != null else 0.0, hero)
	var thorns := int(gear.get("thorns", 0))
	if thorns > 0:
		for i in 10:
			var a := TAU * i / 10.0
			var d := Vector3(cos(a), 0.25, sin(a)).normalized()
			Kit.spike(g, 0.06, 0.28, Color(0.88, 0.86, 0.75), Vector3(cos(a) * w * 0.85, h * 0.28, sin(a) * w * 0.8), d)
	if hero.has_method("gear_on_muscle"):    # 똥건: 갑옷·망토·장신구는 몸통과 같이 커지게
		hero.gear_on_muscle(g)


## 똥 옷장 장비 모양 (모자는 머리 위, 신발은 바닥 양쪽, 장신구는 목이나 옆)
const Rules2T := preload("res://scenes/survivor/survivor_rules.gd")


static func _equip_models(root_g: Node3D, ids: Array, h: float, w: float, is_prince: bool, hid := "", head_top := 0.0, hero: Node3D = null) -> void:
	var base_top := h * (1.12 if is_prince else 1.0)
	var hat_k := 1.0
	var feet_x := -1.0    # 0 이상이면 신발을 이 위치(발)로 옮겨요
	var feet_z := 0.0
	if hid == "ddonggun" or hid == "ddongyeon":    # 키가 커서 머리 꼭대기·발 앞이 달라요
		base_top = 2.15
		w = 1.2
		if hid == "ddongyeon":    # 2026-12-06: 똥연 발은 몸 가까이(x ±0.32, 앞 0.15)에 있어서 신발도 거기로
			feet_x = 0.32
			feet_z = 0.15
	elif head_top > 0.0 and not is_prince:    # 2026-12-04: 똥마다 키가 달라 모자가 뜨거나 파묻히던 것을 머리 꼭대기에 맞춰요
		base_top = head_top - 0.06
		hat_k = 1.3    # 작은 똥도 모자가 한눈에 보이게 키워요
	var g := root_g
	var top := base_top
	for id in ids:
		g = root_g
		top = base_top
		if String(id).begins_with("hat_") and String(id) != "hat_gasmask" and (hat_k != 1.0 or is_prince):
			var hn := Node3D.new()
			hn.position = Vector3(0, base_top, 0)
			hn.scale = Vector3.ONE * hat_k
			root_g.add_child(hn)
			if hero:    # 똥 왕자는 왕관이 움직이니 모자도 같이 움직이게 적어 둬요 (Gag._sync_hats)
				var hl: Array = hero.get_meta("hat_nodes", [])
				hl.append({"n": hn, "y": base_top, "k": hat_k})
				hero.set_meta("hat_nodes", hl)
			g = hn
			top = 0.0
		var n0 := g.get_child_count()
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
			"hat_headband":
				Kit.torus(g, 0.38, 0.46, Color(0.9, 0.15, 0.2), Vector3(0, top - 0.12, 0))
				Kit.box(g, Vector3(0.1, 0.1, 0.04), Color(1, 1, 1), Vector3(0, top - 0.12, 0.45), 0.0, false)
				Kit.box(g, Vector3(0.07, 0.3, 0.03), Color(0.9, 0.15, 0.2), Vector3(0.45, top - 0.3, -0.1), 0.0, false)
			"hat_antenna":
				for sx in [-1.0, 1.0]:
					Kit.cylinder(g, 0.025, 0.025, 0.42, Color(0.85, 0.88, 0.95), Vector3(sx * 0.22, top + 0.1, -0.15)).rotation.z = -sx * 0.35
					Kit.sphere(g, 0.1, Color(0.4, 1.0, 0.7), Vector3(sx * 0.34, top + 0.34, -0.15), Vector3.ONE, 0.6)
			"shoe_gym":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.2, Color(0.2, 0.2, 0.25), Vector3(sx * w * 0.5, 0.1, w * 0.45), Vector3(1, 0.6, 1.5))
					Kit.cylinder(g, 0.1, 0.1, 0.26, Color(0.75, 0.78, 0.84), Vector3(sx * w * 0.5, 0.24, w * 0.4), 0.8).rotation.z = PI / 2
			"shoe_ufo":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.22, Color(0.7, 0.75, 0.9), Vector3(sx * w * 0.5, 0.1, w * 0.4), Vector3(1, 0.3, 1), 0.7)
					Kit.sphere(g, 0.11, Color(0.5, 0.95, 1.0), Vector3(sx * w * 0.5, 0.17, w * 0.4), Vector3(1, 0.8, 1), 0.7)
			"acc_shaker":
				Kit.cylinder(g, 0.14, 0.12, 0.4, Color(0.3, 0.75, 0.4), Vector3(w * 0.95, h * 0.3, 0.1))
				Kit.cylinder(g, 0.15, 0.15, 0.08, Color(1, 1, 1), Vector3(w * 0.95, h * 0.52, 0.1))
			"acc_orb":
				Kit.sphere(g, 0.2, Color(0.75, 0.55, 1.0), Vector3(w * 0.95, h * 0.45, 0.1), Vector3.ONE, 0.8)
				Kit.torus(g, 0.24, 0.3, Color(1, 0.85, 0.3), Vector3(w * 0.95, h * 0.45, 0.1)).rotation.x = 0.5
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
			"hat_flower":
				Kit.torus(g, 0.3, 0.37, Color(0.35, 0.7, 0.3), Vector3(0, top - 0.04, 0))
				for k in 5:
					var a := TAU * k / 5.0
					var fp := Vector3(cos(a) * 0.34, top, sin(a) * 0.34)
					for pk in 4:
						var b := TAU * pk / 4.0
						Kit.sphere(g, 0.07, Color(1, 0.55, 0.7), fp + Vector3(cos(b), 0, sin(b)) * 0.07, Vector3(1, 0.6, 1))
					Kit.sphere(g, 0.05, Color(1, 0.9, 0.25), fp + Vector3(0, 0.03, 0))
			"hat_goggles":
				Kit.torus(g, 0.35, 0.4, Color(0.2, 0.3, 0.55), Vector3(0, top - 0.14, 0))
				for sx in [-1.0, 1.0]:
					Kit.torus(g, 0.1, 0.16, Color(1, 0.55, 0.2), Vector3(sx * 0.17, top - 0.1, 0.33)).rotation.x = PI / 2 - 0.3
					Kit.sphere(g, 0.12, Color(0.5, 0.9, 1.0), Vector3(sx * 0.17, top - 0.1, 0.34), Vector3(1, 1, 0.4), 0.4)
			"hat_cloud":
				var cc := Color(0.78, 0.88, 0.55)
				Kit.sphere(g, 0.26, cc, Vector3(0, top + 0.12, 0))
				Kit.sphere(g, 0.2, cc, Vector3(0.24, top + 0.06, 0.05))
				Kit.sphere(g, 0.2, cc, Vector3(-0.24, top + 0.06, -0.03))
				Kit.sphere(g, 0.16, cc.lightened(0.2), Vector3(0.05, top + 0.3, 0.05))
			"hat_snowman":
				Kit.cylinder(g, 0.26, 0.28, 0.5, Color(0.12, 0.12, 0.18), Vector3(0, top + 0.28, 0))
				Kit.torus(g, 0.22, 0.46, Color(0.12, 0.12, 0.18), Vector3(0, top + 0.03, 0))
				Kit.cylinder(g, 0.285, 0.285, 0.1, Color(0.85, 0.2, 0.25), Vector3(0, top + 0.12, 0))
			"hat_horn":
				Kit.sphere(g, 0.4, Color(0.5, 0.5, 0.55), Vector3(0, top, 0), Vector3(1, 0.65, 1))
				Kit.sphere(g, 0.12, Color(0.4, 0.62, 0.32), Vector3(-0.1, top + 0.15, 0.1), Vector3(1.4, 0.5, 1))
				for sx in [-1.0, 1.0]:
					Kit.spike(g, 0.1, 0.5, Color(0.95, 0.93, 0.85), Vector3(sx * 0.36, top + 0.08, 0), Vector3(sx * 0.7, 1, 0))
			"hat_laurel":
				Kit.torus(g, 0.3, 0.34, Color(0.95, 0.75, 0.2), Vector3(0, top - 0.02, 0))
				for k in 9:
					var a := TAU * k / 9.0 + 0.2
					var lf := Kit.sphere(g, 0.08, Color(0.95, 0.8, 0.25), Vector3(cos(a) * 0.34, top + 0.02, sin(a) * 0.34), Vector3(1.8, 0.4, 0.8))
					lf.rotation.y = -a
				Kit.sphere(g, 0.07, Color(0.9, 0.15, 0.25), Vector3(0, top + 0.02, 0.38), Vector3.ONE, 0.6)
			"hat_barbell":
				var bar := Kit.cylinder(g, 0.04, 0.04, 1.3, Color(0.75, 0.78, 0.84), Vector3(0, top + 0.18, 0))
				bar.rotation.z = PI / 2
				for sx in [-1.0, 1.0]:
					for k in 2:
						var dsc := Kit.cylinder(g, 0.25 - k * 0.05, 0.25 - k * 0.05, 0.1, Color(0.18, 0.18, 0.22), Vector3(sx * (0.5 + k * 0.1), top + 0.18, 0))
						dsc.rotation.z = PI / 2
			"hat_saturn":
				Kit.sphere(g, 0.18, Color(1, 0.7, 0.3), Vector3(0, top + 0.38, 0), Vector3.ONE, 0.4)
				var rg := Kit.torus(g, 0.28, 0.4, Color(1, 0.9, 0.55), Vector3(0, top + 0.38, 0))
				rg.rotation.x = 0.35
				rg.rotation.z = 0.25
			"shoe_frog":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.18, Color(0.45, 0.8, 0.3), Vector3(sx * w * 0.5, 0.08, w * 0.45), Vector3(1.1, 0.55, 1.5))
					for ex in [-1.0, 1.0]:
						Kit.sphere(g, 0.06, Color(1, 1, 1), Vector3(sx * w * 0.5 + ex * 0.07, 0.2, w * 0.45 + 0.1))
			"shoe_jet":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.17, Color(0.9, 0.9, 0.95), Vector3(sx * w * 0.5, 0.1, w * 0.45), Vector3(1, 0.6, 1.5))
					Kit.box(g, Vector3(0.2, 0.06, 0.14), Color(0.9, 0.2, 0.2), Vector3(sx * w * 0.5, 0.1, w * 0.1))
					Kit.spike(g, 0.07, 0.3, Color(1, 0.6, 0.15), Vector3(sx * w * 0.5, 0.1, -0.12), Vector3(0, 0, -1)).material_override = Kit.mat(Color(1, 0.6, 0.15), 0.9)
			"shoe_smoke":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.17, Color(0.5, 0.65, 0.3), Vector3(sx * w * 0.5, 0.08, w * 0.45), Vector3(1, 0.55, 1.5))
					Kit.sphere(g, 0.1, Color(0.82, 0.9, 0.7), Vector3(sx * w * 0.5, 0.12, w * 0.1))
					Kit.sphere(g, 0.07, Color(0.82, 0.9, 0.7), Vector3(sx * w * 0.5 + 0.06, 0.22, w * 0.02))
			"shoe_snowshoe":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.3, Color(0.75, 0.9, 1.0), Vector3(sx * w * 0.5, 0.04, w * 0.5), Vector3(0.8, 0.12, 1.5))
					Kit.torus(g, 0.22, 0.3, Color(0.5, 0.35, 0.2), Vector3(sx * w * 0.5, 0.06, w * 0.5))
					Kit.sphere(g, 0.12, Color(0.95, 0.97, 1.0), Vector3(sx * w * 0.5, 0.14, w * 0.4), Vector3(1, 0.6, 1.2))
			"shoe_rubble":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.22, Color(0.5, 0.5, 0.54), Vector3(sx * w * 0.5, 0.12, w * 0.4), Vector3(1.1, 0.7, 1.3))
					Kit.sphere(g, 0.1, Color(0.62, 0.62, 0.66), Vector3(sx * w * 0.5 + 0.1, 0.24, w * 0.3))
					Kit.sphere(g, 0.07, Color(0.4, 0.62, 0.32), Vector3(sx * w * 0.5 - 0.08, 0.26, w * 0.45), Vector3(1.4, 0.5, 1))
			"shoe_velvet":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.17, Color(0.6, 0.12, 0.35), Vector3(sx * w * 0.5, 0.08, w * 0.45), Vector3(1, 0.55, 1.5))
					Kit.sphere(g, 0.07, Color(0.95, 0.75, 0.2), Vector3(sx * w * 0.5, 0.2, w * 0.68))
					Kit.torus(g, 0.14, 0.19, Color(0.95, 0.75, 0.2), Vector3(sx * w * 0.5, 0.15, w * 0.3))
			"shoe_weight":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.2, Color(0.2, 0.2, 0.25), Vector3(sx * w * 0.5, 0.1, w * 0.45), Vector3(1, 0.6, 1.5))
					Kit.cylinder(g, 0.17, 0.17, 0.2, Color(0.5, 0.52, 0.58), Vector3(sx * w * 0.5, 0.3, w * 0.3)).material_override = Kit.metal(Color(0.5, 0.52, 0.58))
					Kit.box(g, Vector3(0.14, 0.08, 0.03), Color(1, 0.85, 0.2), Vector3(sx * w * 0.5, 0.3, w * 0.3 + 0.17))
			"shoe_jetboot":
				for sx in [-1.0, 1.0]:
					Kit.cylinder(g, 0.15, 0.17, 0.3, Color(0.78, 0.82, 0.92), Vector3(sx * w * 0.5, 0.2, w * 0.4)).material_override = Kit.metal(Color(0.78, 0.82, 0.92))
					Kit.sphere(g, 0.17, Color(0.78, 0.82, 0.92), Vector3(sx * w * 0.5, 0.07, w * 0.5), Vector3(1, 0.55, 1.4))
					Kit.torus(g, 0.12, 0.22, Color(0.4, 0.95, 1.0), Vector3(sx * w * 0.5, 0.01, w * 0.42), 0.8)
			"acc_sling":
				var sx0 := -w * 0.95
				Kit.cylinder(g, 0.035, 0.035, 0.4, Color(0.6, 0.4, 0.2), Vector3(sx0, h * 0.35, 0.05))
				for fk in [-1.0, 1.0]:
					Kit.cylinder(g, 0.03, 0.03, 0.26, Color(0.6, 0.4, 0.2), Vector3(sx0 + fk * 0.08, h * 0.65, 0.05)).rotation.z = -fk * 0.4
				Kit.box(g, Vector3(0.26, 0.02, 0.02), Color(0.9, 0.2, 0.2), Vector3(sx0, h * 0.74, 0.05))
			"acc_tube":
				Kit.torus(g, w * 0.78, w * 1.02, Color(1, 0.5, 0.2), Vector3(0, h * 0.2, 0))
				for k in 4:
					var a := TAU * k / 4.0 + 0.4
					Kit.sphere(g, 0.11, Color(1, 1, 1), Vector3(cos(a) * w * 0.9, h * 0.22, sin(a) * w * 0.9), Vector3(1.2, 0.7, 1.2))
			"acc_beans":
				Kit.sphere(g, 0.24, Color(0.85, 0.72, 0.45), Vector3(w * 0.95, h * 0.28, 0.1), Vector3(1, 1.2, 0.9))
				Kit.cylinder(g, 0.1, 0.07, 0.1, Color(0.85, 0.72, 0.45), Vector3(w * 0.95, h * 0.28 + 0.3, 0.1))
				Kit.box(g, Vector3(0.18, 0.04, 0.04), Color(0.85, 0.2, 0.2), Vector3(w * 0.95, h * 0.28 + 0.22, 0.34))
				for bk in 2:
					Kit.sphere(g, 0.07, Color(0.55, 0.8, 0.3), Vector3(w * 0.95 + 0.2 + bk * 0.12, 0.07, 0.3), Vector3(1.4, 0.8, 1))
			"acc_frost":
				Kit.torus(g, w * 0.5, w * 0.7, Color(0.65, 0.85, 1.0), Vector3(0, h * 0.66, 0))
				for k in 3:
					var fl := Kit.box(g, Vector3(0.04, 0.3, 0.03), Color(0.85, 0.97, 1.0), Vector3(0, h * 0.52, w * 0.72), 0.7)
					fl.rotation.z = k * PI / 3
			"acc_shield":
				Kit.cylinder(g, 0.32, 0.32, 0.1, Color(0.55, 0.55, 0.6), Vector3(-w * 0.85, h * 0.4, 0.3)).rotation.x = PI / 2
				Kit.sphere(g, 0.1, Color(0.7, 0.7, 0.75), Vector3(-w * 0.85, h * 0.4, 0.38), Vector3(1, 1, 0.6))
				Kit.sphere(g, 0.12, Color(0.4, 0.62, 0.32), Vector3(-w * 0.85 + 0.15, h * 0.4 + 0.2, 0.36), Vector3(1.3, 0.7, 0.6))
			"acc_scepter":
				Kit.cylinder(g, 0.035, 0.035, 0.9, Color(0.95, 0.75, 0.2), Vector3(w * 0.95, h * 0.45, 0.1))
				Kit.sphere(g, 0.14, Color(0.9, 0.15, 0.3), Vector3(w * 0.95, h * 0.95, 0.1), Vector3.ONE, 0.7)
				Kit.torus(g, 0.12, 0.17, Color(0.95, 0.75, 0.2), Vector3(w * 0.95, h * 0.88, 0.1))
			"acc_dumbbell":
				var db := Kit.cylinder(g, 0.04, 0.04, 0.5, Color(0.7, 0.72, 0.78), Vector3(w * 0.95, h * 0.3, 0.2))
				db.rotation.x = PI / 2
				for dz in [-1.0, 1.0]:
					Kit.sphere(g, 0.17, Color(0.2, 0.2, 0.25), Vector3(w * 0.95, h * 0.3, 0.2 + dz * 0.3))
			"acc_raygun":
				Kit.box(g, Vector3(0.16, 0.2, 0.34), Color(0.95, 0.95, 1.0), Vector3(w * 0.95, h * 0.3, 0.2))
				Kit.cylinder(g, 0.05, 0.05, 0.3, Color(1, 0.45, 0.75), Vector3(w * 0.95, h * 0.33, 0.45)).rotation.x = PI / 2
				Kit.sphere(g, 0.07, Color(0.4, 1.0, 0.9), Vector3(w * 0.95, h * 0.33, 0.62), Vector3.ONE, 0.9)
			"hat_graduate":
				Kit.box(g, Vector3(0.7, 0.05, 0.7), Color(0.12, 0.12, 0.2), Vector3(0, top + 0.12, 0)).rotation.y = PI / 4
				Kit.cylinder(g, 0.26, 0.28, 0.16, Color(0.12, 0.12, 0.2), Vector3(0, top + 0.02, 0))
				Kit.cylinder(g, 0.015, 0.015, 0.3, Color(0.95, 0.75, 0.2), Vector3(0.28, top + 0.0, 0.0))
				Kit.sphere(g, 0.07, Color(0.95, 0.75, 0.2), Vector3(0.28, top - 0.18, 0.0))
			"shoe_growth":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.17, Color(0.4, 0.75, 0.3), Vector3(sx * w * 0.5, 0.16, w * 0.45), Vector3(1, 0.6, 1.5))
					Kit.box(g, Vector3(0.28, 0.12, 0.4), Color(1, 1, 1), Vector3(sx * w * 0.5, 0.05, w * 0.45))
					Kit.spike(g, 0.05, 0.16, Color(1, 0.8, 0.2), Vector3(sx * w * 0.5, 0.0, w * 0.45), Vector3.DOWN)
			"acc_backpack":
				Kit.box(g, Vector3(0.5, 0.55, 0.28), Color(0.95, 0.4, 0.3), Vector3(0, h * 0.4, -w * 0.78))
				Kit.box(g, Vector3(0.36, 0.2, 0.06), Color(1, 0.8, 0.25), Vector3(0, h * 0.34, -w * 0.78 - 0.16))
				Kit.torus(g, w * 0.55, w * 0.72, Color(0.75, 0.25, 0.2), Vector3(0, h * 0.62, 0))
			"hat_shower":
				Kit.sphere(g, 0.4, Color(0.65, 0.88, 1.0), Vector3(0, top, 0), Vector3(1, 0.6, 1.05))
				Kit.torus(g, 0.34, 0.42, Color(1, 1, 1), Vector3(0, top - 0.1, 0))
				for k in 3:
					Kit.sphere(g, 0.07, Color(0.95, 0.97, 1.0), Vector3(-0.15 + k * 0.15, top + 0.18, 0.1), Vector3(1, 1, 0.6))
			"shoe_surf":
				for sx in [-1.0, 1.0]:
					Kit.box(g, Vector3(0.3, 0.05, 0.75), Color(0.2, 0.7, 0.95), Vector3(sx * w * 0.5, 0.03, w * 0.5))
					Kit.box(g, Vector3(0.08, 0.06, 0.6), Color(1, 1, 1), Vector3(sx * w * 0.5, 0.07, w * 0.5), 0.0, false)
			"acc_watergun":
				Kit.box(g, Vector3(0.18, 0.26, 0.4), Color(0.2, 0.65, 0.95), Vector3(w * 0.95, h * 0.3, 0.2))
				Kit.cylinder(g, 0.06, 0.06, 0.34, Color(1, 0.85, 0.2), Vector3(w * 0.95, h * 0.38, 0.5)).rotation.x = PI / 2
				Kit.sphere(g, 0.13, Color(0.6, 0.88, 1.0), Vector3(w * 0.95, h * 0.5, 0.12), Vector3.ONE, 0.4)
			"hat_stinkfly":
				Kit.sphere(g, 0.38, Color(0.45, 0.55, 0.25), Vector3(0, top, 0), Vector3(1, 0.55, 1))
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.12, Color(0.85, 0.95, 0.6), Vector3(sx * 0.2, top + 0.14, 0.2), Vector3.ONE, 0.4)
					Kit.sphere(g, 0.2, Color(0.8, 0.9, 1.0), Vector3(sx * 0.3, top + 0.18, -0.12), Vector3(1.6, 0.2, 1), 0.3)
				Kit.sphere(g, 0.1, Color(0.25, 0.3, 0.15), Vector3(0, top + 0.08, 0.3))
			"shoe_bubble":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.17, Color(0.5, 0.65, 0.3), Vector3(sx * w * 0.5, 0.08, w * 0.45), Vector3(1, 0.55, 1.5))
					Kit.sphere(g, 0.2, Color(0.8, 0.95, 0.85), Vector3(sx * w * 0.5, 0.34, w * 0.3), Vector3.ONE, 0.35)
					Kit.sphere(g, 0.1, Color(0.9, 1, 0.9), Vector3(sx * w * 0.5 + 0.18, 0.56, w * 0.25), Vector3.ONE, 0.35)
			"acc_trumpet":
				Kit.cylinder(g, 0.05, 0.05, 0.55, Color(0.95, 0.75, 0.2), Vector3(w * 0.95, h * 0.4, 0.1)).material_override = Kit.metal(Color(0.95, 0.75, 0.2))
				Kit.cylinder(g, 0.05, 0.22, 0.2, Color(0.95, 0.75, 0.2), Vector3(w * 0.95, h * 0.72, 0.1)).material_override = Kit.metal(Color(0.95, 0.75, 0.2))
				Kit.sphere(g, 0.1, Color(0.6, 0.8, 0.35), Vector3(w * 0.95 + 0.12, h * 0.95, 0.1), Vector3.ONE, 0.3)
			"hat_icecrown":
				Kit.torus(g, 0.24, 0.32, Color(0.7, 0.9, 1.0), Vector3(0, top + 0.02, 0), 0.3)
				for k in 5:
					var a := TAU * k / 5.0
					Kit.spike(g, 0.07, 0.4 + (k % 2) * 0.15, Color(0.82, 0.96, 1.0), Vector3(cos(a) * 0.28, top + 0.04, sin(a) * 0.28), Vector3.UP).material_override = Kit.mat(Color(0.82, 0.96, 1.0), 0.8)
				Kit.sphere(g, 0.07, Color(0.3, 0.6, 1.0), Vector3(0, top + 0.05, 0.32), Vector3.ONE, 0.7)
			"shoe_iceblock":
				for sx in [-1.0, 1.0]:
					Kit.box(g, Vector3(0.3, 0.26, 0.42), Color(0.75, 0.93, 1.0), Vector3(sx * w * 0.5, 0.13, w * 0.45), 0.4).material_override = Kit.mat(Color(0.75, 0.93, 1.0), 0.8)
					Kit.spike(g, 0.06, 0.2, Color(1, 1, 1), Vector3(sx * w * 0.5, 0.26, w * 0.45), Vector3.UP)
			"acc_snowglobe":
				Kit.sphere(g, 0.26, Color(0.8, 0.93, 1.0), Vector3(w * 0.95, h * 0.45, 0.1), Vector3.ONE, 0.5).material_override = Kit.mat(Color(0.8, 0.93, 1.0), 0.6)
				Kit.cylinder(g, 0.2, 0.24, 0.1, Color(0.5, 0.35, 0.2), Vector3(w * 0.95, h * 0.45 - 0.26, 0.1))
				for k in 3:
					Kit.sphere(g, 0.04, Color(1, 1, 1), Vector3(w * 0.95 - 0.08 + k * 0.08, h * 0.45 + (k % 2) * 0.1, 0.1), Vector3.ONE, 0.8)
			"hat_crystal":
				Kit.sphere(g, 0.4, Color(0.5, 0.5, 0.55), Vector3(0, top, 0), Vector3(1, 0.6, 1))
				for k in 3:
					Kit.spike(g, 0.1, 0.45 - k * 0.07, Color(0.7, 0.45, 0.95), Vector3(-0.18 + k * 0.18, top + 0.1, 0.0), Vector3(-0.3 + k * 0.3, 1, 0)).material_override = Kit.mat(Color(0.7, 0.45, 0.95), 0.6)
			"shoe_moss":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.22, Color(0.48, 0.48, 0.52), Vector3(sx * w * 0.5, 0.12, w * 0.4), Vector3(1.1, 0.7, 1.3))
					Kit.sphere(g, 0.2, Color(0.35, 0.6, 0.28), Vector3(sx * w * 0.5, 0.24, w * 0.38), Vector3(1.1, 0.35, 1.2))
					Kit.sphere(g, 0.05, Color(1, 0.8, 0.9), Vector3(sx * w * 0.5 + 0.08, 0.32, w * 0.4))
			"acc_hammer":
				Kit.cylinder(g, 0.04, 0.04, 0.8, Color(0.6, 0.4, 0.2), Vector3(-w * 0.95, h * 0.45, 0))
				Kit.box(g, Vector3(0.46, 0.3, 0.3), Color(0.52, 0.52, 0.56), Vector3(-w * 0.95, h * 0.88, 0))
				Kit.sphere(g, 0.08, Color(0.4, 0.62, 0.32), Vector3(-w * 0.95 + 0.15, h * 0.88 + 0.18, 0), Vector3(1.4, 0.5, 1))
			"hat_royalcrown":
				Kit.cylinder(g, 0.3, 0.26, 0.22, Color(0.95, 0.75, 0.2), Vector3(0, top + 0.08, 0), 0.2)
				for k in 5:
					var a := TAU * k / 5.0
					Kit.spike(g, 0.08, 0.3, Color(0.95, 0.75, 0.2), Vector3(cos(a) * 0.27, top + 0.18, sin(a) * 0.27), Vector3.UP)
					Kit.sphere(g, 0.05, [Color(0.9, 0.15, 0.3), Color(0.2, 0.5, 0.95)][k % 2], Vector3(cos(a) * 0.27, top + 0.5, sin(a) * 0.27), Vector3.ONE, 0.6)
			"shoe_gemboot":
				for sx in [-1.0, 1.0]:
					Kit.cylinder(g, 0.14, 0.16, 0.34, Color(0.25, 0.2, 0.55), Vector3(sx * w * 0.5, 0.17, w * 0.4))
					Kit.sphere(g, 0.16, Color(0.25, 0.2, 0.55), Vector3(sx * w * 0.5, 0.06, w * 0.52), Vector3(1, 0.55, 1.4))
					Kit.sphere(g, 0.07, Color(0.4, 0.95, 0.9), Vector3(sx * w * 0.5, 0.26, w * 0.56), Vector3.ONE, 0.8)
					Kit.torus(g, 0.14, 0.18, Color(0.95, 0.75, 0.2), Vector3(sx * w * 0.5, 0.34, w * 0.4))
			"acc_cape":
				Kit.box(g, Vector3(0.12, 0.12, 0.04), Color(0.95, 0.75, 0.2), Vector3(w * 0.5, h * 0.6, w * 0.72), 0.2).rotation.z = PI / 4
				Kit.sphere(g, 0.08, Color(0.9, 0.15, 0.3), Vector3(w * 0.5, h * 0.6, w * 0.76), Vector3.ONE, 0.7)
				Kit.box(g, Vector3(0.16, 0.4, 0.04), Color(0.8, 0.12, 0.2), Vector3(w * 0.5, h * 0.4, w * 0.7))
			"hat_towel":
				Kit.torus(g, 0.36, 0.44, Color(1, 1, 1), Vector3(0, top - 0.1, 0))
				Kit.box(g, Vector3(0.14, 0.35, 0.04), Color(1, 1, 1), Vector3(0.42, top - 0.3, 0.0))
				Kit.sphere(g, 0.06, Color(0.6, 0.88, 1.0), Vector3(-0.3, top - 0.25, 0.3), Vector3(0.8, 1.35, 0.8), 0.4)
			"shoe_rope":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.19, Color(0.95, 0.35, 0.3), Vector3(sx * w * 0.5, 0.1, w * 0.45), Vector3(1, 0.6, 1.5))
					Kit.torus(g, 0.17, 0.2, Color(1, 0.95, 0.3), Vector3(sx * w * 0.5, 0.18, w * 0.35), 0.0).rotation.x = PI / 2
					Kit.box(g, Vector3(0.3, 0.05, 0.05), Color(1, 1, 1), Vector3(sx * w * 0.5, 0.18, w * 0.6), 0.0, false)
			"acc_belt":
				Kit.torus(g, w * 0.7, w * 0.88, Color(0.2, 0.15, 0.1), Vector3(0, h * 0.3, 0))
				Kit.box(g, Vector3(0.36, 0.26, 0.06), Color(0.95, 0.75, 0.2), Vector3(0, h * 0.3, w * 0.86), 0.3)
				Kit.sphere(g, 0.07, Color(0.9, 0.15, 0.3), Vector3(0, h * 0.3, w * 0.9), Vector3.ONE, 0.6)
			"hat_spacehelm":
				Kit.sphere(g, 0.46, Color(0.75, 0.85, 1.0), Vector3(0, top - 0.02, 0), Vector3(1, 0.8, 1), 0.3).material_override = Kit.mat(Color(0.75, 0.85, 1.0), 0.45)
				Kit.torus(g, 0.4, 0.5, Color(0.85, 0.88, 0.95), Vector3(0, top - 0.2, 0))
				Kit.sphere(g, 0.07, Color(1, 0.4, 0.5), Vector3(0.3, top + 0.2, 0.0), Vector3.ONE, 0.8)
			"shoe_float":
				for sx in [-1.0, 1.0]:
					Kit.sphere(g, 0.22, Color(0.6, 0.45, 0.95), Vector3(sx * w * 0.5, 0.2, w * 0.4), Vector3(1, 0.3, 1), 0.7)
					Kit.torus(g, 0.16, 0.26, Color(0.5, 0.95, 1.0), Vector3(sx * w * 0.5, 0.06, w * 0.4), 0.9)
			"acc_drone":
				Kit.sphere(g, 0.16, Color(0.8, 0.85, 0.95), Vector3(w * 0.95, h * 0.85, 0.1), Vector3(1.2, 0.5, 1.2), 0.5)
				Kit.sphere(g, 0.08, Color(0.5, 1.0, 0.7), Vector3(w * 0.95, h * 0.9, 0.1), Vector3.ONE, 0.9)
				Kit.cylinder(g, 0.0, 0.1, 0.25, Color(1, 1, 0.6), Vector3(w * 0.95, h * 0.72, 0.1), 0.5, false)
		if (String(id).contains("_h_") or String(id).contains("_x_")) and (String(id).begins_with("hat_") or String(id).begins_with("shoe_") or String(id).begins_with("acc_")):
			_hard_gear(g, String(id), top, h, w)    # 어려움 전용 모자·신발·목걸이
		if Rules2T.EQUIP.has(String(id)) and Rules2T.EQUIP[String(id)].has("tstage") and (String(id).begins_with("hat_") or String(id).begins_with("shoe_") or String(id).begins_with("acc_")):
			_theme_gear(g, String(id), top, h, w)    # 무대 전용 모자·신발·목걸이 (2026-12-13 수집)
		if String(id).begins_with("glove_"):
			_glove_on_hands(hero, String(id))    # 2026-12-06: 영웅마다 실제 손 위치에 (팔을 따라 움직여요)
		elif String(id).begins_with("armor_"):
			_generic_gear(g, String(id), h, w, _armor_spot(hero))
		if hid == "ddonggun" and hero and hero.has_method("gear_part"):    # 모자는 머리와, 신발은 발과 같이 움직이게
			hero.gear_part(root_g, n0, String(id))
		if feet_x >= 0.0 and String(id).begins_with("shoe_"):    # 신발을 실제 발 위치로 (좌우 ±feet_x, 앞 feet_z)
			for ci in range(n0, g.get_child_count()):
				var m := g.get_child(ci) as Node3D
				var sg := signf(m.position.x)
				m.position.x += sg * (feet_x - w * 0.5)
				m.position.z += feet_z - w * 0.4


## 무대 전용 옷 (2026-12-13 수집): 무대 분위기 색과 장식. 모자=이끼 새싹/눈꽃 수정, 신발=둥지 가지/구름, 목걸이=성문 방패/그림자 구슬
static func _theme_gear(g: Node3D, id: String, top: float, h: float, w: float) -> void:
	var e: Dictionary = Rules2T.EQUIP[id]
	var col: Color = e.get("col", Color(0.8, 0.8, 0.8))
	match String(e.get("theme", "")):
		"moss":
			Kit.sphere(g, 0.36, col.darkened(0.3), Vector3(0, top + 0.02, 0), Vector3(1.1, 0.6, 1.1))
			Kit.torus(g, 0.3, 0.4, col.darkened(0.45), Vector3(0, top - 0.02, 0))
			Kit.cylinder(g, 0.02, 0.03, 0.22, Color(0.3, 0.6, 0.2), Vector3(0, top + 0.28, 0))
			for sx in [-1.0, 1.0]:
				Kit.sphere(g, 0.16, col, Vector3(sx * 0.14, top + 0.4, 0), Vector3(1.4, 0.3, 0.8)).rotation.z = sx * 0.4
		"ice":
			Kit.sphere(g, 0.36, col.darkened(0.2), Vector3(0, top + 0.02, 0), Vector3(1.1, 0.6, 1.1))
			Kit.torus(g, 0.3, 0.4, Color(1, 1, 1), Vector3(0, top - 0.02, 0))
			for k in 3:
				var c := Kit.cylinder(g, 0.0, 0.09, 0.4 - abs(k - 1) * 0.1, col.lightened(0.3), Vector3((k - 1) * 0.2, top + 0.3, 0), 0.6, false)
				c.rotation.z = -(k - 1) * 0.3
		"nest":
			for sx in [-1.0, 1.0]:
				Kit.sphere(g, 0.24, col, Vector3(sx * w * 0.5, 0.16, w * 0.4), Vector3(1, 0.5, 1.2))
				Kit.torus(g, 0.17, 0.27, Color(0.45, 0.3, 0.15), Vector3(sx * w * 0.5, 0.05, w * 0.4))
				Kit.cylinder(g, 0.02, 0.02, 0.3, Color(0.4, 0.28, 0.12), Vector3(sx * w * 0.5, 0.3, w * 0.4)).rotation.z = sx * 0.6
		"cloud":
			for sx in [-1.0, 1.0]:
				for k in 3:
					Kit.sphere(g, 0.13 + (0.04 if k == 1 else 0.0), Color(1, 1, 1), Vector3(sx * w * 0.5 + (k - 1) * 0.13, 0.14 + (0.06 if k == 1 else 0.0), w * 0.4), Vector3(1, 0.8, 1), 0.3)
				Kit.torus(g, 0.16, 0.26, Color(0.6, 0.85, 1.0), Vector3(sx * w * 0.5, 0.03, w * 0.4), 0.8)
		"gate":
			Kit.torus(g, w * 0.4, w * 0.5, Color(0.5, 0.5, 0.55), Vector3(0, h * 0.62, w * 0.18))
			Kit.box(g, Vector3(0.3, 0.36, 0.08), col, Vector3(0, h * 0.46, w * 0.58), 0.2)
			Kit.cylinder(g, 0.0, 0.15, 0.14, col.lightened(0.2), Vector3(0, h * 0.24, w * 0.58)).rotation.x = PI
			Kit.sphere(g, 0.06, Color(1, 0.8, 0.25), Vector3(0, h * 0.48, w * 0.64), Vector3.ONE, 0.8)
		_:    # shadow
			Kit.torus(g, w * 0.4, w * 0.5, Color(0.2, 0.15, 0.3), Vector3(0, h * 0.62, w * 0.18))
			Kit.sphere(g, 0.17, col, Vector3(0, h * 0.46, w * 0.58), Vector3.ONE, 0.9)
			Kit.torus(g, 0.2, 0.26, Color(0.75, 0.5, 1.0), Vector3(0, h * 0.46, w * 0.58), 0.9).rotation.x = PI / 2


## 어려움 전용 옷: 붉은 색에 불꽃 느낌 (모자=뿔, 신발=불꽃 발, 목걸이=불씨 펜던트)
static func _hard_gear(g: Node3D, id: String, top: float, h: float, w: float) -> void:
	var Rules2 := preload("res://scenes/survivor/survivor_rules.gd")
	var col: Color = Rules2.EQUIP[id].get("col", Color(0.85, 0.2, 0.15))
	var flame := Color(1.0, 0.65, 0.12)
	var hell: bool = bool(Rules2.EQUIP[id].get("hell", false))
	if hell:    # 지옥 옷: 보랏빛 지옥불 + 뿔·가시 더
		flame = Color(0.75, 0.3, 1.0)
	if id.begins_with("hat_"):
		Kit.sphere(g, 0.36, col.darkened(0.35), Vector3(0, top + 0.04, 0), Vector3(1.15, 0.6, 1.1))
		Kit.torus(g, 0.3, 0.4, flame, Vector3(0, top - 0.02, 0))
		for sx in [-1.0, 1.0]:
			var horn := Kit.cylinder(g, 0.0, 0.1, 0.34, col, Vector3(sx * 0.25, top + 0.3, 0), 0.5, false)
			horn.rotation.z = -sx * 0.35
			if hell:
				var h2 := Kit.cylinder(g, 0.0, 0.07, 0.26, flame, Vector3(sx * 0.12, top + 0.36, -0.1), 0.6, false)
				h2.rotation.z = -sx * 0.15
		if hell:
			Kit.sphere(g, 0.08, Color(1, 0.3, 0.45), Vector3(0, top + 0.1, 0.34), Vector3.ONE, 1.0)
	elif id.begins_with("shoe_"):
		for sx in [-1.0, 1.0]:
			Kit.sphere(g, 0.24, col.darkened(0.3), Vector3(sx * w * 0.5, 0.18, w * 0.4), Vector3(1, 0.5, 1.2), 0.6)
			Kit.torus(g, 0.16, 0.27, flame, Vector3(sx * w * 0.5, 0.05, w * 0.4), 0.9)
	else:
		Kit.torus(g, w * 0.4, w * 0.5, flame, Vector3(0, h * 0.62, w * 0.18))
		Kit.sphere(g, 0.16, col, Vector3(0, h * 0.48, w * 0.55), Vector3(1, 1.2, 0.8), 0.9)
		Kit.sphere(g, 0.07, flame, Vector3(0, h * 0.5, w * 0.68), Vector3.ONE, 1.0)


## 장갑: 영웅마다 실제 손(팔 축)에 매달아요. 손이 없는 똥은 몸 옆에 짧은 팔과 손을 만들어요.
## 손 자리는 hero_models 의 _hand_spots 한 곳에서만 정해요 (어려움 전용 장갑도 같은 값).
static func _hand_spots(hero: Node3D) -> Array:
	var out: Array = []    # {"parent": Node3D, "pos": Vector3, "stub": Vector3 또는 null(짧은 팔 시작점), "scale": 손 크기 배율}
	if hero == null:
		return out
	if hero is Prince3D:
		var sa: Node3D = hero.get("_sword_arm")
		var ca: Node3D = hero.get("_chain_arm")
		if sa:
			out.append({"parent": sa, "pos": Vector3(0.38, -0.1, 0.05), "k": 1.25})
		if ca:
			out.append({"parent": ca, "pos": Vector3(-0.34, -0.2, 0.05), "k": 1.25})
		return out
	var hid := String(hero.get("id"))
	var body: Node3D = hero.get("_body")
	var s := float(hero.get("_s")) if hero.get("_s") != null else 0.8
	if hid == "ddonggun":
		out.append({"parent": hero.get("_arm_l"), "pos": Vector3(-0.23 * s, -0.5 * s, 0.1), "k": 1.3})
		out.append({"parent": hero.get("_arm_r"), "pos": Vector3(0.13 * s, 0.87 * s, 0.0), "k": 1.3})
	elif hid == "ddongyeon":
		out.append({"parent": hero.get("_saber"), "pos": Vector3.ZERO, "k": 0.95})
		out.append({"parent": hero.get("_vee"), "pos": Vector3(0.5, 0.72, 0.0), "k": 0.85})
	elif body:
		# 손이 없는 똥: 가운데 층 옆면에서 짧은 팔이 나와 앞쪽 아래에 손이 있어요
		var y := 0.92 * s
		var r := 0.66 * s * 0.92
		for sx in [-1.0, 1.0]:
			out.append({"parent": body, "pos": Vector3(sx * (r + 0.2 * s), y - 0.18 * s, 0.14 * s), "stub": Vector3(sx * (r - 0.06 * s), y + 0.04 * s, 0.1 * s), "k": 1.0})
	return out


static func _glove_on_hands(hero: Node3D, id: String) -> void:
	var Rules2 := preload("res://scenes/survivor/survivor_rules.gd")
	var col: Color = Rules2.EQUIP[id].get("col", Color(0.8, 0.8, 0.8))
	var big: bool = id.ends_with("_b") or bool(Rules2.EQUIP[id].get("hard", false)) or Rules2.EQUIP[id].has("tstage")
	var skin := Color(0.6, 0.4, 0.2)
	if hero and hero.get("_col") != null:
		skin = hero.get("_col")
	var made: Array = hero.get_meta("glove_nodes", []) if hero else []
	for sp in _hand_spots(hero):
		var par: Node3D = sp.parent
		if par == null:
			continue
		var n := Node3D.new()
		n.name = "Glove"
		n.position = sp.pos
		par.add_child(n)
		made.append(n)
		var r := (0.2 if big else 0.16) * float(sp.k)
		if sp.has("stub"):
			var st := Kit.cylinder(par, 0.07, 0.09, 1.0, skin, Vector3.ZERO)
			Kit.stretch_between(st, sp.stub, sp.pos)
			made.append(st)
		Kit.sphere(n, r, col, Vector3.ZERO, Vector3.ONE, 0.5)
		# 손목 단(커프): 팔이 오는 쪽(몸 안쪽·아래)으로 붙여요
		var cuff := Kit.torus(n, r * 0.8, r * 1.05, Color(1, 0.9, 0.4) if big else col.lightened(0.3), Vector3(0, r * 0.7, 0))
		if sp.has("stub"):    # 손목 단이 팔 쪽을 향하게
			var back: Vector3 = (sp.stub - sp.pos).normalized()
			cuff.basis = Kit.basis_along(back)
			cuff.position = back * r * 0.75
	hero.set_meta("glove_nodes", made)


## 장갑·갑옷 공통 모양: 옷마다 정한 색(col)으로 양손 장갑 / 몸 앞 흉갑 (b 옷은 더 크고 금테·반짝)
## 갑옷 자리 (영웅마다 몸 모양이 달라서): x=흉갑 반지름, y=가운데 높이, z=앞으로 나온 정도. 얼굴 아래 몸에 붙어요.
static func _armor_spot(hero: Node3D) -> Vector3:
	if hero == null:
		return Vector3(0.45, 0.5, 0.25)
	if hero is Prince3D:
		return Vector3(0.4, 0.4, 0.6)    # 입(높이 0.84) 아래 배에만
	var hid := String(hero.get("id"))
	var s := float(hero.get("_s")) if hero.get("_s") != null else 0.8
	if hid == "ddonggun":
		return Vector3(0.6, 0.7, 0.7)
	if hid == "ddongyeon":
		return Vector3(0.5, 0.85, 0.55)
	return Vector3(0.55 * s, 0.3 * s, 0.6 * s)


static func _generic_gear(g: Node3D, id: String, _h: float, _w: float, spot := Vector3(0.45, 0.5, 0.25)) -> void:
	var Rules2 := preload("res://scenes/survivor/survivor_rules.gd")
	var col: Color = Rules2.EQUIP[id].get("col", Color(0.8, 0.8, 0.8))
	var big: bool = id.ends_with("_b") or bool(Rules2.EQUIP[id].get("hard", false)) or Rules2.EQUIP[id].has("tstage")
	var r := spot.x
	var y := spot.y
	var z := spot.z
	Kit.sphere(g, r, col, Vector3(0, y, z), Vector3(1.1, 0.8, 0.45), 0.5)
	# 윗단: 몸 옆으로 튀어나오던 둥근 테 대신, 가슴 앞에 납작한 띠로 붙여요 (몸·팔과 안 겹치게)
	Kit.box(g, Vector3(r * 1.5, 0.06, 0.05), Color(1, 0.88, 0.35) if big else col.lightened(0.35), Vector3(0, y + r * 0.42, z + r * 0.34))
	if big:
		Kit.sphere(g, r * 0.16, Color(1, 1, 1), Vector3(0, y, z + r * 0.22), Vector3.ONE, 0.9)
		for sx in [-1.0, 1.0]:
			Kit.sphere(g, r * 0.35, col.lightened(0.15), Vector3(sx * r * 1.05, y + r * 0.5, z * 0.5), Vector3(1.0, 0.7, 1.0), 0.5)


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
	var _sprout: Node3D            # 꼬마 똥 머리 새싹
	var _sdrops: Array = []        # 쌩쌩이 이마 땀방울 (아래로 흘러내려요)
	var _s := 0.8                  # 몸 크기
	var skin_color := Color(0, 0, 0, 0)   # 스킨 몸 색 (투명 = 없음)
	var skin_cols: Array = []            # 세 겹을 다른 색으로 칠하는 스킨
	var skin_deco := ""                  # 스킨 장식 모양
	var _top := 1.0                # 머리 꼭대기 높이
	var _face_y := 0.6             # 눈 높이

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
			"ddonggun":
				# 똥건 [제안·시안] 귀여운 웃는 똥 머리 + 둥근 근육 몸통 + 알통 + 파리 3마리
				_col = Color(0.55, 0.36, 0.18)
				s = 1.0
			"ddongyeon":
				# 똥연 [제안] 외계 똥: 가시 돋친 붉은 갈색 공 몸 + 은빛 보라 왕관 + 분홍 광선검 (아드님 그림)
				_col = Color(0.64, 0.27, 0.21)    # 그림의 붉은 갈색
				s = 1.0
		if skin_color.a > 0.0:    # 스킨 몸 색
			_col = skin_color
		var stack := [[0.0, 0.85, 0.58], [0.56, 0.66, 0.62], [1.0, 0.45, 0.66]]
		if id == "runny":
			stack = [[0.0, 0.95, 0.4], [0.42, 0.7, 0.5], [0.78, 0.45, 0.6]]
		if id == "ddongyeon":
			stack = [[0.0, 0.64, 1.0], [0.3, 0.62, 1.0], [0.55, 0.42, 0.9]]    # 세 겹이 겹쳐 하나의 둥근 공이 돼요
		var lift := 0.55 if id == "ddonggun" else (0.5 if id == "ddongyeon" else 0.0)
		var ti := 0
		for t in stack:
			var tc: Color = skin_cols[ti] if skin_cols.size() > ti else _col
			ti += 1
			_tiers.append(Kit.sphere(_body, t[1] * s, tc, Vector3(0, (0.42 + t[0] + lift) * s, 0), Vector3(1, t[2], 0.92)))
		var top: float = (0.42 + float(stack[2][0]) + lift) * s + 0.3 * s
		if id != "ddongyeon":    # 똥연은 그림처럼 꼭지 없이 둥근 공 위에 왕관
			_tiers.append(Kit.sphere(_body, 0.18 * s, _col, Vector3(0.05, top, 0), Vector3(1, 1.1, 1)))
		var face_y: float = (0.42 + float(stack[1][0]) + lift) * s + 0.05
		var er := 0.15 * s if id != "kid" else 0.19 * s
		var ex := 0.2
		var ez := 0.55
		if id == "ddongyeon":    # 그림처럼 크고 동그란 눈을 넓게
			er = 0.16 * s
			ex = 0.2
			ez = 0.56
			face_y += 0.12
		Kit.eye(_body, Vector3(-ex * s, face_y, ez * s), er)
		Kit.eye(_body, Vector3(ex * s, face_y, ez * s), er)
		match id:
			"kid":
				# 동그란 큰 눈, 머리에 새싹
				Kit.blush(_body, Vector3(-0.38 * s, face_y - 0.15, 0.5 * s), 0.08)
				Kit.blush(_body, Vector3(0.38 * s, face_y - 0.15, 0.5 * s), 0.08)
				# 새싹은 따로 묶어 두어요: 가만히 있으면 프로펠러처럼 빙글빙글 돌아요
				_sprout = Node3D.new()
				_sprout.position = Vector3(0, top, 0)
				_body.add_child(_sprout)
				Kit.cylinder(_sprout, 0.03, 0.03, 0.25, Color(0.3, 0.6, 0.25), Vector3(0, 0.2, 0))
				for sx in [-1.0, 1.0]:
					var leaf := Kit.sphere(_sprout, 0.12, Color(0.4, 0.75, 0.3), Vector3(sx * 0.12, 0.33, 0), Vector3(1.4, 0.4, 0.8))
					leaf.rotation.z = sx * 0.4
			"runny":
				# 땀방울과 꽉 쥔 입, 흘러내린 자국
				# 2026-11-29 사용자: "쌩쌩이는 땀방울 세 방울 이런식" → 이마 옆에 땀방울 세 개
				# 2026-12-17 사용자: 땀방울이 고정이라 → 이마에서 생겨 볼 아래로 흘러내리고 다시 맺혀요
				var di := 0
				for d in [Vector3(0.42, 0.42, 0.3), Vector3(0.55, 0.22, 0.4), Vector3(0.36, 0.05, 0.5)]:
					var dm := Kit.sphere(_body, 0.11, Color(0.6, 0.88, 1.0), Vector3(d.x * s, face_y + d.y, d.z * s), Vector3(0.8, 1.35, 0.8), 0.4)
					_sdrops.append({"n": dm, "p": Vector3(d.x * s, face_y + d.y, d.z * s), "ph": di / 3.0})
					di += 1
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
			"ddonggun":
				_build_ddonggun(s, top, face_y)
				_build_muscle(s)
			"ddongyeon":
				_build_ddongyeon(s, top, face_y)
		_s = s
		_top = top
		_face_y = face_y
		_build_god_form(s, top, face_y)
		if skin_deco != "":    # 스킨 장식 (2026-12-13 수집)
			SkinModels.deco(_mg.head if not _mg.is_empty() else _body, skin_deco, s, top, face_y)
		_glow = Kit.sphere(self, 1.2, _god_col, Vector3(0, 0.8, 0), Vector3.ONE, 2.0, false)
		_glow.material_override = Kit.mat(Color(_god_col.r, _god_col.g, _god_col.b, 0.1 if id == "kid" else 0.22), 2.0, 0.5, true, false)
		_glow.visible = false

	## 똥연 [제안]: 가시 공 몸, 큰 눈과 활짝 웃는 입, 한 손 브이, 다른 손에 분홍 광선검, 은빛 보라 왕관(금빛은 왕자 전용이라 안 써요)
	var _saber: Node3D
	var _vee: Node3D
	var _vee_fg: Node3D            # 브이 손가락 (팔을 들 때만 보여요)
	var _legs: Array[Node3D] = []
	var _sarm: Node3D              # 광선검 쥔 팔의 어깨 축
	var saber_spin := 0.0          # 대기 연출이 칼을 빙글 돌릴 때 (Gag 가 채워요)
	var vee_up := 0.0              # 브이 팔을 드는 정도 0~1 (Gag 가 채워요)
	var walk := 0.0                # 걷는 정도 0~1. 멈추거나 출발할 때 부드럽게 바뀌어요 (Gag 가 채워요)
	var step_ph := 0.0             # 걸음 박자. PI마다 한 발 (발소리·먼지도 여기에 맞춰요)
	var _rot := Vector3.ZERO       # 대기·걷기 몸 기울기 (몸짓이 덧입혀져도 섞이지 않게 따로 기억해요)
	var _side := 0.0
	## 걷는 모습 (2026-12-23 오빠 "움직임도 다시 체크해"): [걸음 빠르기, 통통 높이, 뒤뚱 기울기, 앞으로 숙임, 착지 때 눌림]
	const WALK := {
		"kid": [11.0, 0.17, 0.13, 0.12, 0.14],         # 쪼꼬미: 깡충깡충
		"runny": [6.0, 0.03, 0.18, 0.28, 0.02],        # 쌩쌩이: 스케이트 타듯 쓱쓱
		"gassy": [7.5, 0.05, 0.2, 0.08, 0.12],         # 뿌웅이: 출렁출렁 뒤뚱뒤뚱
		"icy": [13.0, 0.04, 0.09, 0.15, 0.04],         # 꽁꽁이: 추워서 종종걸음
		"rock": [7.48, 0.07, 0.11, 0.07, 0.13],        # 우직돌: 쿵 쿵
		"ddonggun": [9.0, 0.07, 0.09, 0.14, 0.06],     # 똥건: 팔을 힘차게 흔드는 씩씩한 걸음
		"ddongyeon": [9.0, 0.06, 0.07, 0.1, 0.03]}     # 똥연: 두 발로 총총
	var swing_t := -1.0            # 광선검 휘두르는 중이면 0 이상 (swing_saber 가 시작)
	const SWING_LEN := 0.5
	const SABER_TILT := -1.35

	## 광선검 휘두르기 시작: 어깨에서 위로 들어(준비) → 쓱 내려 베고(휘두름) → 천천히 돌아와요(마무리)
	func swing_saber() -> void:
		swing_t = 0.0

	func _build_ddongyeon(s: float, _top: float, face_y: float) -> void:
		var cy := face_y - 0.05
		# 가시: 그림처럼 몸과 같은 색의 짧고 통통한 가시가 둘레에 촘촘히 (얼굴 쪽만 비움)
		for k in 24:
			var y := 1.0 - 2.0 * (k + 0.5) / 24.0
			var rr := sqrt(maxf(1.0 - y * y, 0.0))
			var a := k * 2.399963
			var d := Vector3(cos(a) * rr, y, sin(a) * rr)
			if d.z > 0.55 and absf(d.y) < 0.6:
				continue
			# 끝이 둥근 말랑한 가시(뾰족 원뿔 대신)로 3D 캐릭터처럼
			var sp := Kit.cylinder(_body, 0.04, 0.2, 0.36, _col, Vector3.ZERO)
			sp.basis = Kit.basis_along(d)
			sp.position = Vector3(0, cy - 0.1, 0) + d * (0.6 * s + 0.12)
			Kit.sphere(_body, 0.045, _col, Vector3(0, cy - 0.1, 0) + d * (0.6 * s + 0.3), Vector3.ONE, 0.0, false)
			_tiers.append(sp)
		# 얼굴: 큰 눈(위에서 만듦) + 활짝 벌린 반달 입(까만 입 속, 윗니, 분홍 혀)
		# 그림처럼 얼굴 아래 반을 차지하는 커다란 D자 입
		Kit.sphere(_body, 0.2 * s, Color(0.2, 0.04, 0.05), Vector3(0, face_y - 0.36, 0.55 * s), Vector3(2.5, 0.95, 0.5), 0.0, false)
		Kit.sphere(_body, 0.2 * s, Color(1, 1, 1), Vector3(0, face_y - 0.26, 0.6 * s), Vector3(2.1, 0.22, 0.4), 0.0, false)    # 윗니(둥글게)
		Kit.sphere(_body, 0.13 * s, Color(0.95, 0.42, 0.45), Vector3(0, face_y - 0.47, 0.62 * s), Vector3(1.9, 0.8, 0.45), 0.0, false)
		pass
		pass
		# 왕관: 그림처럼 금빛 다섯 뿔 + 가운데 타원 보석 (2026-12-04 주인님 "이미지처럼, 색도 맞추고")
		var crown := Node3D.new()
		crown.position = Vector3(0, cy + 0.5 * s, 0.05)
		crown.scale = Vector3.ONE * 1.15
		crown.rotation.z = -0.1
		_body.add_child(crown)
		var gold := Color(0.92, 0.7, 0.2)
		Kit.cylinder(crown, 0.32, 0.3, 0.24, gold, Vector3(0, 0.12, 0), 0.25)
		for k in 5:
			var a2 := TAU * k / 5.0 + PI / 2.0
			Kit.spike(crown, 0.12, 0.38, gold, Vector3(cos(a2) * 0.25, 0.22, sin(a2) * 0.25), Vector3(cos(a2) * 0.15, 1, sin(a2) * 0.15))
		Kit.sphere(crown, 0.07, Color(1, 0.82, 0.3), Vector3(0, 0.13, 0.31), Vector3(0.75, 1.15, 0.5), 0.4)
		# 가느다란 팔다리
		var lim := _col
		# 다리는 엉덩이 축에 매달아 걸을 때 번갈아 앞뒤로 움직여요
		for sx in [-1.0, 1.0]:
			var hip := Node3D.new()
			hip.position = Vector3(sx * 0.2 * s, 0.6 * s, 0.05)
			_body.add_child(hip)
			Kit.capsule(hip, 0.06, 0.62, lim, Vector3(sx * 0.04 * s, -0.3 * s, 0)).rotation.z = sx * 0.22
			Kit.sphere(hip, 0.11 * s, lim, Vector3(sx * 0.12 * s, -0.57 * s, 0.09), Vector3(1, 0.55, 1.6))
			hip.set_meta("y0", hip.position.y)
			_legs.append(hip)
		# 브이 하는 팔 (그림에서 오른쪽): 몸에서 위로, 손끝에 손가락 두 개
		_vee = Node3D.new()
		_vee.position = Vector3(0.6 * s, cy + 0.1, 0.05)
		_body.add_child(_vee)
		_vee_fg = Node3D.new()
		_vee.add_child(_vee_fg)
		# 그림처럼 팔꿈치가 굽은 가느다란 팔: 옆으로 나갔다가 위로
		var el := Vector3(0.42, 0.18, 0.05)
		var hd := Vector3(0.5, 0.72, 0)
		Kit.sphere(_vee, 0.08, lim, Vector3.ZERO)
		Kit.stretch_between(Kit.cylinder(_vee, 0.06, 0.075, 1.0, lim), Vector3.ZERO, el)
		Kit.sphere(_vee, 0.06, lim, el)
		Kit.stretch_between(Kit.cylinder(_vee, 0.06, 0.06, 1.0, lim), el, hd)
		Kit.sphere(_vee, 0.11, lim, hd)
		# 브이: 손바닥에서 두 손가락이 V자로 벌어지고, 접은 손가락 마디 + 엄지
		for sp in [-0.28, 0.28]:
			var fg := Kit.capsule(_vee_fg, 0.045, 0.32, lim, hd + Vector3(-sin(sp) * 0.14, cos(sp) * 0.14 + 0.02, 0))
			fg.rotation.z = sp
		Kit.sphere(_vee_fg, 0.06, lim, hd + Vector3(0.02, 0.0, 0.08), Vector3(1.3, 0.8, 1))
		Kit.sphere(_vee_fg, 0.045, lim, hd + Vector3(-0.1, -0.02, 0.06))
		# 광선검 쥔 팔 (그림에서 왼쪽): 아래로 내려 손에 칼자루, 분홍 칼날이 비스듬히 위로
		# 그림처럼 굽은 팔: 옆으로 나가 팔꿈치를 꺾고 앞쪽 손으로
		var sh := Vector3(-0.58 * s, cy - 0.1, 0.2)
		var el2 := Vector3(-1.0 * s, cy - 0.45, 0.45)
		var hd2 := Vector3(-0.7 * s, cy - 0.7, 0.85)
		# 어깨 축(_sarm)에 매달아 어깨에서부터 휘둘러요
		_sarm = Node3D.new()
		_sarm.position = sh
		_body.add_child(_sarm)
		el2 -= sh
		hd2 -= sh
		Kit.sphere(_sarm, 0.08, lim, Vector3.ZERO)
		Kit.stretch_between(Kit.cylinder(_sarm, 0.06, 0.075, 1.0, lim), Vector3.ZERO, el2)
		Kit.sphere(_sarm, 0.06, lim, el2)
		Kit.stretch_between(Kit.cylinder(_sarm, 0.06, 0.06, 1.0, lim), el2, hd2)
		_saber = Node3D.new()
		_saber.position = hd2
		_saber.rotation.z = SABER_TILT
		_sarm.add_child(_saber)
		Kit.sphere(_saber, 0.12, lim, Vector3.ZERO)
		Kit.cylinder(_saber, 0.07, 0.07, 0.4, Color(0.7, 0.72, 0.8), Vector3(0, 0.12, 0))
		Kit.torus(_saber, 0.05, 0.11, Color(0.55, 0.57, 0.65), Vector3(0, 0.32, 0)).rotation.x = 0.0
		var blade := Kit.cylinder(_saber, 0.05, 0.05, 1.5, Color(1, 0.88, 1), Vector3(0, 1.1, 0), 2.5, false)
		blade.material_override = Kit.mat(Color(1, 0.88, 1), 2.5, 0.3, true, false)    # 하얀 심
		var glow := Kit.cylinder(_saber, 0.1, 0.1, 1.58, Color(1, 0.2, 0.9), Vector3(0, 1.1, 0), 2.0, false)
		glow.material_override = Kit.mat(Color(1, 0.2, 0.9, 0.55), 2.0, 0.3, true, false)    # 그림처럼 진분홍 빛
		Kit.sphere(_saber, 0.06, Color(1, 0.8, 1), Vector3(0, 1.85, 0), Vector3.ONE, 2.5, false)

	## 똥건 시안: 근육 몸통(가슴·6팩·알통 팔), 찡그린 눈썹, 드러낸 이빨, 머리 위 파리 3마리(_flies 가 도는 건 _process 에서)
	var _flies: Node3D
	var _arm_l: Node3D
	var _arm_r: Node3D
	var punch := 0.0               # 대기 개그 헛스윙: -1 = 주먹을 뒤로 당김, 1 = 앞으로 쭉 뻗음 (Gag 가 채워요)
	var _act := ""
	var _act_u := 0.0

	## 스킬 몸동작 중이면 팔이 거기에 맞게 움직여요 ("" 이면 평소 팔)
	func set_act(kind: String, u := 0.0) -> void:
		_act = kind
		_act_u = u

	func _build_ddonggun(s: float, top: float, face_y: float) -> void:
		# 주인님 참고 그림(2026-12-02 "이런 느낌"): 귀여운 웃는 똥 머리 + 둥글둥글 근육 몸통 + 알통 든 팔 + 파리 3마리
		var skin := Color(0.98, 0.72, 0.52)
		var dark := skin.darkened(0.3)
		# 몸통: 둥근 배 + 큼직한 가슴 두 덩이(가운데 골) + 6팩(2×3)
		var belly_c := Vector3(0, 0.55 * s, 0.05)
		var belly_r := Vector3(1.25, 1.0, 0.9) * 0.7 * s
		Kit.sphere(_body, 0.7 * s, skin, belly_c, Vector3(1.25, 1.0, 0.9))
		for sx in [-1.0, 1.0]:
			Kit.sphere(_body, 0.4 * s, skin, Vector3(sx * 0.36 * s, 0.78 * s, 0.38 * s), Vector3(1.2, 0.8, 0.7))
			# 6팩은 배의 둥근 면에 붙여요 (같은 깊이에 두면 위 네 칸은 배 속에 묻히고 맨 아래만 튀어나와요)
			for k in 3:
				var ab := Vector2(sx * 0.17, 0.37 - k * 0.145) * s
				var am := Kit.sphere(_body, 0.15 * s, skin, _on_ball(ab, belly_c, belly_r), Vector3(0.95, 0.44, 0.3))
				am.rotation.x = asin(clampf((belly_c.y - ab.y) / belly_r.y, -1.0, 1.0)) * 0.8
		var mid := PackedVector2Array([Vector2(-0.013, 0.47) * s, Vector2(0.013, 0.47) * s, Vector2(0.013, 0.02) * s, Vector2(-0.013, 0.02) * s])
		_ball_patch(mid, belly_c, belly_r, 0.012, dark)
		# 알통 팔: 왼쪽은 굽혀 내린 팔, 오른쪽은 번쩍 든 알통과 주먹
		# 어깨 축(_arm_l·_arm_r)에 매달아 팔이 움직여요(2026-12-04 주인님 "팔 올리고만 있네, 팔 아프겠다")
		var sh_y := 0.85 * s
		_arm_l = Node3D.new()
		_arm_l.position = Vector3(-0.75 * s, sh_y, 0.1)
		_body.add_child(_arm_l)
		Kit.sphere(_arm_l, 0.34 * s, skin, Vector3(-0.25 * s, -0.15 * s, 0), Vector3(0.95, 1.0, 0.95))
		Kit.sphere(_arm_l, 0.2 * s, skin, Vector3(-0.23 * s, -0.5 * s, 0.1))
		_arm_r = Node3D.new()
		_arm_r.position = Vector3(0.75 * s, sh_y, 0.1)
		_body.add_child(_arm_r)
		Kit.sphere(_arm_r, 0.34 * s, skin, Vector3(0.2 * s, 0.1 * s, 0), Vector3(0.95, 1.0, 0.95))
		Kit.sphere(_arm_r, 0.3 * s, skin, Vector3(0.27 * s, 0.5 * s, 0))
		Kit.sphere(_arm_r, 0.22 * s, skin, Vector3(0.13 * s, 0.87 * s, 0), Vector3(1.0, 0.95, 1.0))
		# 얼굴: 큰 눈 + 볼터치 + 활짝 웃는 입
		Kit.blush(_body, Vector3(-0.42 * s, face_y - 0.12, 0.5 * s), 0.1)
		Kit.blush(_body, Vector3(0.42 * s, face_y - 0.12, 0.5 * s), 0.1)
		# 입은 머리 맨 아래 덩이의 겉면에 붙여요 (공으로 만들면 아래 절반이 묻혀서 시무룩한 입으로 보였어요)
		var jaw_c := Vector3(0, 0.97 * s, 0)
		var jaw_r := Vector3(0.85, 0.85 * 0.58, 0.85 * 0.92) * s
		_ball_patch(_smile(Vector2(0, face_y - 0.31), 0.25 * s, 0.19 * s, 0.05 * s), jaw_c, jaw_r, 0.012, Color(0.6, 0.12, 0.12))
		_ball_patch(_smile(Vector2(0, face_y - 0.415), 0.13 * s, 0.075 * s, -0.03 * s), jaw_c, jaw_r, 0.022, Color(1, 0.55, 0.55))
		# 머리 위 파리 3마리
		_flies = Node3D.new()
		_flies.position = Vector3(0, top + 0.4, 0)
		_body.add_child(_flies)
		for k in 3:
			var a := TAU * k / 3.0
			var f := Node3D.new()
			f.position = Vector3(cos(a) * 0.55, 0.1 * k, sin(a) * 0.55)
			_flies.add_child(f)
			Kit.sphere(f, 0.1, Color(0.08, 0.08, 0.1), Vector3.ZERO, Vector3(1, 0.8, 1.3))
			# 그림처럼 위로 쫑긋 선 날개 두 장
			for wx in [-1.0, 1.0]:
				Kit.sphere(f, 0.09, Color(0.85, 0.92, 1.0), Vector3(wx * 0.07, 0.15, -0.02), Vector3(0.55, 1.15, 0.3), 0.2, false).rotation.z = -wx * 0.4

	## 둥근 몸(가운데 c, 반지름 r) 앞쪽 겉면에서 (x, y) 자리의 점
	static func _on_ball(p: Vector2, c: Vector3, r: Vector3) -> Vector3:
		var u := (p.x - c.x) / r.x
		var v := (p.y - c.y) / r.y
		return Vector3(p.x, p.y, c.z + r.z * sqrt(maxf(1.0 - u * u - v * v, 0.0)))

	## 활짝 웃는 입 테두리: 위는 살짝 처진 곡선(sag), 아래는 둥근 반달
	static func _smile(at: Vector2, w: float, h: float, sag: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 17:
			var a := PI * i / 16.0
			pts.append(at + Vector2(-cos(a) * w, -sin(a) * sag))
		for i in range(1, 16):
			var a := PI * i / 16.0
			pts.append(at + Vector2(cos(a) * w, -sin(a) * h))
		return pts

	## 납작한 모양(위에서부터 시계 방향)을 둥근 몸 겉면에 딱 붙여요. off 만큼만 떠 있어서 묻히지도 뜨지도 않아요
	func _ball_patch(pts: PackedVector2Array, c: Vector3, r: Vector3, off: float, col: Color) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var idx := Geometry2D.triangulate_polygon(pts)
		const N := 6    # 세모를 잘게 나눠 몸의 둥근 면을 따라가요
		for t in range(0, idx.size(), 3):
			var a := pts[idx[t]]
			var b := pts[idx[t + 1]]
			var d := pts[idx[t + 2]]
			if (b - a).cross(d - a) > 0.0:    # 앞면이 보는 쪽을 향하게
				var sw := b
				b = d
				d = sw
			for i in N:
				for j in N - i:
					var tri := [Vector2(i, j), Vector2(i + 1, j), Vector2(i, j + 1)]
					if j < N - i - 1:
						tri.append_array([Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)])
					for q in tri:
						var p := _on_ball(a + (b - a) * (q.x / N) + (d - a) * (q.y / N), c, r)
						var n := ((p - c) / (r * r)).normalized()
						st.set_normal(n)
						st.add_vertex(p + n * off)
		Kit._add(_body, st.commit(), col, Vector3.ZERO, Vector3.ONE, 0.0, false)

	# ---- 쓰는 근육이 커진다! (2026-12-29) 부위: arm 팔, leg 다리, belly 배(가슴), head 머리. 단계 0~3
	# 몸을 다 만든 뒤 조각을 머리·몸통 묶음에 나눠 담고 묶음만 키워요. 1단계 값이 0이면 예전 모습 그대로예요.
	const M_ARM := [1.0, 1.28, 1.58, 1.95]                      # 팔 전체 크기
	const M_LIFT := [0.0, 0.3, 0.5, 0.72]                       # 다리가 자라 몸이 올라가는 높이
	const M_THIGH := [0.0, 0.25, 0.32, 0.4]                     # 허벅지 굵기
	const M_BELLY := [Vector3.ONE, Vector3(1.16, 1.05, 1.2), Vector3(1.32, 1.1, 1.38), Vector3(1.52, 1.16, 1.6)]
	const M_HEAD := [1.0, 1.2, 1.4, 1.65]
	const M_NECK := 0.98                                        # 머리가 커지는 기준 높이(목)
	var muscle := {"arm": 0, "leg": 0, "belly": 0, "head": 0}
	var _mg := {}                  # {"head", "torso", "hips": [왼, 오], "feet": [왼, 오], "legs": [[허벅지, 종아리, 발] x2]}
	var _mcur := {"arm": 0.0, "leg": 0.0, "belly": 0.0, "head": 0.0}    # 지금 보이는 단계 (부드럽게 따라가요)
	var _mpop := {"arm": 9.0, "leg": 9.0, "belly": 9.0, "head": 9.0}    # 커진 뒤 지난 시간 (출렁이는 연출)
	var _mdirty := true
	var _msh := Vector3.ZERO       # 오른쪽 어깨 원래 자리

	func _build_muscle(s: float) -> void:
		var head := Node3D.new()
		var torso := Node3D.new()
		for c in _body.get_children():
			var n := c as Node3D
			if n == null or n == _arm_l or n == _arm_r or n == _flies:
				continue
			var mi := n as MeshInstance3D
			var cy: float = (mi.transform * mi.get_aabb()).get_center().y if mi else n.position.y
			_body.remove_child(n)
			(head if cy > 0.95 * s else torso).add_child(n)
		_body.add_child(torso)
		_body.add_child(head)
		_msh = _arm_r.position
		_mg = {"head": head, "torso": torso, "hips": [], "feet": [], "legs": []}
		var skin := Color(0.98, 0.72, 0.52)
		for sx in [-1.0, 1.0]:
			var hip := Node3D.new()
			_body.add_child(hip)
			var foot := Node3D.new()    # 신발이 여기 매달려요
			hip.add_child(foot)
			_mg.hips.append(hip)
			_mg.feet.append(foot)
			_mg.legs.append([Kit.sphere(hip, 1.0, skin), Kit.sphere(hip, 1.0, skin), Kit.sphere(hip, 1.0, skin)])
		_muscle_pose()

	## 근육 단계를 알려 줘요. snap 이면 출렁임 없이 바로 그 모습으로
	func set_muscle(lv: Dictionary, snap := false) -> void:
		if _mg.is_empty():
			return
		for p in muscle:
			var v := clampi(int(lv.get(p, 0)), 0, 3)
			if v != int(muscle[p]):
				if v > int(muscle[p]) and not snap:
					_mpop[p] = 0.0
				muscle[p] = v
				_mdirty = true
			if snap and _mcur[p] != float(v):
				_mcur[p] = float(v)
				_mdirty = true
		if snap:
			_muscle_pose()

	## 머리 꼭대기가 원래보다 얼마나 높아졌는지
	func muscle_rise() -> float:
		if _mg.is_empty():
			return 0.0
		return _mlift() + (_mval(M_HEAD, "head") - 1.0) * 1.3

	func _mval(t: Array, p: String) -> Variant:
		var v := clampf(float(_mcur[p]), 0.0, 3.0)
		var i := mini(int(v), 2)
		return lerp(t[i], t[i + 1], v - i)

	func _mlift() -> float:
		return float(_mval(M_LIFT, "leg"))

	func _mwob(p: String) -> float:
		var t: float = _mpop[p]
		return 1.0 + sin(t * 16.0) * exp(-t * 4.5) * 0.28 if t < 1.2 else 1.0

	func _muscle_step(delta: float) -> void:
		for p in muscle:
			var want := float(muscle[p])
			if _mcur[p] != want:
				_mcur[p] = lerpf(_mcur[p], want, 1.0 - exp(-delta * 9.0))
				if absf(_mcur[p] - want) < 0.005:
					_mcur[p] = want
				_mdirty = true
			if _mpop[p] < 1.2:
				_mpop[p] += delta
				_mdirty = true
		if _mdirty:
			_muscle_pose()
		if int(muscle.leg) > 0:
			for i in 2:    # 다리도 걸음에 맞춰 앞뒤로 (팔과 반대로)
				(_mg.hips[i] as Node3D).rotation.x = sin(step_ph + i * PI) * 0.5 * walk

	func _muscle_pose() -> void:
		_mdirty = false
		var lift := _mlift()
		var up := Vector3(0, lift, 0)
		var bk: Vector3 = _mval(M_BELLY, "belly")
		bk = Vector3.ONE + (bk * _mwob("belly") - Vector3.ONE)
		var bc := Vector3(0, 0.3, 0)    # 배는 아래쪽을 붙들고 위·옆·앞으로 커져요
		var tt := Transform3D(Basis.from_scale(bk), up + bc - bc * bk)
		(_mg.torso as Node3D).transform = tt
		_god_form_at(tt)
		var chest := (bk.y - 1.0) * 0.6
		var hk: float = float(_mval(M_HEAD, "head")) * _mwob("head")
		var neck := Vector3(0, M_NECK, 0)
		var ht := Transform3D(Basis.from_scale(Vector3.ONE * hk), up + Vector3(0, chest, 0) + neck - neck * hk)
		(_mg.head as Node3D).transform = ht
		var ak: float = float(_mval(M_ARM, "arm")) * _mwob("arm")
		# 머리나 배가 커지면 어깨가 옆으로 밀려나서 팔이 파묻히지 않아요
		var out := _msh.x * maxf(bk.x, 1.0 + (hk - 1.0) * 0.55) + (ak - 1.0) * 0.1
		for a in [[_arm_l, -1.0], [_arm_r, 1.0]]:
			(a[0] as Node3D).position = Vector3(out * a[1], _msh.y + lift + chest, _msh.z * bk.z)
			(a[0] as Node3D).scale = Vector3.ONE * ak
		_flies.position = Vector3(0, _top + 0.4 + lift + chest + (_top - M_NECK) * (hk - 1.0), 0)
		var on: bool = _mcur.leg > 0.02
		var th: float = float(_mval(M_THIGH, "leg")) * _mwob("leg")
		var hip_y := lift + 0.12
		for i in 2:
			var sx := -1.0 if i == 0 else 1.0
			var hip: Node3D = _mg.hips[i]
			var foot: Node3D = _mg.feet[i]
			if not on:
				hip.position = Vector3.ZERO
				hip.rotation = Vector3.ZERO
				foot.position = Vector3.ZERO
			else:
				hip.position = Vector3(sx * 0.46, hip_y, 0.06)
				foot.position = Vector3(-sx * 0.6, -hip_y, -0.3)    # 신발은 원래 (0.6, 0, 0.48)에 있어요 → 발 위로
			var ls: Array = _mg.legs[i]
			for m in ls:
				(m as Node3D).visible = on
			if on:
				var k := th / 0.25
				(ls[0] as Node3D).position = Vector3(sx * 0.05 * k, -0.02 - lift * 0.12, 0.08 * k)
				(ls[0] as Node3D).scale = Vector3(1.0, 0.95 + lift * 0.45, 1.05) * th
				(ls[1] as Node3D).position = Vector3(sx * 0.03 * k, -hip_y + 0.12 + lift * 0.28, 0.02)
				(ls[1] as Node3D).scale = Vector3(0.72, 0.62 + lift * 0.5, 0.75) * th
				(ls[2] as Node3D).position = Vector3(0, -hip_y + 0.08, 0.14)
				(ls[2] as Node3D).scale = Vector3(0.2, 0.11, 0.3) * (0.85 + 0.15 * k)
		var g := _body.get_node_or_null("Gear")
		if g:
			var gh := g.get_node_or_null("GHead") as Node3D
			if gh:
				gh.transform = ht
			var gt := g.get_node_or_null("GTorso") as Node3D
			if gt:
				gt.transform = tt

	func _god_form_at(tt: Transform3D) -> void:
		if _god_form:
			_god_form.transform = tt

	## 방금 만든 옷 조각(from 번째부터)을 부위에 맞게 옮겨요
	func gear_part(g: Node3D, from: int, eid: String) -> void:
		if _mg.is_empty() or not (eid.begins_with("hat_") or eid.begins_with("shoe_")):
			return
		var list: Array = []
		for i in range(from, g.get_child_count()):
			list.append(g.get_child(i))
		var made: Array = get_meta("glove_nodes", [])
		var gh := g.get_node_or_null("GHead") as Node3D
		if gh == null and eid.begins_with("hat_"):
			gh = Node3D.new()
			gh.name = "GHead"
			g.add_child(gh)
		for c in list:
			var n := c as Node3D
			g.remove_child(n)
			if eid.begins_with("hat_"):
				gh.add_child(n)
			else:
				(_mg.feet[0 if n.position.x < 0.0 else 1] as Node3D).add_child(n)
				made.append(n)    # 옷을 갈아입을 때 장갑처럼 같이 치워져요
		set_meta("glove_nodes", made)
		_mdirty = true

	func gear_on_muscle(g: Node3D) -> void:
		if _mg.is_empty():
			return
		var t := Node3D.new()
		t.name = "GTorso"
		for c in g.get_children():
			if c.name != &"GHead":
				g.remove_child(c)
				t.add_child(c)
		g.add_child(t)
		_muscle_pose()

	## (똥연 각성은 아래 _build_god_form 안에)
	## 각성 모습: 꼬마 = 새싹이 활짝 핀 꽃 왕똥(초록 잎·알통, 왕관·망토는 왕자 것이라 안 씀), 설사 = 소용돌이 물보라와 불꽃 눈썹, 방귀 = 초록 핵 구름이 빙글빙글,
	## 얼음 = 빛나는 얼음 결정 왕관과 눈꽃, 돌 = 용암이 갈라져 빛나는 거인 주먹
	func _build_god_form(s: float, top: float, face_y: float) -> void:
		_god_form = Node3D.new()
		_body.add_child(_god_form)
		_orbit = Node3D.new()
		_god_form.add_child(_orbit)
		match id:
			"kid":
				# 2026-12-01 주인님: "꼬마똥 각성이 왕똥인데 똥왕자랑 겹치는 것 같아"
				# 왕관·빨간 망토·금빛은 똥 왕자 것이라 빼요. 왕똥은 머리 새싹이 활짝 핀 큰 꽃이 되고,
				# 초록 잎사귀가 빙글빙글 도는 '새싹 거인'이에요. 몸은 갈색 그대로 반짝반짝.
				_god_col = Color(0.45, 0.95, 0.4)
				var bloom := Node3D.new()
				bloom.position = Vector3(0, top, 0)
				_god_form.add_child(bloom)
				Kit.cylinder(bloom, 0.05, 0.06, 0.42, Color(0.28, 0.62, 0.22), Vector3(0, 0.2, 0))
				# 줄기 옆 커다란 잎 두 장
				for sx in [-1.0, 1.0]:
					var leaf := Kit.sphere(bloom, 0.2, Color(0.38, 0.78, 0.28), Vector3(sx * 0.24, 0.24, 0.02), Vector3(1.6, 0.42, 0.9))
					leaf.rotation.z = sx * 0.5
					Kit.box(leaf, Vector3(0.24, 0.02, 0.02), Color(0.25, 0.55, 0.2), Vector3(0, 0.12, 0), 0.0, false)
				# 꽃: 분홍 꽃잎 여섯 장 + 노란 웃는 얼굴 가운데
				var flower := Node3D.new()
				flower.position = Vector3(0, 0.5, 0.06)
				flower.rotation.x = 0.35
				flower.scale = Vector3.ONE * 1.3
				bloom.add_child(flower)
				for k in 6:
					var a := TAU * k / 6.0
					var pet := Kit.sphere(flower, 0.14, Color(1, 0.42, 0.62), Vector3(cos(a) * 0.19, sin(a) * 0.19, 0), Vector3(1.0, 0.75, 0.38))
					pet.rotation.z = a
				Kit.sphere(flower, 0.13, Color(1, 0.86, 0.3), Vector3(0, 0, 0.05), Vector3(1, 1, 0.55), 0.4)
				Kit.sphere(flower, 0.022, Kit.INK, Vector3(-0.045, 0.025, 0.12), Vector3.ONE, 0.0, false)
				Kit.sphere(flower, 0.022, Kit.INK, Vector3(0.045, 0.025, 0.12), Vector3.ONE, 0.0, false)
				for sx in [-1.0, 1.0]:
					Kit.box(flower, Vector3(0.045, 0.016, 0.02), Kit.INK, Vector3(sx * 0.02, -0.045, 0.12), 0.0, false).rotation.z = sx * 0.5
				# 불끈! 양팔을 번쩍 들어 알통 자랑
				for sx in [-1.0, 1.0]:
					var sh := Vector3(sx * 0.5 * s, 0.72 * s, 0.1)
					var el := Vector3(sx * 0.86 * s, 0.86 * s, 0.14)
					var fi := Vector3(sx * 0.84 * s, 1.24 * s, 0.16)
					var up := Kit.cylinder(_god_form, 0.11, 0.11, 1.0, _col, Vector3.ZERO)
					Kit.stretch_between(up, sh, el)
					Kit.sphere(_god_form, 0.15, _col.lightened(0.08), (sh + el) * 0.5 + Vector3(0, 0.07, 0.03), Vector3(1.1, 0.95, 1))
					var lo := Kit.cylinder(_god_form, 0.09, 0.1, 1.0, _col, Vector3.ZERO)
					Kit.stretch_between(lo, el, fi)
					Kit.sphere(_god_form, 0.14, _col, fi, Vector3.ONE)
				# 빙글빙글 도는 초록 잎사귀와 분홍 꽃잎
				for k in 8:
					var a := TAU * k / 8.0
					var col := Color(0.4, 0.85, 0.25) if k % 2 == 0 else Color(1, 0.45, 0.65)
					var o := Kit.sphere(_orbit, 0.1, col, Vector3(cos(a) * 1.05, 0.75 + (k % 2) * 0.25, sin(a) * 1.05), Vector3(1.5, 0.35, 0.8), 0.6)
					o.rotation.y = -a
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
			"ddonggun":
				# 슈퍼 똥건: 빨갛게 달아오른 근육, 불꽃 똥파리 셋이 빙글빙글
				_god_col = Color(1, 0.5, 0.15)
				for k in 3:
					var a := TAU * k / 3.0
					var fl := Kit.sphere(_orbit, 0.14, Color(1, 0.55, 0.1), Vector3(cos(a) * 1.0, top * 0.8, sin(a) * 1.0), Vector3(1, 0.8, 1.3), 1.8, false)
					Kit.spike(fl, 0.06, 0.25, Color(1, 0.85, 0.2), Vector3(0, 0.1, -0.15), Vector3(0, 0.4, -1))
				for sx in [-1.0, 1.0]:
					Kit.sphere(_god_form, 0.2, Color(1, 0.45, 0.2), Vector3(sx * 1.0 * s, 1.2 * s, 0.2), Vector3.ONE, 1.5, false)
			"ddongyeon":
				# 외계 대폭발: 분홍빛으로 달아오르고, 작은 UFO 셋이 둘레를 빙글빙글, 빛나는 별
				_god_col = Color(1, 0.4, 0.9)
				for k in 3:
					var a := TAU * k / 3.0
					var ufo := Node3D.new()
					ufo.position = Vector3(cos(a) * 1.15, top * 0.75, sin(a) * 1.15)
					_orbit.add_child(ufo)
					Kit.sphere(ufo, 0.24, Color(0.8, 0.82, 0.9), Vector3.ZERO, Vector3(1.4, 0.35, 1.4), 0.6, false)
					Kit.sphere(ufo, 0.13, Color(1, 0.5, 0.95), Vector3(0, 0.08, 0), Vector3.ONE, 1.8, false)
				for k in 5:
					var a3 := TAU * k / 5.0 + 0.3
					Kit.sphere(_god_form, 0.09, Color(1, 0.9, 0.5), Vector3(cos(a3) * 0.9, top * 0.55 + sin(a3 * 2.0) * 0.3, sin(a3) * 0.9), Vector3.ONE, 2.0, false)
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
		if _flies:
			_flies.rotation.y += delta * 3.0
		if not _mg.is_empty():
			_muscle_step(delta)
		_t += delta
		for sd in _sdrops:
			# 맺히기(커짐) → 아래로 주르륵(길어짐) → 사라짐, 방울마다 시간차
			var u := fposmod(_t * 0.8 + float(sd.ph), 1.0)
			var dn := sd.n as Node3D
			var grow := clampf(u / 0.25, 0.0, 1.0)
			var fall := clampf((u - 0.25) / 0.75, 0.0, 1.0)
			dn.position = sd.p + Vector3(0, -0.55 * fall * fall, 0.05 * fall)
			var k := grow * (1.0 - fall * fall)
			dn.scale = Vector3(0.8, 1.35 + fall * 0.5, 0.8) * maxf(k, 0.01)
		if _arm_r:
			var ar := Vector3.ZERO
			var al := Vector3.ZERO
			match _act:
				"headbutt":    # 팔은 몸 옆으로 쭉 내려 힘주고, 쾅 순간 주먹을 꽉
					ar = Vector3(0.0, 0.0, -0.25)
					al = Vector3(0.0, 0.0, 0.25)
				"tackle":    # 앞 어깨는 접어 내밀고, 뒷팔은 뒤로 젖혀 달려요
					ar = Vector3(-0.9, 0.0, -0.1)
					al = Vector3(0.9, 0.0, 0.2)
				"pushup":    # 두 팔을 앞으로 뻗어 땅을 짚어요
					ar = Vector3(-PI + 0.25, 0.0, -0.15)
					al = Vector3(-PI + 0.25, 0.0, 0.15)
				_:
					# 서 있을 땐 오른팔 알통을 올렸다 내렸다, 걸을 땐 두 팔을 걸음에 맞춰 앞뒤로 힘차게
					var pump := sin(step_ph) * 0.75
					ar = Vector3(0.0, 0.0, -0.55 + 0.55 * sin(_t * 2.4)).lerp(Vector3(pump, 0.0, -0.2), walk)
					al = Vector3(0.0, 0.0, 0.1 + sin(_t * 2.4 + 1.5) * 0.12).lerp(Vector3(-pump, 0.0, 0.2), walk)
					if punch != 0.0:    # 똥파리 헛스윙: 뒤로 당겼다가 으랏차! 앞으로
						ar = ar.lerp(Vector3(-0.7, 0.0, -0.5) if punch < 0.0 else Vector3(1.35, 0.0, -0.1), absf(punch))
			var ak := 1.0 - exp(-delta * 28.0)    # 자세가 바뀔 때 팔이 순간 이동하지 않게
			_arm_r.rotation = _arm_r.rotation.lerp(ar, ak)
			_arm_l.rotation = _arm_l.rotation.lerp(al, ak)
		if _vee:
			# 브이 팔은 평소엔 내려 두고, 걸을 땐 앞뒤로 흔들고, 대기 연출 때만 번쩍 들어요
			var up := clampf(vee_up, 0.0, 1.0)
			var gait := sin(step_ph) * 0.55 * walk
			_vee.rotation.z = lerpf(-2.09 + sin(_t * 2.0) * 0.04, sin(_t * 5.0) * 0.1, up)
			_vee.rotation.x = lerpf(gait, 0.0, up)
			_vee_fg.visible = up > 0.5
		for li in _legs.size():
			var ph := sin(step_ph + li * PI)
			_legs[li].rotation.x = ph * 0.7 * walk
			_legs[li].position.y = float(_legs[li].get_meta("y0")) + maxf(ph, 0.0) * 0.05 * walk
		if _sarm:
			var gait2 := -sin(step_ph) * 0.55 * walk
			var rx := gait2
			var ry := 0.0
			var rz := 0.0
			var sa := Vector3(0.0, 0.0, SABER_TILT)
			if swing_t >= 0.0:
				swing_t += delta
				var u := swing_t / SWING_LEN
				if u >= 1.0:
					swing_t = -1.0
				else:
					# 준비(0~0.3): 팔을 머리 위로 / 휘두름(0.3~0.5): 어깨에서 대각선으로 크게 쓱 / 마무리(0.5~1): 천천히 원래대로
					var ax := 0.0
					var ay := 0.0
					var az := 0.0
					var bl := 0.0
					if u < 0.3:
						var q := smoothstep(0.0, 0.3, u)
						ax = lerpf(0.0, -2.6, q)
						ay = lerpf(0.0, 0.6, q)
						az = lerpf(0.0, -0.5, q)
						bl = q
					elif u < 0.5:
						var q2 := smoothstep(0.3, 0.5, u)
						q2 = q2 * q2
						ax = lerpf(-2.6, -0.2, q2)
						ay = lerpf(0.6, -0.9, q2)
						az = lerpf(-0.5, 0.6, q2)
						bl = 1.0
					else:
						var q3 := smoothstep(0.5, 1.0, u)
						ax = lerpf(-0.2, 0.0, q3)
						ay = lerpf(-0.9, 0.0, q3)
						az = lerpf(0.6, 0.0, q3)
						bl = 1.0 - q3
					rx = ax
					ry = ay
					rz = az
					# 칼날은 팔 방향으로 곧게 뻗어 베요
					sa = Vector3(lerpf(0.0, -1.0, bl), 0.0, lerpf(SABER_TILT, -0.25, bl))
			_sarm.rotation = Vector3(rx, ry, rz)
			_saber.rotation = sa + Vector3(saber_spin, 0, 0)
		var wk: Array = WALK.get(id, WALK.kid)
		step_ph += delta * float(wk[0])
		var idle := 1.0 - walk    # 걸을 땐 대기 동작이 빠지고 걷는 동작이 들어와요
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
					sq = lerpf(0.12, -0.06, smoothstep(0.05, 0.5, j))    # 땅에 닿을 때 납작, 뜰 때 길쭉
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
					var ct := fmod(_t, 2.0)
					var cold := smoothstep(0.0, 0.15, ct) * (1.0 - smoothstep(1.15, 1.35, ct))
					px = sin(_t * 45.0) * 0.035 * cold
					wz = sin(_t * 1.5) * 0.14 + sin(_t * 40.0) * 0.05 * cold
					sq = 0.05 * cold
				"ddongyeon":
					# 똥연: 우주 사람답게 둥실둥실 떠서 흔들
					py = 0.08 + sin(_t * 2.6) * 0.07
					wz = sin(_t * 1.7) * 0.1
				"ddonggun":
					# 똥건: 알통에 힘을 줄 때마다 가슴을 쭉 펴고 몸을 그쪽으로 실어요
					var fx := sin(_t * 2.4)
					sq = -0.06 * fx
					wz = -0.09 * fx
					wx = -0.08 * maxf(fx, 0.0)
					py = 0.04 * maxf(fx, 0.0)
				"rock":
					# 우직돌: 쿵 쿵 무겁게 좌우로 몸을 실어요
					var st := sin(_t * 1.8)
					wz = st * 0.2
					py = maxf(0.0, absf(st) - 0.7) * 0.4
					sq = 0.1 * (1.0 - smoothstep(0.05, 0.4, absf(st)))
					wy = sin(_t * 0.9) * 0.3
		elif god and pose == 0:    # 각성: 힘이 넘쳐 들썩들썩
			py = absf(sin(_t * 4.0)) * 0.08
		wz *= idle
		wy *= idle
		wx *= idle
		px *= idle
		py *= idle
		sq *= idle
		# 걷기: 한 발마다 통, 발을 바꿀 때마다 좌우로 뒤뚱, 땅에 닿으면 꾹
		var up_k := absf(sin(step_ph))
		py += up_k * float(wk[1]) * walk
		wz += cos(step_ph) * float(wk[2]) * walk
		wx += float(wk[3]) * walk
		sq += (1.0 - smoothstep(0.0, 0.55, up_k)) * float(wk[4]) * walk - up_k * 0.04 * walk
		if pose == 1:
			wx = -0.25
		elif pose == 4:
			wx = 0.35
		var fk := 1.0 - exp(-delta * 22.0)
		_rot = _rot.lerp(Vector3(wx, wy, wz), fk)
		_side = lerpf(_side, px, fk)
		_body.rotation = _rot
		_body.position = Vector3(_side, py, 0)
		_body.scale = Vector3(1.0 + sq * 0.6, 1.0 - sq, 1.0 + sq * 0.6)
		visible = blink <= 0.0 or int(_t * 16.0) % 2 == 0
		_glow.visible = god
		_god_form.visible = god
		if _sprout:
			_sprout.visible = not god    # 각성하면 새싹이 큰 꽃으로 피어요
		if god != _was_god:
			_was_god = god
			var mix := 0.55
			if id == "rock":
				mix = 0.25
			elif id == "kid":
				mix = 0.0    # 왕똥은 금빛 대신 갈색 그대로 (금빛은 똥 왕자 각성)
			var tint: Color = _col.lerp(_god_col, mix) if god else _col
			if god and id == "kid":
				tint = _col.darkened(0.22)    # 진한 초콜릿 갈색으로 묵직하게
			for m in _tiers:
				m.material_override = Kit.mat(tint, (0.0 if id == "kid" else 0.5) if god else 0.0)
		if god:
			var big := 1.0 + muscle_rise() * 0.4    # 똥건: 몸이 커진 만큼 빛도 크게
			_glow.scale = Vector3.ONE * (1.0 + sin(_t * 6.0) * 0.08) * big
			_glow.position.y = 0.8 * big
			_orbit.rotation.y = _t * (6.0 if id == "runny" else 2.5)


## ------------------------------------------------------------------ 웃긴 몸짓 (2026-11-29 사용자 아이디어)
## 캐릭터 밑에 붙어서, 캐릭터가 몸을 움직인 다음에 그 위에 몸짓을 덧입혀요.
## - 가만히 서 있으면 가끔: 꼬마=새싹 프로펠러 붕~ 엉덩방아, 설사=발 동동 식은땀, 방귀=슬쩍 뿡! 부끄,
##   얼음=이 딱딱딱 에취! 고드름, 돌=끄응~ 자갈 딱! 휴~, 왕자=망토 펄럭 검 번쩍 → 왕관이 눈을 가려 허우적
## - 움직일 때: 설사=스케이트처럼 미끄러지며 노란 물자국, 돌=쿵쿵 걷다가 멈추면 데굴
## - 맞을 때(hurt): 설사=뿌지직! 로켓처럼 뒤로 튕김, 얼음=사각사각 팥빙수처럼 납작
## - 각성(awaken): 꼬마=꼬르륵~ 풍선처럼 부풀어 왕똥, 방귀=얼굴 빨개지며 참다가 펑(fog 신호), 얼음=눈이 펑펑, 왕자=후광과 "아~"
## 말풍선 글자와 소리는 said/sfx 신호로 알려요. 서바이버 화면은 그걸 받아 만화 글자·효과음으로 보여 주고,
## 캐릭터 고르기 화면처럼 받는 곳이 없으면(speak_3d) 머리 위에 작은 3D 글자로 보여 줘요.
class Gag extends Node3D:
	signal said(word: String, col: Color, big: bool)
	signal sfx(sfx_name: String, pitch: float, db: float)
	signal stomp                 # 돌 똥 쿵 걸음 (화면을 살짝 흔들어요)
	signal fog                   # 방귀 똥 각성: 참았던 방귀가 펑!

	var id := "kid"
	var moving := false          # 서바이버 화면이 매 프레임 알려 줘요
	var speak_3d := true
	var host: Node3D
	var body: Node3D
	var _t := 0.0
	var _act := ""
	var _act_t := 0.0
	var _act_len := 1.0
	var _marks := {}
	var _next := 0.0
	var _move_t := 0.0
	var _trail_t := 0.0
	var _drip_t := 0.0
	var _snow_t := 0.0
	var _hurt_cd := 0.0
	var _fx: Array = []          # {node, life, max, v, kind, s}
	var _saved_mats: Array = []
	var _hand: Node3D
	var _blush: Array[Node3D] = []
	var _icicle: Node3D
	var _icicle_left := 0.0
	var _bowl: Node3D
	var _cape: Node3D
	var _halo: MeshInstance3D
	var _alt := false            # 대기 몸짓 둘째 판 (방귀 똥·얼음 똥)
	var _crown_y := 1.78
	var _arm_y := 1.0
	# 동작이 바뀌는 순간 몸이 순간 이동하지 않게: 직전에 보이던 자세와의 차이를 짧게 녹여 없애요 (2026-12-23)
	var _base := Transform3D.IDENTITY    # 이번 프레임의 대기·걷기 자세
	var _seen := Transform3D.IDENTITY    # 직전 프레임에 화면에 보인 자세
	var _has_seen := false
	var _act_n := 0
	var _blend_n := 0
	var _blend_t := 1.0
	var _blend_len := 0.2
	var _off_p := Vector3.ZERO
	var _off_q := Quaternion.IDENTITY
	var _off_s := Vector3.ZERO
	var _last_step := 0

	const IDLE_LEN := {"kid": 2.2, "runny": 1.8, "gassy": 2.4, "icy": 2.6, "rock": 2.6, "prince": 3.0, "ddonggun": 2.4, "ddongyeon": 2.6}

	func _ready() -> void:
		_next = randf_range(1.2, 3.5)

	func _is_god() -> bool:
		return host != null and bool(host.get("god"))

	func _s() -> float:
		return float(host.get("_s")) if host.get("_s") != null else 1.0

	func _face() -> float:
		return float(host.get("_face_y")) if host.get("_face_y") != null else 1.04

	# --------------------------------------------------------------- 밖에서 부르는 곳

	func hurt() -> void:
		if _hurt_cd > 0.0 or body == null or _act == "lose":
			return
		_hurt_cd = 1.2
		_start("hurt", 0.6)
		match id:
			"runny":
				_say("뿌지직!", Color(0.95, 0.7, 0.25), true)
				_sfx("fart", 1.7, -6.0)
				for i in 5:
					_blob(Vector3(randf_range(-0.2, 0.2), 0.4, 0.5), Color(0.72, 0.5, 0.16), Vector3(randf_range(-1, 1), randf_range(1, 2.5), randf_range(1.5, 3.0)), 0.12, 0.5)
			"icy":
				_say("사각사각!", Color(0.75, 0.95, 1.0), true)
				_sfx("crunch", 1.0, -4.0)
				for i in 8:
					_blob(Vector3(0, 0.5, 0), Color(0.92, 0.98, 1.0), Vector3(randf_range(-2, 2), randf_range(1.5, 3.0), randf_range(-2, 2)), 0.08, 0.5)
			"gassy":
				_puff(Vector3(0, 0.35, -0.5), 3)
			"prince":
				pass

	## 쓰러질 때 (영웅마다 우스운 쓰러짐 + 한마디). 결과 창이 뜨기 전 잠깐 보여요
	func lose() -> void:
		if body == null or not Gags.on():
			return
		_start("lose", 99.0)
		_say(Gags.death_line(id), Color(1, 0.85, 0.6), true)
		_sfx("hurt", 0.8, -6.0)
		if id == "gassy":
			_sfx("fart", 0.8, -6.0)
		if id == "icy":
			_show_bowl(true)
			for i in 10:
				_blob(Vector3(0, 0.6, 0), Color(0.92, 0.98, 1.0), Vector3(randf_range(-2.5, 2.5), randf_range(1.5, 3.5), randf_range(-2.5, 2.5)), 0.08, 0.6)
		if id == "ddongyeon":
			_sfx("laser", 0.7, -8.0)

	## 레벨업 카드 고를 때 한마디 (작게 폴짝)
	func cheer() -> void:
		if body == null or not Gags.on() or _act == "lose":
			return
		_say(Gags.level_line(id), Color(1, 0.95, 0.55), false)
		_sfx("power", 1.5, -14.0)
		_start("hop", 0.5)

	## 전설 옷 상자가 터져서 깜짝!
	func surprise() -> void:
		if body == null or not Gags.on() or _act == "lose":
			return
		_say(Gags.pick(Gags.SURPRISE_LINES), Color(1, 0.9, 0.4), true)
		_sfx("jump", 1.7, -10.0)
		_start("hop", 0.6)

	func awaken() -> void:
		if body == null or _act == "lose":
			return
		_start("awaken", 1.2)
		match id:
			"kid":
				_say("꼬르륵~", Color(1, 0.85, 0.5), false)
				_sfx("gurgle", 1.0, -2.0)
			"gassy":
				_say("흐으읍...!", Color(1, 0.45, 0.4), false)
				_tint(Color(0.95, 0.25, 0.2))
			"icy":
				_say("펑펑 눈이다!", Color(0.8, 0.95, 1.0), false)
			"prince":
				_say("아~~", Color(1, 0.9, 0.4), true)
				_sfx("chorus", 1.0, -2.0)
			"ddongyeon":
				_say("외계 파워!", Color(1, 0.55, 0.95), true)
				_sfx("laser", 0.9, -4.0)

	# --------------------------------------------------------------- 매 프레임

	func _process(delta: float) -> void:
		_t += delta
		_hurt_cd -= delta
		if host == null:
			host = get_parent()
		if body == null:
			body = host.get("_body")
			if body == null:
				return
			if id == "prince":
				_build_prince()
		_base = body.transform
		host.set("walk", move_toward(float(host.get("walk")), 1.0 if moving else 0.0, delta * 6.0))
		if moving:
			_move_t += delta
			if _act == "idle" or _act == "roll":
				_end()
			if _act == "":
				_while_moving(delta)
		else:
			if _move_t > 0.7 and id == "rock" and _act == "" and not _is_god():
				_start("roll", 0.75)
				_say("데굴!", Color(0.85, 0.8, 0.75), false)
			_move_t = 0.0
			if _act == "" and not _is_god() and Gags.on():
				_next -= delta
				if _next <= 0.0:
					_next = randf_range(3.5, 6.0)
					_alt = (id == "gassy" or id == "icy") and randf() < 0.5    # 방귀 똥은 방귀로 붕, 얼음 똥은 미끄덩 (다른 대기 몸짓)
					_start("idle", IDLE_LEN.get(id, 2.0))
		if _act != "":
			_act_t += delta
			var k := _act_t / _act_len
			if k >= 1.0:
				_end()
			else:
				match _act:
					"idle":
						_idle(k, delta)
					"hurt":
						_hurt_anim(k)
					"lose":
						_lose_anim(_act_t)
					"hop":
						body.position.y = sin(k * PI) * 0.45
						body.scale = Vector3(1.0 - sin(k * PI) * 0.08, 1.0 + sin(k * PI) * 0.12, 1.0 - sin(k * PI) * 0.08)
					"awaken":
						_awaken_anim(k)
					"roll":
						var hc := 0.75 * _s()
						var ang := k * TAU
						body.rotation.x = ang
						body.position = Vector3(0, hc, sin(k * PI) * 0.5) - Basis(Vector3.RIGHT, ang) * Vector3(0, hc, 0)
		_smooth(delta)
		if _icicle:
			_icicle_left -= delta
			_icicle.visible = _icicle_left > 0.0
			_icicle.rotation.z = sin(_t * 5.0) * 0.35
		if _halo:
			_halo.visible = _is_god()
			_halo.rotation.y = _t * 2.0
		if _is_god() and id == "icy":
			_snow(delta)
		_step(delta)

	func _smooth(delta: float) -> void:
		var p := body.position
		var q := body.basis.get_rotation_quaternion()
		var sc := body.scale
		if _has_seen and _blend_n != _act_n:
			_blend_t = 0.0
			_blend_len = 0.12 if _act == "hurt" else 0.22
			_off_p = _seen.origin - p
			_off_q = _seen.basis.get_rotation_quaternion() * q.inverse()
			_off_s = _seen.basis.get_scale() - sc
		_blend_n = _act_n
		if _blend_t < 1.0:
			_blend_t = minf(_blend_t + delta / _blend_len, 1.0)
			var w := 1.0 - smoothstep(0.0, 1.0, _blend_t)
			body.basis = Basis(Quaternion.IDENTITY.slerp(_off_q, w) * q).scaled_local(sc + _off_s * w)
			body.position = p + _off_p * w
		_seen = body.transform
		_has_seen = true

	func _start(act: String, length: float) -> void:
		if _act != "":
			_end()
		_act = act
		_act_n += 1
		_act_t = 0.0
		_act_len = length
		_marks.clear()

	func _end() -> void:
		_act = ""
		_act_n += 1
		_untint()
		if id == "ddonggun":
			host.set("punch", 0.0)
		if body:
			body.transform = _base    # 대기·걷기 자세로 (0으로 되돌리면 한 번 튀어요)
		if _hand:
			_hand.visible = false
		for b in _blush:
			b.visible = false
		if _bowl:
			_bowl.visible = false
		if id == "ddongyeon" and host:
			host.set("saber_spin", 0.0)
			host.set("vee_up", 0.0)
		if id == "prince" and body:
			var crown: Node3D = host.get("_crown")
			if crown:
				crown.position.y = _crown_y
				crown.scale = Vector3.ONE
				_sync_hats(crown)
			var arm: Node3D = host.get("_sword_arm")
			if arm:
				arm.position.y = _arm_y

	## k 가 처음 at 을 넘는 순간 한 번만 true
	func _at(key: String, k: float, at: float) -> bool:
		if k >= at and not _marks.has(key):
			_marks[key] = true
			return true
		return false

	# --------------------------------------------------------------- 가만히 있을 때 몸짓

	func _idle(k: float, delta: float) -> void:
		if _alt and id == "gassy":
			# 엉덩이에서 뿌웅~ 로켓처럼 붕 떠올랐다가 → 살랑살랑 내려와 → 사뿐
			var up := sin(clampf(k / 0.8, 0.0, 1.0) * PI)
			body.position.y = up * 0.85
			body.rotation.z = sin(_t * 9.0) * 0.12 * up
			body.scale = Vector3(1.0, 1.0 + 0.08 * up, 1.0)
			if _at("go", k, 0.02):
				_say("뿌우웅~ 붕!", Color(0.7, 1.0, 0.4), true)
				_sfx("fart", 0.9, -6.0)
			if k < 0.5:
				_trail_t -= delta
				if _trail_t <= 0.0:
					_trail_t = 0.1
					_puff(Vector3(0, 0.2, -0.55), 1)
			if _at("fall", k, 0.82):
				_say("어? 내려간다~", Color(0.85, 1.0, 0.7), false)
			return
		if _alt and id == "icy":
			# 얼음 바닥을 만난 듯 쭈욱 미끄러졌다가 → 벌러덩 → 벌떡
			var sl := sin(clampf(k / 0.7, 0.0, 1.0) * PI)
			body.position.x = (smoothstep(0.0, 0.6, k) - smoothstep(0.7, 1.0, k)) * 0.9
			body.rotation.z = -sl * 0.45
			body.rotation.x = -sl * 0.25
			if _at("go", k, 0.02):
				_say("어어어? 미끄덩~", Color(0.75, 0.95, 1.0), false)
				_sfx("jump", 1.6, -12.0)
			if _at("flop", k, 0.62):
				_say("쿠당!", Color(0.85, 0.97, 1.0), true)
				_sfx("hit", 0.9, -8.0)
				for i in 5:
					_blob(Vector3(0, 0.2, 0), Color(0.92, 0.98, 1.0), Vector3(randf_range(-1.5, 1.5), randf_range(1, 2), randf_range(-1, 1)), 0.07, 0.4)
			return
		match id:
			"kid":
				# 새싹이 프로펠러처럼 빙글빙글 → 붕 떴다가 → 쿵 엉덩방아
				var sp: Node3D = host.get("_sprout")
				if sp and k < 0.72:
					sp.rotation.y += delta * lerpf(6.0, 40.0, minf(k / 0.25, 1.0))
				if _at("go", k, 0.02):
					_say("붕붕붕~", Color(0.6, 1.0, 0.5), false)
					_sfx("jump", 1.4, -14.0)
				var y := 0.0
				if k < 0.5:
					y = smoothstep(0.1, 0.5, k) * 0.7
				elif k < 0.66:
					y = 0.7 + sin(_t * 9.0) * 0.05
				elif k < 0.74:
					y = 0.7 * (1.0 - (k - 0.66) / 0.08)
				body.position.y = y
				if k >= 0.74:
					var q := clampf((k - 0.74) / 0.26, 0.0, 1.0)
					var sq := sin(q * PI) * (1.0 - q * 0.5)
					body.scale = Vector3(1.0 + sq * 0.35, 1.0 - sq * 0.4, 1.0 + sq * 0.35)
					body.rotation.x = -0.35 * smoothstep(0.0, 0.2, q) * (1.0 - q)
				if _at("land", k, 0.74):
					_say("쿵! 아야~", Color(1, 0.8, 0.5), false)
					_sfx("hit", 0.7, -9.0)
					_puff(Vector3(0, 0.1, 0), 3, Color(0.75, 0.65, 0.5))
			"runny":
				# 발을 동동 구르며 식은땀 뻘뻘
				body.position.y = absf(sin(_t * 38.0)) * 0.07
				body.rotation.z = sin(_t * 19.0) * 0.08
				if _at("go", k, 0.02):
					_say("급해 급해!", Color(1, 0.85, 0.3), false)
				_drip_t -= delta
				if _drip_t <= 0.0:
					_drip_t = 0.14
					_sweat()
			"gassy":
				# 눈치 보며 엉덩이 슬쩍 → 뿡! → 코 막고 부끄
				body.rotation.y = sin(_t * 7.0) * 0.35 * (1.0 - smoothstep(0.2, 0.3, k))
				body.rotation.z = lerpf(smoothstep(0.0, 0.25, k) * 0.3, sin(_t * 16.0) * 0.06, smoothstep(0.36, 0.48, k))
				if _at("pong", k, 0.3):
					_say("뿡!", Color(0.7, 1.0, 0.4), true)
					_sfx("fart", 1.25, -6.0)
					_puff(Vector3(0, 0.3, -0.55), 4)
				if _at("shy", k, 0.4):
					_say("부끄부끄...", Color(1, 0.6, 0.7), false)
					_show_shy()
			"icy":
				# 이를 딱딱딱 덜덜 → 에... 에... 에취! → 코끝에 고드름 대롱대롱
				if k < 0.42:
					body.position.x = sin(_t * 70.0) * 0.03
					body.rotation.z = sin(_t * 55.0) * 0.04
					for i in 4:
						if _at("c%d" % i, k, 0.03 + i * 0.09):
							_sfx("click", 1.8, -13.0)
					if _at("go", k, 0.02):
						_say("딱딱딱", Color(0.75, 0.9, 1.0), false)
				elif k < 0.55:
					body.rotation.x = -0.3 * smoothstep(0.42, 0.55, k)
					body.scale = Vector3(1, 1.0 + 0.1 * smoothstep(0.42, 0.55, k), 1)
					if _at("eh", k, 0.43):
						_say("에... 에...", Color(0.75, 0.9, 1.0), false)
				else:
					var q := clampf((k - 0.55) / 0.2, 0.0, 1.0)
					body.rotation.x = lerpf(-0.3, 0.45, smoothstep(0.0, 0.25, q)) * (1.0 - smoothstep(0.35, 1.0, q))    # 뒤로 젖혔다가 앞으로 홱!
					body.scale = Vector3(1, 1.0 + 0.1 * (1.0 - smoothstep(0.0, 0.25, q)), 1)
				if _at("sneeze", k, 0.55):
					_say("에취!", Color(0.85, 0.97, 1.0), true)
					_sfx("sneeze", 1.0, -4.0)
					for i in 6:
						_blob(Vector3(0, _face() - 0.1, 0.6), Color(0.95, 0.98, 1.0), Vector3(randf_range(-0.8, 0.8), randf_range(0, 1), randf_range(2, 3.5)), 0.09, 0.45)
					_show_icicle()
			"ddongyeon":
				# 광선검을 빙글빙글 돌려 보다가 → 딱! 브이~ (검이 실제로 한 바퀴씩 돌아요)
				if _at("go", k, 0.02):
					_say("휘잉~ 휘잉~", Color(1, 0.55, 0.95), false)
					_sfx("laser", 1.5, -12.0)
				if k < 0.6:
					host.set("saber_spin", smoothstep(0.0, 0.6, k) * TAU * 3.0)
				host.set("vee_up", smoothstep(0.6, 0.72, k) * (1.0 - smoothstep(0.92, 1.0, k)))
				if _at("v", k, 0.62):
					_say("브이!", Color(1, 0.9, 0.4), true)
					_sfx("jump", 1.5, -12.0)
				if k >= 0.62:
					body.rotation.z = sin((k - 0.62) * 30.0) * 0.1
			"rock":
				# 온몸에 힘 꽉 끄응~ → 딱! 자갈 하나 → 휴~
				if k < 0.55:
					var p := smoothstep(0.0, 0.15, k)
					body.scale = Vector3(1.0 + 0.08 * p, 1.0 - 0.1 * p, 1.0 + 0.08 * p)
					body.position.x = sin(_t * 60.0) * 0.025 * p
					if _at("go", k, 0.02):
						_say("끄으응~", Color(1, 0.5, 0.4), false)
						_tint(Color(0.85, 0.3, 0.25))
				else:
					var q := clampf((k - 0.55) / 0.45, 0.0, 1.0)
					body.scale = Vector3(1.0 - sin(q * PI) * 0.05, 1.0 + sin(q * PI) * 0.1, 1.0 - sin(q * PI) * 0.05)
					body.rotation.x = -0.12 * sin(q * PI)
				if _at("pop", k, 0.55):
					_untint()
					_say("딱!", Color(0.9, 0.85, 0.8), true)
					_sfx("hit", 1.6, -8.0)
					_pebble()
				if _at("phew", k, 0.68):
					_say("휴우~", Color(0.8, 0.95, 0.8), false)
			"prince":
				_prince_idle(k)
			"ddonggun":
				# 똥파리를 눈으로 쫓다 → 으랏차! 헛스윙 → 퍽! 제자리에서 핑그르르 → 어지럼
				var fl: Node3D = host.get("_flies")
				if fl:
					fl.rotation.y += delta * (4.0 if k < 0.3 else 9.0)
				var look := 1.0 - smoothstep(0.2, 0.3, k)
				# 주먹: 당기기 → 뻗기 → 뻗은 채 한 바퀴 → 내리기
				host.set("punch", -smoothstep(0.26, 0.36, k) if k < 0.38 else 1.0 - smoothstep(0.76, 0.86, k))
				if k < 0.3:
					body.rotation.y = sin(_t * 5.0) * 0.3 * look
					body.rotation.z = sin(_t * 5.0) * 0.06 * look
				elif k < 0.5:
					var p := (k - 0.3) / 0.2
					body.rotation.x = -0.25 * sin(p * PI)
					body.rotation.y = lerpf(0.0, -0.9, smoothstep(0.0, 1.0, p))
				elif k < 0.85:
					var q := (k - 0.5) / 0.35
					body.rotation.y = -0.9 - smoothstep(0.0, 1.0, q) * (TAU - 0.9)
					body.rotation.z = sin(q * PI) * 0.1
				else:
					body.rotation.y = 0.0
					body.rotation.z = sin(_t * 14.0) * 0.07 * smoothstep(0.85, 0.9, k)
				if _at("go", k, 0.02):
					_say("윙윙? 요 녀석!", Color(1, 0.85, 0.5), false)
				if _at("swing", k, 0.38):
					_say("으랏차!", Color(1, 0.6, 0.3), true)
					_sfx("hit", 0.8, -8.0)
				if _at("dizzy", k, 0.88):
					_say("어질어질~", Color(1, 0.9, 0.6), false)

	## 왕관이 내려가거나 커질 때, 왕관 위에 쓴 모자도 같이 내려가고 커져요
	func _sync_hats(crown: Node3D) -> void:
		for e in host.get_meta("hat_nodes", []):
			var n: Node3D = e.n
			if is_instance_valid(n):
				n.position.y = float(e.y) + crown.position.y - _crown_y
				n.scale = Vector3.ONE * float(e.k) * crown.scale.x

	func _prince_idle(k: float) -> void:
		var crown: Node3D = host.get("_crown")
		var arm: Node3D = host.get("_sword_arm")
		var chain: Node3D = host.get("_chain_arm")
		if _cape:
			_cape.rotation.x = 0.25 + sin(_t * 13.0) * 0.25 * (1.0 if k < 0.45 else 0.4)
		if k < 0.4:
			# 근엄하게 검을 번쩍 치켜들어요
			var p := smoothstep(0.0, 0.15, k)
			if arm:
				arm.position.y = _arm_y + 0.4 * p
				arm.rotation.z = lerpf(0.25, -0.15, p)
			if _at("go", k, 0.03):
				_say("에헴! 위대한 왕자다!", Color(1, 0.85, 0.3), false)
				_sfx("clang", 1.3, -12.0)
		elif k < 0.85:
			# 왕관이 너무 커서 눈까지 푹! 앞이 안 보여 허우적
			var p := smoothstep(0.4, 0.5, k)
			var env := p * (1.0 - smoothstep(0.76, 0.85, k))
			if crown:
				crown.position.y = lerpf(_crown_y, 1.18, p)
				crown.scale = Vector3.ONE * lerpf(1.0, 1.55, p)
				_sync_hats(crown)
			if arm:
				arm.position.y = lerpf(_arm_y + 0.4, _arm_y, p)
				arm.rotation.z = lerpf(-0.15, 0.2, p) + sin(_t * 15.0) * 0.7 * env
			if chain:
				chain.rotation.z = sin(_t * 17.0 + 1.0) * 0.8 * env
			body.rotation.z = sin(_t * 8.0) * 0.16 * env
			body.position.x = sin(_t * 4.0) * 0.12 * env
			if _at("blind", k, 0.45):
				_say("앞이 안 보여!", Color(1, 0.75, 0.5), false)
				_sfx("miss", 1.0, -10.0)
		else:
			var q := smoothstep(0.85, 1.0, k)
			if crown:
				crown.position.y = lerpf(1.18, _crown_y, q)
				crown.scale = Vector3.ONE * lerpf(1.55, 1.0, q)
				_sync_hats(crown)

	# --------------------------------------------------------------- 움직일 때

	func _while_moving(delta: float) -> void:
		match id:
			"runny":
				# 스케이트 타듯 앞으로 기울고 좌우로 쓱쓱, 노란 물자국을 남겨요
				_trail_t -= delta
				if _trail_t <= 0.0:
					_trail_t = 0.11
					_puddle_mark()
				_drip_t -= delta
				if _drip_t <= 0.0:
					_drip_t = 0.45
					_sweat()
			"rock":
				# 쿵, 쿵 무겁게 걸어요
				var st := int(floor(float(host.get("step_ph")) / PI))
				if st != _last_step:    # 발이 땅에 닿는 바로 그 순간에 쿵
					_last_step = st
					stomp.emit()
					_sfx("hit", 0.45, -18.0)
					_puff(Vector3(0, 0.05, 0), 2, Color(0.6, 0.55, 0.5))
			"ddonggun":
				# 다리 근육이 커지면 걸을 때마다 쿵쿵 (단계가 높을수록 크게)
				var lg := int(host.get("muscle").leg)
				var gst := int(floor(float(host.get("step_ph")) / PI))
				if lg > 0 and gst != _last_step:
					_puff(Vector3(-0.4 if gst % 2 else 0.4, 0.05, 0), lg, Color(0.7, 0.6, 0.48))
					_sfx("hit", 0.6 - lg * 0.05, -26.0 + lg * 3.0)
					if lg >= 2:
						stomp.emit()
				_last_step = gst
			"prince":
				if _cape:
					_cape.rotation.x = 0.55 + sin(_t * 12.0) * 0.12

	# --------------------------------------------------------------- 맞을 때 / 각성

	func _hurt_anim(k: float) -> void:
		match id:
			"runny":
				# 로켓처럼 뒤로 슝! 튕겼다가 돌아와요
				body.position.z = -sin(k * PI) * 1.3
				body.position.y = sin(k * PI) * 0.35
				body.rotation.x = -0.6 * (1.0 - k)
			"icy":
				# 팥빙수 그릇처럼 납작 → 다시 뿅
				_show_bowl(k < 0.7)
				var sq := 1.0 if k < 0.55 else 1.0 - smoothstep(0.55, 0.85, k)
				body.scale = Vector3(1.0 + sq * 0.45, 1.0 - sq * 0.62, 1.0 + sq * 0.45)
				body.position.y = sq * 0.32
			"prince":
				var crown: Node3D = host.get("_crown")
				if crown:
					crown.position.y = _crown_y + sin(k * PI) * 0.6
					crown.rotation.z = sin(k * PI * 2.0) * 0.4
			_:
				body.scale = Vector3(1.0 + sin(k * PI) * 0.15, 1.0 - sin(k * PI) * 0.15, 1.0 + sin(k * PI) * 0.15)

	## 쓰러지는 몸짓: 영웅마다 달라요. 끝 모습 그대로 누워 있어요
	func _lose_anim(t: float) -> void:
		var p := clampf(t / 0.9, 0.0, 1.0)
		var e := p * p * (3.0 - 2.0 * p)
		match id:
			"kid":
				body.rotation.x = e * 1.45    # 앞으로 엎어져 엉엉
				body.position.y = -e * 0.1
				body.position.x = sin(_t * 40.0) * 0.03 * p
			"runny":
				body.rotation.y = e * TAU * 3.0    # 핑그르르 돌며 미끄러져요
				body.rotation.x = -e * 1.2
				body.position.z = -e * 1.1
			"gassy":
				body.position.y = sin(p * PI) * 1.3    # 방귀 힘으로 붕 떴다가 풀썩
				body.rotation.x = e * TAU
				body.rotation.z = e * 1.4
			"icy":
				body.scale = Vector3(1.0 + 0.5 * e, 1.0 - 0.7 * e, 1.0 + 0.5 * e)    # 팥빙수처럼 납작
				body.position.y = e * 0.2
			"rock":
				var f := p * p * p    # 뻣뻣하게 쿠웅
				body.rotation.x = -f * 1.5
				body.position.y = f * 0.2
			"prince":
				body.rotation.x = -e * 1.5    # 벌러덩, 왕관은 데구르르
				var crown: Node3D = host.get("_crown")
				if crown:
					crown.position = Vector3(e * 1.1, lerpf(_crown_y, 0.15, e), e * 0.4)
					crown.rotation.z = e * 5.0
			"ddonggun":
				body.rotation.x = e * 1.5 + sin(_t * 30.0) * 0.05 * (1.0 - p)    # 팔굽혀펴기 실패
				body.position.y = -e * 0.15
			"ddongyeon":
				body.position.y = e * 3.0    # UFO가 데려가요
				body.rotation.y = e * TAU * 4.0
				body.scale = Vector3.ONE * (1.0 - 0.6 * e)

	func _awaken_anim(k: float) -> void:
		match id:
			"kid":
				# 풍선처럼 뽀옹 뽀옹 부풀었다가 왕똥으로!
				var w := 1.0 + absf(sin(k * PI * 3.0)) * 0.3 * (1.0 - k * 0.5)
				body.scale = Vector3(w, 1.0 + (w - 1.0) * 0.6, w)
				if _at("big", k, 0.7):
					_say("왕똥이다!!", Color(0.55, 1.0, 0.4), true)
					_sfx("roar", 0.55, -6.0)
			"gassy":
				if k < 0.65:
					var p := smoothstep(0.0, 0.3, k)
					body.scale = Vector3(1.0 + 0.15 * p, 1.0 - 0.07 * p, 1.0 + 0.15 * p)
					body.position.x = sin(_t * 55.0) * 0.03 * p
				else:
					var q := clampf((k - 0.65) / 0.35, 0.0, 1.0)
					body.scale = Vector3.ONE * (1.0 + sin(q * PI) * 0.12)
				if _at("boom", k, 0.65):
					_untint()
					_puff(Vector3(0, 0.3, -0.5), 6)
					fog.emit()
			"prince":
				var crown: Node3D = host.get("_crown")
				if crown:
					crown.position.y = _crown_y + sin(k * PI) * 0.15

	# --------------------------------------------------------------- 작은 효과들

	func _say(word: String, col: Color, big: bool) -> void:
		said.emit(word, col, big)
		if not speak_3d or not is_inside_tree():
			return
		var l := Label3D.new()
		l.text = I18n.t(word)
		l.font_size = 44 if big else 36
		l.outline_size = 12
		l.modulate = col
		l.outline_modulate = Color(0.08, 0.04, 0.05)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.pixel_size = 0.011
		l.position = Vector3(0, 1.85 if id == "prince" else 1.5, 0.3)
		add_child(l)
		_fx.append({"node": l, "life": 1.0, "max": 1.0, "v": Vector3(0, 0.5, 0), "kind": "word"})

	func _sfx(n: String, pitch: float, db: float) -> void:
		sfx.emit(n, pitch, db)

	func _blob(pos: Vector3, col: Color, v: Vector3, r: float, life: float) -> void:
		var m := Kit.sphere(self, r, col, pos, Vector3.ONE, 0.3, false)
		_fx.append({"node": m, "life": life, "max": life, "v": v, "kind": "fall"})

	func _puff(pos: Vector3, n: int, col := Color(0.55, 0.85, 0.3)) -> void:
		for i in n:
			var s := randf_range(0.18, 0.3)
			var m := Kit.sphere(self, 1.0, col.lerp(Color(0.6, 0.6, 0.3), i * 0.12), pos + Vector3(randf_range(-0.25, 0.25), i * 0.08, randf_range(-0.2, 0.0)), Vector3.ONE * s, 0.2, true)
			_fx.append({"node": m, "life": 0.8, "max": 0.8, "v": Vector3(randf_range(-0.3, 0.3), 0.6, -0.3), "kind": "puff", "s": s})

	func _sweat() -> void:
		var sx := -1.0 if randf() < 0.5 else 1.0
		var m := Kit.sphere(self, 0.07, Color(0.6, 0.85, 1.0), Vector3(sx * 0.35 * _s(), _face() + 0.2, 0.3), Vector3(0.8, 1.3, 0.8), 0.4, false)
		_fx.append({"node": m, "life": 0.55, "max": 0.55, "v": Vector3(sx * 1.4, 1.4, 0), "kind": "fall"})

	## 설사 똥이 지나간 바닥에 노란 물자국 (땅에 남아요)
	func _puddle_mark() -> void:
		var world := host.get_parent() as Node3D
		if world == null:
			return
		var marks := 0
		for f in _fx:
			if f.kind == "mark":
				marks += 1
		if marks >= 14:
			return
		var sc := host.scale.x
		var m := Kit.cylinder(world, 0.3 * sc, 0.3 * sc, 0.02, Color(0.95, 0.85, 0.3), host.global_position + Vector3(randf_range(-0.1, 0.1), 0.03, randf_range(-0.1, 0.1)), 0.2, false)
		m.scale = Vector3(1.0, 1.0, randf_range(1.2, 1.6))
		m.rotation.y = host.rotation.y
		_fx.append({"node": m, "life": 1.2, "max": 1.2, "v": Vector3.ZERO, "kind": "mark"})

	func _pebble() -> void:
		var m := Kit.sphere(self, 0.11, Color(0.55, 0.53, 0.52), Vector3(0, 0.3, -0.45), Vector3(1.1, 0.85, 1.0))
		_fx.append({"node": m, "life": 1.6, "max": 1.6, "v": Vector3(randf_range(-0.4, 0.4), 2.2, -1.6), "kind": "bounce"})

	func _snow(delta: float) -> void:
		_snow_t -= delta
		if _snow_t > 0.0:
			return
		_snow_t = 0.04
		var p := Vector3(randf_range(-3.5, 3.5), randf_range(3.0, 4.0), randf_range(-3.5, 3.5))
		var m := Kit.box(self, Vector3(0.22, 0.22, 0.03), Color(1, 1, 1), p, 1.5, false)
		m.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		_fx.append({"node": m, "life": 2.0, "max": 2.0, "v": Vector3(0, -1.8, 0), "kind": "snow"})

	func _tint(col: Color) -> void:
		var tiers = host.get("_tiers")
		if tiers == null or not _saved_mats.is_empty():
			return
		for m in tiers:
			_saved_mats.append((m as MeshInstance3D).material_override)
			(m as MeshInstance3D).material_override = Kit.mat(col, 0.3)

	func _untint() -> void:
		var tiers = host.get("_tiers") if host else null
		if tiers == null or _saved_mats.is_empty():
			return
		for i in mini(tiers.size(), _saved_mats.size()):
			(tiers[i] as MeshInstance3D).material_override = _saved_mats[i]
		_saved_mats.clear()

	func _show_shy() -> void:
		if _hand == null:
			# 코를 쥐는 작은 손 + 빨간 볼
			_hand = Node3D.new()
			body.add_child(_hand)
			var c: Color = host.get("_col") if host.get("_col") != null else Color(0.5, 0.48, 0.22)
			Kit.capsule(_hand, 0.08, 0.36, c, Vector3(0.12, _face() - 0.12, 0.55)).rotation_degrees = Vector3(0, 0, 60)
			Kit.sphere(_hand, 0.08, c.lightened(0.1), Vector3(0.0, _face() - 0.06, 0.66))
			for sx in [-1.0, 1.0]:
				_blush.append(Kit.blush(body, Vector3(sx * 0.32 * _s(), _face() - 0.14, 0.52 * _s()), 0.1))
		_hand.visible = true
		for b in _blush:
			b.visible = true

	func _show_icicle() -> void:
		if _icicle == null:
			_icicle = Node3D.new()
			_icicle.position = Vector3(0, _face() - 0.12, 0.6 * _s())
			body.add_child(_icicle)
			var sp := Kit.spike(_icicle, 0.05, 0.3, Color(0.8, 0.95, 1.0), Vector3.ZERO, Vector3.DOWN)
			sp.material_override = Kit.mat(Color(0.8, 0.95, 1.0), 1.0)
		_icicle_left = 3.5

	func _show_bowl(on: bool) -> void:
		if _bowl == null:
			# 팥빙수 그릇과 팥 몇 알
			_bowl = Node3D.new()
			add_child(_bowl)
			Kit.cylinder(_bowl, 0.8, 0.5, 0.32, Color(0.85, 0.93, 1.0), Vector3(0, 0.16, 0), 0.2)
			Kit.cylinder(_bowl, 0.3, 0.36, 0.08, Color(0.85, 0.93, 1.0), Vector3(0, 0.0, 0), 0.2)
			for i in 5:
				var a := TAU * i / 5.0
				Kit.sphere(_bowl, 0.07, Color(0.45, 0.1, 0.12), Vector3(cos(a) * 0.3, 0.62, sin(a) * 0.3 + 0.1))
		_bowl.visible = on

	func _build_prince() -> void:
		# 똥 왕자 망토 (펄럭여요)
		_cape = Node3D.new()
		_cape.position = Vector3(0, 1.45, -0.45)
		body.add_child(_cape)
		var c := Kit.prism(_cape, Vector3(1.25, 1.2, 0.08), Color(0.75, 0.12, 0.18), Vector3(0, -0.6, 0))
		c.rotation.y = PI
		_cape.rotation.x = 0.25
		var crown: Node3D = host.get("_crown")
		if crown:
			_crown_y = crown.position.y
		var arm: Node3D = host.get("_sword_arm")
		if arm:
			_arm_y = arm.position.y
		# 각성 후광 (머리 위 금빛 고리)
		_halo = Kit.torus(body, 0.42, 0.52, Color(1, 0.88, 0.3), Vector3(0, 2.3, 0), 3.0, false)
		_halo.visible = false

	func _step(delta: float) -> void:
		for f in _fx.duplicate():
			f.life -= delta
			var node: Node3D = f.node
			if f.life <= 0.0 or not is_instance_valid(node):
				if is_instance_valid(node):
					node.queue_free()
				_fx.erase(f)
				continue
			var k: float = 1.0 - f.life / f.max
			match f.kind:
				"word":
					node.position += f.v * delta
					(node as Label3D).modulate.a = 1.0 - maxf(k - 0.6, 0.0) / 0.4
					(node as Label3D).outline_modulate.a = (node as Label3D).modulate.a
				"fall":
					f.v += Vector3(0, -9.0, 0) * delta
					node.position += f.v * delta
				"bounce":
					f.v += Vector3(0, -9.0, 0) * delta
					node.position += f.v * delta
					if node.position.y < 0.1:
						node.position.y = 0.1
						f.v = Vector3(f.v.x * 0.6, absf(f.v.y) * 0.4, f.v.z * 0.6)
					Kit.fade(node, maxf(k - 0.7, 0.0) / 0.3)
				"puff":
					node.position += f.v * delta
					node.scale = Vector3.ONE * float(f.s) * (1.0 + k * 0.8)
					Kit.fade(node, k)
				"mark":
					Kit.fade(node, maxf(k - 0.3, 0.0) / 0.7)
				"snow":
					node.position += f.v * delta + Vector3(sin(_t * 3.0 + node.position.x) * 0.3, 0, 0) * delta
					node.rotation.y += delta * 2.0
					if node.position.y < 0.05:
						f.life = 0.0
