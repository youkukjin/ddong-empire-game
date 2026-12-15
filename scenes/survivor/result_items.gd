extends RefCounted
## 결과 창의 '이번 판에 주운 아이템' 칸 (2026-12-06 주인님 "먹은 아이템을 직관적으로").
## 아이콘 + 개수 + 이름. 룬·옷은 등급 빛깔 테두리, 처음 얻으면 NEW, 어려움 전용은 빨간 표시.
## 많이 주우면 칸 안에서만 위아래로 밀어 보여요 (아래 단추를 안 가려요).

const Cute := preload("res://scripts/art/cute.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const RuneUI := preload("res://scenes/survivor/rune_ui.gd")
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const CARD := Vector2(124, 128)
const ITEM_NAMES := {"heal": "생명력", "magnet": "자석", "bread": "썩은 빵", "rocket": "방귀 로켓", "atkbean": "공격력 콩", "defbean": "방어력 콩"}
const ITEM_ORDER := []   # 일반 아이템(생명력·자석·썩은 빵·방귀 로켓·공격력/방어력 콩)은 목록에서 뺌 (2026-12-08·12-11 주인님)


## 한 칸 목록 만들기: rune_ids/outfit_ids는 주운 순서대로(겹치면 개수), eaten은 {종류: 개수}
static func entries(rune_ids: Array, outfit_ids: Array, eaten: Dictionary, new_runes: Dictionary, new_outfits: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	var runes_sorted := rune_ids.duplicate()
	runes_sorted.sort_custom(func(a, b) -> bool: return Runes.grade_of(String(a)) > Runes.grade_of(String(b)))
	for rid in runes_sorted:
		var k := String(rid)
		if seen.has(k):
			out[seen[k]].count += 1
			continue
		seen[k] = out.size()
		out.append({"kind": "rune", "id": k, "count": 1, "new": new_runes.has(k), "hard": Runes.is_hard(k),
			"name": Runes.name_of(k), "color": Runes.color_of(k), "grade": Runes.grade_of(k)})
	var outfits_sorted := outfit_ids.duplicate()
	outfits_sorted.sort_custom(func(a, b) -> bool: return Rules.outfit_grade(String(a)) > Rules.outfit_grade(String(b)))
	for oid in outfits_sorted:
		var k := String(oid)
		if seen.has(k):
			out[seen[k]].count += 1
			continue
		seen[k] = out.size()
		var g := Rules.outfit_grade(k)
		out.append({"kind": "outfit", "id": k, "count": 1, "new": new_outfits.has(k), "hard": Rules.is_hard_outfit(k), "hell": Rules.is_hell_outfit(k),
			"name": String(Rules.EQUIP[k].name), "color": Rules.OUTFIT_GRADES[g].color, "grade": g})
	for k in ITEM_ORDER:
		if int(eaten.get(k, 0)) > 0:
			out.append({"kind": "item", "id": k, "count": int(eaten[k]), "new": false, "hard": false,
				"name": String(ITEM_NAMES[k]), "color": Color(0.8, 0.62, 0.45), "grade": 0})
	return out


## 결과 창에 끼울 칸 (비어 있으면 null)
static func make(list: Array, max_h := 270.0, width := 700.0) -> Control:
	if list.is_empty():
		return null
	var col := VBoxContainer.new()
	col.name = "ResultItems"
	col.add_theme_constant_override("separation", 6)
	var head := Label.new()
	head.text = "이번 판에 주운 것 (%d가지)" % list.size()
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 28, Cute.COCOA)
	col.add_child(head)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	flow.custom_minimum_size = Vector2(width - 24.0, 0)
	for e in list:
		flow.add_child(_card(e))
	var per_row := maxi(int((width - 24.0 + 8.0) / (CARD.x + 8.0)), 1)
	var rows := ceili(float(list.size()) / per_row)
	var need := rows * (CARD.y + 8.0)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(width, minf(need, max_h))
	sc.add_child(flow)
	col.add_child(sc)
	Cute.touch_scroll.call_deferred(sc)
	return col


static func _card(e: Dictionary) -> Control:
	var c := ItemCard.new()
	c.e = e
	c.custom_minimum_size = CARD
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.name = "Item_%s" % String(e.id).replace(":", "_").replace("!", "H").replace("@", "X")
	if e.kind == "outfit":    # 옷은 3D 모델을 돌려 보여 줘요
		var chip := OutfitChip3D.new()
		chip.oid = String(e.id)
		chip.position = Vector2(12, 4)
		chip.size = Vector2(100, 80)
		c.add_child(chip)
	if e.kind == "rune":
		var chip = RuneUI.RuneChip.new()
		chip.rid = String(e.id)
		chip.position = Vector2(12, 4)
		chip.size = Vector2(100, 78)
		c.add_child(chip)
	return c


## 옷 3D 모델 (작은 SubViewport에서 천천히 돌아요)
class OutfitChip3D extends SubViewportContainer:
	const Kit := preload("res://scripts/view3d/kit3d.gd")
	var oid := ""
	var _pivot: Node3D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		stretch = true
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.size = Vector2i(200, 160)
		vp.msaa_3d = Viewport.MSAA_4X
		add_child(vp)
		_pivot = Node3D.new()
		vp.add_child(_pivot)
		var cam := Camera3D.new()
		cam.position = Vector3(0, 0.9, 3.6)
		cam.rotation.x = -0.25
		cam.fov = 38
		vp.add_child(cam)
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(-0.9, 0.5, 0)
		vp.add_child(l)
		_build()

	func _process(delta: float) -> void:
		if _pivot:
			_pivot.rotation.y += delta * 1.2

	func _build() -> void:
		var base: Color = Rules.EQUIP[oid].get("col", Color(0.8, 0.6, 0.3))
		var n := _pivot
		match String(Rules.EQUIP[oid].slot):
			"hat":
				Kit.sphere(n, 0.7, base, Vector3(0, 0.75, 0), Vector3(1, 0.75, 1))
				Kit.cylinder(n, 0.95, 0.95, 0.1, base.lightened(0.2), Vector3(0, 0.45, 0.25))
				Kit.sphere(n, 0.1, base.lightened(0.4), Vector3(0, 1.3, 0))
			"glove":
				Kit.sphere(n, 0.6, base, Vector3(0, 0.55, 0), Vector3(1, 0.9, 0.8))
				for i in 3:
					Kit.sphere(n, 0.2, base, Vector3(-0.35 + i * 0.35, 1.05, 0))
				Kit.cylinder(n, 0.4, 0.4, 0.25, base.lightened(0.25), Vector3(0, 0.0, 0))
			"shoe":
				Kit.box(n, Vector3(0.6, 0.9, 0.6), base, Vector3(-0.2, 0.7, 0))
				Kit.box(n, Vector3(1.2, 0.35, 0.6), base.lightened(0.15), Vector3(0.1, 0.2, 0))
				Kit.box(n, Vector3(1.3, 0.1, 0.65), Color(0.3, 0.2, 0.15), Vector3(0.1, 0.0, 0))
			"armor":
				Kit.box(n, Vector3(1.1, 1.2, 0.6), base, Vector3(0, 0.6, 0))
				Kit.sphere(n, 0.3, base.lightened(0.2), Vector3(-0.65, 1.1, 0))
				Kit.sphere(n, 0.3, base.lightened(0.2), Vector3(0.65, 1.1, 0))
				Kit.sphere(n, 0.18, Color(1, 0.85, 0.3), Vector3(0, 0.7, 0.32))
			_:
				Kit.torus(n, 0.5, 0.65, Color(0.85, 0.85, 0.9), Vector3(0, 0.9, 0))
				Kit.sphere(n, 0.3, base, Vector3(0, 0.15, 0.05))
				Kit.sphere(n, 0.1, Color(1, 1, 1), Vector3(-0.1, 0.25, 0.3), Vector3.ONE, 0.8, false)
		_pivot.position.y = -0.5


class ItemCard extends Control:
	var e := {}

	func _ready() -> void:
		var o := Tags.new()    # 개수·NEW는 룬 그림(뿔) 위에 얹어요
		o.e = e
		o.set_anchors_preset(Control.PRESET_FULL_RECT)
		o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(o)

	func _draw() -> void:
		var col: Color = e.color
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.97, 0.92)
		sb.set_corner_radius_all(14)
		sb.border_color = col if e.kind != "item" else Color(0.9, 0.8, 0.7)
		sb.set_border_width_all(5 if int(e.grade) >= 2 else 3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var mid := Vector2(size.x * 0.5, 44)
		match String(e.kind):
			"item":
				_item(mid, String(e.id))
		var nm := String(e.name)
		var ns := Cute.fit_size(FONT, nm, 22, size.x - 10.0, 14)
		draw_string_outline(FONT, Vector2(5, 106), Cute.t(nm), HORIZONTAL_ALIGNMENT_CENTER, size.x - 10.0, ns, 5, Color(1, 1, 1))
		draw_string(FONT, Vector2(5, 106), Cute.t(nm), HORIZONTAL_ALIGNMENT_CENTER, size.x - 10.0, ns, Color(0.43, 0.26, 0.17))
		if e.kind != "rune":
			var gl := "지옥 전용" if e.get("hell", false) else "어려움 전용" if e.hard else ("" if e.kind == "item" else String(Rules.OUTFIT_GRADES[int(e.grade)].name))
			if gl != "":
				draw_string(FONT, Vector2(5, 124), Cute.t(gl), HORIZONTAL_ALIGNMENT_CENTER, size.x - 10.0, 17, Color(0.85, 0.15, 0.1) if e.hard else col.darkened(0.2))
		elif e.hard:
			draw_string(FONT, Vector2(5, 124), Cute.t("어려움 전용"), HORIZONTAL_ALIGNMENT_CENTER, size.x - 10.0, 17, Color(0.85, 0.15, 0.1))
		else:
			draw_string(FONT, Vector2(5, 124), Cute.t(Runes.grade_name(String(e.id))), HORIZONTAL_ALIGNMENT_CENTER, size.x - 10.0, 17, col.darkened(0.25))

	func _outfit(c: Vector2, id: String, col: Color) -> void:
		var base: Color = Rules.EQUIP[id].get("col", col)
		var ink := Color(0.2, 0.1, 0.08)
		match String(Rules.EQUIP[id].slot):
			"hat":
				draw_circle(c + Vector2(0, 4), 26.0, ink)
				draw_circle(c + Vector2(0, 4), 22.0, base)
				draw_rect(Rect2(c + Vector2(-34, 12), Vector2(68, 12)), ink)
				draw_rect(Rect2(c + Vector2(-31, 14), Vector2(62, 8)), base.lightened(0.2))
			"glove":
				draw_circle(c + Vector2(0, 4), 25.0, ink)
				draw_circle(c + Vector2(0, 4), 21.0, base)
				for i in 3:
					draw_circle(c + Vector2(-14 + i * 14, -17), 7.0, base)
			"shoe":
				draw_rect(Rect2(c + Vector2(-26, -22), Vector2(22, 36)), ink)
				draw_rect(Rect2(c + Vector2(-23, -19), Vector2(16, 30)), base)
				draw_rect(Rect2(c + Vector2(-26, 8), Vector2(56, 18)), ink)
				draw_rect(Rect2(c + Vector2(-23, 11), Vector2(50, 12)), base.lightened(0.15))
			"armor":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-30, -26), c + Vector2(-14, -30), c + Vector2(14, -30), c + Vector2(30, -26), c + Vector2(24, 26), c + Vector2(-24, 26)]), ink)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-26, -23), c + Vector2(26, -23), c + Vector2(21, 22), c + Vector2(-21, 22)]), base)
			_:    # 목걸이·장신구
				draw_arc(c + Vector2(0, -14), 26.0, 0.2, PI - 0.2, 20, ink, 6.0, true)
				draw_circle(c + Vector2(0, 14), 14.0, ink)
				draw_circle(c + Vector2(0, 14), 10.0, base)
				draw_circle(c + Vector2(-3, 11), 3.0, Color(1, 1, 1, 0.8))

	func _item(c: Vector2, kind: String) -> void:
		match kind:
			"heal":
				Cute.heart(self, c + Vector2(0, -2), 26.0, Color(0.92, 0.2, 0.3))
			"magnet":
				var red := Color(0.9, 0.2, 0.25)
				draw_arc(c + Vector2(0, 4), 20.0, 0.0, PI, 16, red, 12.0, true)
				draw_rect(Rect2(c + Vector2(-26, -18), Vector2(12, 22)), red)
				draw_rect(Rect2(c + Vector2(14, -18), Vector2(12, 22)), red)
				draw_rect(Rect2(c + Vector2(-26, -28), Vector2(12, 11)), Color.WHITE)
				draw_rect(Rect2(c + Vector2(14, -28), Vector2(12, 11)), Color.WHITE)
			"bread":
				var b := Color(0.8, 0.5, 0.22)
				draw_circle(c + Vector2(0, -4), 26.0, b)
				draw_rect(Rect2(c + Vector2(-26, -4), Vector2(52, 24)), b)
				draw_circle(c + Vector2(-9, -10), 6.0, Color(0.45, 0.6, 0.25))
				draw_circle(c + Vector2(10, 4), 5.0, Color(0.45, 0.6, 0.25))
			"atkbean", "defbean":
				var red: bool = kind == "atkbean"
				draw_set_transform(c, -0.4, Vector2(1.0, 0.72))
				draw_circle(Vector2.ZERO, 30.0, Color(0.45, 0.15, 0.12) if red else Color(0.12, 0.25, 0.5))
				draw_circle(Vector2.ZERO, 26.0, Color(0.95, 0.3, 0.25) if red else Color(0.3, 0.6, 1.0))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				Cute.eye(self, c + Vector2(-9, -3), 6.0)
				Cute.eye(self, c + Vector2(9, -3), 6.0)
				if red:    # 불끈 눈썹
					draw_line(c + Vector2(-16, -14), c + Vector2(-3, -9), Color(0.3, 0.05, 0.05), 4.0, true)
					draw_line(c + Vector2(16, -14), c + Vector2(3, -9), Color(0.3, 0.05, 0.05), 4.0, true)
				else:    # 작은 방패
					draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 8), c + Vector2(9, 8), c + Vector2(8, 17), c + Vector2(0, 23), c + Vector2(-8, 17)]), Color(1, 1, 1, 0.9))
			"rocket":
				Cute.cloud(self, c, 26.0, Color(0.45, 0.72, 0.3))
				Cute.eye(self, c + Vector2(-9, 2), 5.5)
				Cute.eye(self, c + Vector2(9, 2), 5.5)


class Tags extends Control:
	var e := {}

	func _draw() -> void:
		if int(e.count) > 1:    # 개수 (오른쪽 위)
			var t := "x%d" % int(e.count)
			var r := Rect2(Vector2(size.x - 52, 4), Vector2(48, 30))
			draw_rect(r, Color(0.25, 0.12, 0.1, 0.9))
			draw_string(FONT, r.position + Vector2(0, 24), Cute.t(t), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color.WHITE)
		if e.new:    # 처음 얻음 (왼쪽 위)
			var r2 := Rect2(Vector2(4, 4), Vector2(54, 26))
			draw_rect(r2, Color(0.95, 0.2, 0.25))
			draw_string(FONT, r2.position + Vector2(0, 21), Cute.t("NEW"), HORIZONTAL_ALIGNMENT_CENTER, r2.size.x, 21, Color.WHITE)
