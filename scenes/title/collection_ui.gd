extends Control
## 수집 화면 (2026-12-13 오빠 "죄다 넣어줘") [제안]: 도감·옷·부적·배지·스티커·모양을 한 곳에서 보고 진행률을 한눈에.
## 맨 위 탭으로 오가요. 새 수집 종류는 _sections()에 한 줄 + _build_xxx 함수만 더하면 돼요.
const Sound := preload("res://scripts/audio/sound.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Codex := preload("res://scripts/codex.gd")
const Save := preload("res://scripts/save_data.gd")
const Combos := preload("res://scripts/combos.gd")
const Skins := preload("res://scripts/skins.gd")
const SkinModels := preload("res://scripts/view3d/skin_models.gd")
const Stickers := preload("res://scripts/stickers.gd")
const StickerModels := preload("res://scripts/view3d/sticker_models.gd")
const Badges := preload("res://scripts/badges.gd")
const BadgeModels := preload("res://scripts/view3d/badge_models.gd")
const Charms := preload("res://scenes/survivor/charms.gd")
const CharmModels := preload("res://scenes/survivor/charm_models.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const CodexModels := preload("res://scripts/view3d/codex_models.gd")
const CBonus := preload("res://scripts/collection_bonus.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Kit3 := preload("res://scripts/view3d/kit3d.gd")
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const TITLE_SCENE := "res://scenes/title/chapter_select.tscn"

static var last_tab := "codex"
var _tab := ""
var _body: Control
var _tab_buttons := {}


var _secs_cache: Array = []    # 탭마다 다시 세면 느려서 한 번만 세요 (2026-12-13 "수집칸 누르면 반응이 느려")


func _sections() -> Array:
	if not _secs_cache.is_empty():
		return _secs_cache
	var out: Array = []
	if Codex.on():
		out.append({"id": "codex", "label": "도감", "got": Codex.found(), "total": Codex.total(), "build": _build_codex})
	var oc := _outfit_counts()
	out.append({"id": "outfit", "label": "옷", "got": oc[0], "total": oc[1], "build": _build_outfits})
	if Remote.on("charms"):
		out.append({"id": "charm", "label": "부적", "got": Charms.unlocked_ids().size(), "total": Charms.ORDER.size(), "build": _build_charms})
	if Badges.on():
		out.append({"id": "badge", "label": "배지", "got": Badges.earned_count(), "total": Badges.all().size(), "build": _build_badges})
	if Stickers.on():
		out.append({"id": "sticker", "label": "스티커", "got": Stickers.found(), "total": Stickers.total(), "build": _build_stickers})
	if Skins.on():
		out.append({"id": "skin", "label": "모양", "got": Skins.owned_count(), "total": Skins.LIST.size(), "build": _build_skins})
	if Combos.on():
		out.append({"id": "combo", "label": "합체", "got": Combos.seen_count(), "total": Combos.LIST.size(), "build": _build_combos})
	_secs_cache = out
	return out


## 합체 필살기 (2026-12-29): 영웅마다 2개. 처음 본 것만 이름이 나오고, 짝이 되는 스킬 이름은 처음부터 알려 줘요 (찾아보라고)
func _build_combos(host: Control) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 156)
	scroll.size = Vector2(720, 760)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)
	Cute.touch_scroll(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var y := 6.0
	for c in Combos.LIST:
		var got := Combos.seen(String(c.id))
		var card := Panel.new()
		card.add_theme_stylebox_override("panel", Cute.round_box(Color(1.0, 0.96, 0.88) if got else Color(0.9, 0.87, 0.83), 24, Color(c.col) if got else Color(0.7, 0.65, 0.6), 4))
		card.position = Vector2(24, y)
		card.size = Vector2(672, 108)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rows.add_child(card)
		var nm := Label.new()
		nm.text = String(c.name) if got else "???"
		nm.position = Vector2(20, 6)
		nm.size = Vector2(632, 42)
		Cute.style_label(nm, 32, Color(0.35, 0.2, 0.12) if got else Color(0.5, 0.45, 0.4), Color.WHITE, 5)
		Cute.fit_width(nm, 630.0, 0.6)
		card.add_child(nm)
		var pair := Label.new()
		pair.text = "%s + %s  (%s)" % [Rules.weapon_name_of(String(c.hero), String(c.a)), Rules.weapon_name_of(String(c.hero), String(c.b)), String(Rules.HEROES[c.hero].short)]
		pair.position = Vector2(20, 50)
		pair.size = Vector2(632, 26)
		Cute.style_label(pair, 22, Color(0.45, 0.3, 0.2))
		Cute.fit_width(pair, 630.0, 0.6)
		card.add_child(pair)
		var tip := Label.new()
		tip.text = String(c.tip) if got else "한 판에서 두 스킬을 모두 가지면 나와요"
		tip.position = Vector2(20, 76)
		tip.size = Vector2(632, 26)
		Cute.style_label(tip, 20, Color(0.55, 0.4, 0.3))
		Cute.fit_width(tip, 630.0, 0.6)
		card.add_child(tip)
		y += 118.0
	rows.custom_minimum_size = Vector2(720, y + 10.0)


## 옷 모음 진행률: [가진 벌, 전체 벌] (영웅마다 낄 수 있는 옷, 옛 공용 옷은 빼요)
func _outfit_counts() -> Array:
	var got := 0
	var total := 0
	for hid in Rules.HEROES:
		for id in Rules.EQUIP:
			if Rules.equip_fits(String(id), String(hid)):
				total += 1
				if Save.equip_owned(String(id)):
					got += 1
	return [got, total]


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)
	Sound.ensure()
	Cute.paper(self)
	var title := Label.new()
	title.text = "수집"
	title.position = Vector2(0, 14)
	title.size = Vector2(720, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 46, Color(0.85, 0.4, 0.15), Color.WHITE, 8)
	add_child(title)
	_body = Control.new()
	_body.name = "Body"
	add_child(_body)
	var back := Cute.button("뒤로", Vector2(300, 90), 32, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(210, 1170)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	add_child(back)
	if CBonus.on():    # 수집 보유 효과 합계 (2026-12-14 오빠 "수집품에도 효과")
		var bb := Cute.button("내 보너스", Vector2(190, 90), 30, Color(1, 0.62, 0.3))
		bb.name = "Btn_보너스"
		bb.position = Vector2(500, 1170)
		bb.pressed.connect(func() -> void: Sound.play("click", 1.0, 0.0); _show_bonus())
		add_child(bb)
	var secs := _sections()
	var ids: Array = []
	for s in secs:
		ids.append(s.id)
	_open(last_tab if ids.has(last_tab) else (String(ids[0]) if not ids.is_empty() else ""))


## 수집 보유 효과 창: 도감·배지·스티커·모양을 모은 만큼 받는 보너스 (원격 설정 cb_*)
func _show_bonus() -> void:
	var old := get_node_or_null("BonusPop")
	if old != null:
		old.queue_free()
	var pop := Control.new()
	pop.name = "BonusPop"
	pop.size = Vector2(720, 1280)
	add_child(pop)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.size = Vector2(720, 1280)
	pop.add_child(dim)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", Cute.panel_style())
	panel.position = Vector2(30, 190)
	panel.size = Vector2(660, 860)
	pop.add_child(panel)
	var t := Label.new()
	t.text = "수집 보너스"
	t.position = Vector2(0, 14)
	t.size = Vector2(660, 56)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(t, 40, Color(0.85, 0.4, 0.15), Color.WHITE, 7)
	panel.add_child(t)
	var y := 84.0
	var total_lines := CBonus.lines()
	for ln in total_lines:
		var row := BonusRow.new()
		row.info = ln
		row.position = Vector2(20, y)
		row.size = Vector2(620, 136)
		panel.add_child(row)
		y += 148.0
	var note := Label.new()
	note.text = "모을수록 커지고, 다 모으면 완성 보너스가 한 번 더 붙어요. 옷·부적은 낄 때 따로 능력치가 있어요."
	note.position = Vector2(24, 694)
	note.size = Vector2(612, 64)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(note, 22, Color(0.45, 0.4, 0.55))
	Cute.fit_wrap(note, 64.0, 0.7)
	panel.add_child(note)
	var close := Cute.close_button(220, 76)
	close.name = "Btn_닫기"
	close.position = Vector2(220, 766)
	close.pressed.connect(func() -> void: Sound.play("click", 1.0, 0.0); pop.queue_free())
	panel.add_child(close)
	Cute.input_shield(pop)


class BonusRow extends Control:
	var info := {}

	func _ready() -> void:
		var v: Control
		match String(info.kind):
			"codex":
				v = CodexModels.make_view("bat", Color(0.55, 0.38, 0.25), Vector2(110, 110))
			"badge":
				v = BadgeModels.make_view("trophy", Color(1.0, 0.78, 0.2), Vector2(110, 110))
			"sticker":
				v = StickerModels.make_view(0, Color(1.0, 0.78, 0.2), 0, Vector2(100, 100))
			_:
				v = SkinModels.make_view(Skins.get_skin("c_gold"), Vector2(110, 110))
		v.position = Vector2(10, 12)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(v)
		var a := Label.new()
		a.text = String(info.name)
		a.position = Vector2(140, 14)
		a.size = Vector2(190, 44)
		Cute.style_label(a, 32, Color(0.35, 0.25, 0.2), Color.WHITE, 5)
		Cute.fit_width(a, 190.0, 0.6)
		add_child(a)
		var cn := Label.new()
		cn.text = "%d/%d" % [int(info.got), int(info.total)]
		cn.position = Vector2(330, 18)
		cn.size = Vector2(120, 40)
		Cute.style_label(cn, 28, Color(0.45, 0.4, 0.55), Color.WHITE, 4)
		add_child(cn)
		var b := Label.new()
		b.text = "%s 효과" % String(info.effect)
		b.position = Vector2(140, 66)
		b.size = Vector2(300, 36)
		Cute.style_label(b, 26, Color(0.45, 0.4, 0.55), Color.WHITE, 4)
		Cute.fit_width(b, 300.0, 0.6)
		add_child(b)
		if bool(info.full):
			var f := Label.new()
			f.text = "완성 보너스 포함!"
			f.position = Vector2(140, 100)
			f.size = Vector2(300, 30)
			Cute.style_label(f, 22, Color(0.9, 0.5, 0.1), Color.WHITE, 4)
			add_child(f)
		var p := Label.new()
		p.name = "Pct"
		p.text = CBonus.pct_text(float(info.bonus))
		p.position = Vector2(440, 30)
		p.size = Vector2(170, 76)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Cute.style_label(p, 52, Color(0.2, 0.6, 0.25), Color.WHITE, 8)
		add_child(p)

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 0.96, 0.85)
		sb.set_corner_radius_all(18)
		sb.border_color = Color(1, 0.75, 0.3)
		sb.set_border_width_all(4)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))


func _open(id: String, defer := false) -> void:
	_tab = id
	last_tab = id
	for c in _body.get_children():
		c.queue_free()
	var secs := _sections()
	var x := 14.0
	var w := (720.0 - 28.0 - 8.0 * (secs.size() - 1)) / maxf(secs.size(), 1.0)
	for s in secs:
		var on: bool = s.id == id
		var b := Cute.button("%s\n%d/%d" % [Cute.t(String(s.label)), s.got, s.total], Vector2(w, 76), 22, Color(1, 0.62, 0.3) if on else Color(0.75, 0.68, 0.62))
		b.name = "Tab_" + String(s.id)
		b.position = Vector2(x, 78)
		b.size = Vector2(w, 76)
		if not on:
			var sid: String = s.id
			b.pressed.connect(func() -> void: Sound.play("click", 1.0, 0.0); _open(sid, true))
		_body.add_child(b)
		x += w + 8.0
	if defer:    # 눌린 탭 모양을 먼저 보여 주고 다음 프레임에 내용을 만들어요
		await get_tree().process_frame
		if _tab != id or not is_inside_tree():
			return
	for s in secs:
		if s.id == id:
			s.build.call(_body)


# ------------------------------------------------------------------ 도감
func _build_codex(host: Control) -> void:
	var sub := Label.new()
	sub.name = "Sub"
	sub.text = "처음 만난 똥을 적어요. 새 칸마다 똥전을 조금 받아요!"
	sub.position = Vector2(0, 160)
	sub.size = Vector2(720, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 26, Color(0.45, 0.4, 0.55), Color.WHITE, 5)
	Cute.fit_width(sub, 690.0, 0.6)
	host.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 204)
	scroll.size = Vector2(720, 950)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var y := 4.0
	var group := ""
	for e in Codex.entries():
		if String(e.group) != group:
			group = String(e.group)
			var gl := Label.new()
			gl.text = group
			gl.position = Vector2(24, y)
			gl.size = Vector2(672, 40)
			Cute.style_label(gl, 30, Color(0.85, 0.4, 0.15), Color.WHITE, 6)
			rows.add_child(gl)
			y += 46.0
		var r := CodexRow.new()
		r.e = e
		r.position = Vector2(20, y)
		r.size = Vector2(680, 92)
		rows.add_child(r)
		y += 100.0
	rows.custom_minimum_size = Vector2(720, y + 8.0)
	Cute.touch_scroll(scroll)


class CodexRow extends Control:
	var e := {}

	func _ready() -> void:
		var st := Codex.state(String(e.id))
		var kind := String(e.kind)
		if String(e.type) == "final" and int(e.stage) >= 5:
			kind = "dragon"
		var v := CodexModels.make_view(kind, _color(), Vector2(88, 88), st > 0)
		v.position = Vector2(4, 2)
		add_child(v)

	func _color() -> Color:
		if String(e.type) == "minion":
			return {"warrior": Color(0.6, 0.4, 0.22), "runner": Color(0.75, 0.55, 0.25), "brute": Color(0.45, 0.3, 0.2),
				"archer": Color(0.5, 0.65, 0.3), "mortar": Color(0.7, 0.4, 0.35)}.get(String(e.kind), Color(0.6, 0.4, 0.22))
		if String(e.type) == "raid":
			return Color(0.5, 0.25, 0.6)
		var sb: Dictionary = Rules.STAGE_BOSSES[int(e.stage)]
		var c: Color = sb[String(e.kind)][2] if sb.has(String(e.kind)) else Color(0.42, 0.22, 0.5)
		return Color(0.4, 0.2, 0.5) if c.a < 0.5 else c

	func _draw() -> void:
		var st := Codex.state(String(e.id))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1) if st > 0 else Color(0.93, 0.91, 0.9)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.45, 0.85, 0.6) if st == 2 else Color(0.93, 0.85, 0.8)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := String(e.name) if st > 0 else "???"
		draw_string(FONT, Vector2(100, 38), Cute.t(nm), HORIZONTAL_ALIGNMENT_LEFT, 380, Cute.fit_size(FONT, nm, 32, 380, 20), Color(0.35, 0.22, 0.15) if st > 0 else Color(0.55, 0.52, 0.55))
		var hint := String(e.hint) if st > 0 else "아직 못 만났어요. 만나면 똥전 %d개!" % Codex.reward_of(String(e.type))
		draw_string(FONT, Vector2(100, 74), Cute.t(hint), HORIZONTAL_ALIGNMENT_LEFT, 560, Cute.fit_size(FONT, hint, 24, 560, 15), Color(0.5, 0.42, 0.38))
		var tag := "물리침" if st == 2 else ("만남" if st == 1 else "")
		if tag != "":
			draw_string(FONT, Vector2(500, 38), Cute.t(tag), HORIZONTAL_ALIGNMENT_RIGHT, 160, 26, Color(0.2, 0.55, 0.5) if st == 2 else Color(0.85, 0.55, 0.15))


# ------------------------------------------------------------------ 옷
func _build_outfits(host: Control) -> void:
	var sub := Label.new()
	sub.name = "Sub"
	sub.text = "옷은 보스를 물리치면 가끔 나와요. 영웅마다 모은 벌 수예요!"
	sub.position = Vector2(0, 160)
	sub.size = Vector2(720, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 26, Color(0.45, 0.4, 0.55), Color.WHITE, 5)
	Cute.fit_width(sub, 690.0, 0.6)
	host.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 204)
	scroll.size = Vector2(720, 950)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var y := 4.0
	for hid in Rules.HEROES:
		var r := OutfitRow.new()
		r.hid = String(hid)
		r.position = Vector2(20, y)
		r.size = Vector2(680, 150)
		rows.add_child(r)
		y += 158.0
	rows.custom_minimum_size = Vector2(720, y + 8.0)
	Cute.touch_scroll(scroll)


class OutfitRow extends Control:
	var hid := ""
	var got := 0
	var total := 0
	var by_slot := {}

	func _ready() -> void:
		for sl in Rules.EQUIP_SLOTS:
			by_slot[sl] = [0, 0]
		var worn: Array = []
		for id in Rules.EQUIP:
			if Rules.equip_fits(String(id), hid):
				var sl := String(Rules.EQUIP[id].slot)
				total += 1
				by_slot[sl][1] += 1
				if Save.equip_owned(String(id)):
					got += 1
					by_slot[sl][0] += 1
		for sl in Rules.EQUIP_SLOTS:
			var eq := String(Save.equipped(sl, hid))
			if eq != "" and Rules.EQUIP.has(eq) and Save.equip_owned(eq):
				worn.append(eq)
		var box := SubViewportContainer.new()
		box.stretch = true
		box.size = Vector2(150, 150)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_2X
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		box.add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.8, 0.75, 0.7)
		env.environment.ambient_light_energy = 0.5
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, -30, 0)
		vp.add_child(sun)
		var cam := Camera3D.new()
		cam.fov = 30.0
		vp.add_child(cam)
		if hid == "ddonggun" or hid == "ddongyeon":
			cam.look_at_from_position(Vector3(0, 2.2, 8.2), Vector3(0, 1.3, 0), Vector3.UP)
		else:
			cam.look_at_from_position(Vector3(0, 1.9, 6.4), Vector3(0, 1.08, 0), Vector3.UP)
		# 몸(_body)·머리 높이(_top)는 화면에 올라온 뒤(ready)에 생겨서, 그 뒤에 입혀야 옷이 몸에 붙어요
		var hero := HeroModels.make(hid)
		hero.rotation.y = -0.4
		vp.add_child(hero)
		hero.ready.connect(func(): HeroModels.apply_gear(hero, {"equip": worn}), CONNECT_ONE_SHOT)
		box.position = Vector2(4, 0)
		add_child(box)
		queue_redraw()

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.45, 0.85, 0.6) if got >= total and total > 0 else Color(0.93, 0.85, 0.8)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := String(Rules.HEROES[hid].name)
		draw_string(FONT, Vector2(164, 40), Cute.t(nm), HORIZONTAL_ALIGNMENT_LEFT, 360, Cute.fit_size(FONT, nm, 30, 360, 20), Color(0.35, 0.22, 0.15))
		var cnt := "%d/%d" % [got, total]
		draw_string(FONT, Vector2(500, 40), cnt, HORIZONTAL_ALIGNMENT_RIGHT, 160, 30, Color(0.2, 0.55, 0.5) if got >= total and total > 0 else Color(0.85, 0.5, 0.15))
		draw_rect(Rect2(164, 56, 496, 16), Color(0.92, 0.88, 0.84))
		if total > 0:
			draw_rect(Rect2(164, 56, 496.0 * float(got) / float(total), 16), Color(0.45, 0.85, 0.6))
		var x := 164.0
		for sl in Rules.EQUIP_SLOTS:
			var t := "%s %d/%d" % [Cute.t(String(Rules.EQUIP_SLOTS[sl])), by_slot[sl][0], by_slot[sl][1]]
			draw_string(FONT, Vector2(x, 112), t, HORIZONTAL_ALIGNMENT_LEFT, 98, 20, Color(0.5, 0.42, 0.38))
			x += 100.0


# ------------------------------------------------------------------ 부적
func _build_charms(host: Control) -> void:
	var sub := Label.new()
	sub.name = "Sub"
	sub.text = "미션을 깨면 부적이 열려요. 끼우는 건 캐릭터 고르기에서!"
	sub.position = Vector2(0, 160)
	sub.size = Vector2(720, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 26, Color(0.45, 0.4, 0.55), Color.WHITE, 5)
	Cute.fit_width(sub, 690.0, 0.6)
	host.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 204)
	scroll.size = Vector2(720, 950)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var y := 4.0
	for id in Charms.ORDER:
		var r := CharmRow.new()
		r.id = String(id)
		r.position = Vector2(20, y)
		r.size = Vector2(680, 100)
		rows.add_child(r)
		y += 108.0
	rows.custom_minimum_size = Vector2(720, y + 8.0)
	Cute.touch_scroll(scroll)


class CharmRow extends Control:
	var id := ""

	func _ready() -> void:
		var open := Charms.owned(id)
		var box := SubViewportContainer.new()
		box.stretch = true
		box.size = Vector2(96, 96)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_2X
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		box.add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.8, 0.75, 0.7)
		env.environment.ambient_light_energy = 0.5
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, -30, 0)
		vp.add_child(sun)
		var cam := Camera3D.new()
		cam.fov = 30.0
		vp.add_child(cam)
		cam.look_at_from_position(Vector3(0, 1.4, 4.2), Vector3(0, 0.45, 0), Vector3.UP)
		var m := CharmModels.make(id)
		m.rotation.y = -0.5
		if not open:    # 아직 못 연 부적은 그림자로
			_shadow(m)
		vp.add_child(m)
		box.position = Vector2(8, 2)
		add_child(box)

	func _shadow(n: Node) -> void:
		for c in n.get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).material_override = Kit3.mat(Color(0.16, 0.15, 0.2), 0.0, 0.8, false, false)
			_shadow(c)

	func _draw() -> void:
		var open := Charms.owned(id)
		var d: Dictionary = Charms.DATA[id]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1) if open else Color(0.93, 0.91, 0.9)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.45, 0.85, 0.6) if open else Color(0.93, 0.85, 0.8)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := String(d.name) if open else "???"
		draw_string(FONT, Vector2(116, 36), Cute.t(nm), HORIZONTAL_ALIGNMENT_LEFT, 420, Cute.fit_size(FONT, nm, 30, 420, 20), Color(0.35, 0.22, 0.15) if open else Color(0.55, 0.52, 0.55))
		var line := Charms.desc(id) if open else "미션: " + Charms.mission_text(id)
		draw_string(FONT, Vector2(116, 68), Cute.t(line), HORIZONTAL_ALIGNMENT_LEFT, 550, Cute.fit_size(FONT, line, 22, 550, 14), Color(0.2, 0.55, 0.5) if open else Color(0.5, 0.42, 0.38))
		var frac := float(Charms.progress(id)) / float(Charms.need(id))
		draw_rect(Rect2(116, 80, 400, 10), Color(0.92, 0.88, 0.84))
		draw_rect(Rect2(116, 80, 400.0 * frac, 10), Color(0.45, 0.85, 0.6) if open else Color(1, 0.75, 0.3))
		if open:
			draw_string(FONT, Vector2(520, 36), Cute.t("열림"), HORIZONTAL_ALIGNMENT_RIGHT, 140, 26, Color(0.2, 0.55, 0.5))


# ------------------------------------------------------------------ 배지
var _badge_rows: Control
var _show_bar: Control
var _badge_sub: Label
var _pending := ""    # 진열대가 가득 찼을 때 올리려고 고른 배지


func _build_badges(host: Control) -> void:
	_pending = ""
	var sub := Label.new()
	sub.name = "Sub"
	sub.position = Vector2(0, 160)
	sub.size = Vector2(720, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 26, Color(0.45, 0.4, 0.55), Color.WHITE, 5)
	host.add_child(sub)
	_badge_sub = sub
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 364)
	scroll.size = Vector2(720, 790)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)
	_badge_rows = Control.new()
	scroll.add_child(_badge_rows)
	var y := 4.0
	for g in Badges.GROUPS:
		var r := BadgeRow.new()
		r.group = g
		r.position = Vector2(20, y)
		r.size = Vector2(680, 178)
		r.toggled.connect(_on_badge_toggle)
		_badge_rows.add_child(r)
		y += 186.0
	_badge_rows.custom_minimum_size = Vector2(720, y + 8.0)
	Cute.touch_scroll(scroll)
	_refresh_badges()


## 탭을 다시 짓지 않고(스크롤이 맨 위로 튀지 않게) 진열대와 안내문, 표시만 새로 그려요
func _refresh_badges() -> void:
	if _badge_sub == null or not is_instance_valid(_badge_sub):
		return
	if _pending != "":
		_badge_sub.text = "가득 찼어요! 바꿀 칸을 눌러요 (다시 누르면 취소)"
		_badge_sub.add_theme_color_override("font_color", Color(0.9, 0.4, 0.05))
	else:
		_badge_sub.text = "메달을 눌러 진열대(3개)에 올리고, 칸을 누르면 빼요"
		_badge_sub.add_theme_color_override("font_color", Color(0.45, 0.4, 0.55))
	Cute.fit_width(_badge_sub, 690.0, 0.6)
	if _show_bar != null and is_instance_valid(_show_bar):
		_show_bar.get_parent().remove_child(_show_bar)
		_show_bar.queue_free()
	_show_bar = ShowBar.new()
	_show_bar.name = "ShowBar"
	_show_bar.swap_mode = _pending != ""
	_show_bar.position = Vector2(20, 204)
	_show_bar.size = Vector2(680, 150)
	_show_bar.slot_pressed.connect(_on_show_slot)
	_badge_sub.get_parent().add_child(_show_bar)
	for r in _badge_rows.get_children():
		r.pending = _pending
		r.queue_redraw()


func _on_show_slot(i: int) -> void:
	var ids := Badges.showcase()
	if i >= ids.size():
		return
	Sound.play("click", 1.0, 0.0)
	if _pending != "":
		Badges.replace_show(String(ids[i]), _pending)
		_pending = ""
	else:
		Badges.toggle_show(String(ids[i]))
	_refresh_badges()


func _on_badge_toggle(id: String) -> void:
	Sound.play("click", 1.0, 0.0)
	if _pending == id:
		_pending = ""
	elif not Badges.showcase().has(id) and Badges.showcase().size() >= Badges.SHOW_MAX:
		_pending = id    # 가득 참: 어느 칸과 바꿀지 물어봐요
	else:
		_pending = ""
		Badges.toggle_show(id)
	_refresh_badges()


class ShowBar extends Control:
	signal slot_pressed(i: int)
	var swap_mode := false

	func _ready() -> void:
		var ids := Badges.showcase()
		for i in Badges.SHOW_MAX:
			var btn := Button.new()
			btn.flat = true
			btn.name = "Slot_%d" % i
			btn.position = Vector2(20 + i * 200, 6)
			btn.size = Vector2(200, 138)
			btn.disabled = i >= ids.size()
			btn.pressed.connect(func() -> void: slot_pressed.emit(i))
			if i < ids.size():
				var b := Badges.get_badge(String(ids[i]))
				var v := BadgeModels.make_view(String(b.shape), b.col, Vector2(120, 120))
				v.position = Vector2(60 + i * 200, 22)
				v.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(v)
				if swap_mode:    # 바꿀 칸이 통통 뛰어요
					var tw := create_tween().set_loops()
					tw.tween_property(v, "position:y", 14.0, 0.3)
					tw.tween_property(v, "position:y", 22.0, 0.3)
			add_child(btn)

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 0.96, 0.85)
		sb.set_corner_radius_all(16)
		sb.border_color = Color(1, 0.55, 0.1) if swap_mode else Color(1, 0.75, 0.3)
		sb.set_border_width_all(6 if swap_mode else 4)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var ids := Badges.showcase()
		for i in Badges.SHOW_MAX:
			var cx := 120.0 + i * 200.0
			if i >= ids.size():
				draw_circle(Vector2(cx, 82), 48, Color(0.93, 0.88, 0.8))
				draw_string(FONT, Vector2(cx - 40, 130), Cute.t("빈 칸"), HORIZONTAL_ALIGNMENT_CENTER, 80, 20, Color(0.6, 0.52, 0.45))
			else:
				var nm := String(Badges.get_badge(String(ids[i])).name)
				draw_string(FONT, Vector2(cx - 90, 144), Cute.t(nm), HORIZONTAL_ALIGNMENT_CENTER, 180, Cute.fit_size(FONT, nm, 20, 180, 12), Color(0.4, 0.28, 0.2))
				# 오른쪽 위 빨간 동그라미: 누르면 빠져요 / 바꾸기 모드에선 주황 화살표
				var c := Vector2(cx + 56, 24)
				draw_circle(c, 17, Color(1, 0.55, 0.1) if swap_mode else Color(0.9, 0.3, 0.3))
				if swap_mode:
					draw_string(FONT, Vector2(c.x - 30, c.y + 7), Cute.t("바꿔"), HORIZONTAL_ALIGNMENT_CENTER, 60, 18, Color.WHITE)
				else:
					draw_line(c + Vector2(-7, -7), c + Vector2(7, 7), Color.WHITE, 4.0)
					draw_line(c + Vector2(-7, 7), c + Vector2(7, -7), Color.WHITE, 4.0)


class BadgeRow extends Control:
	signal toggled(id: String)
	var group := {}
	var pending := ""
	var _views := {}

	func _ready() -> void:
		for t in 3:
			var b := Badges.get_badge("%s_%d" % [group.id, t])
			var open := Badges.earned(b)
			var v := BadgeModels.make_view(String(b.shape), b.col, Vector2(130, 110), open)
			v.position = Vector2(186 + t * 160, 30)
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(v)
			_views[String(b.id)] = v
			var btn := Button.new()
			btn.flat = true
			btn.position = Vector2(186 + t * 160, 26)
			btn.size = Vector2(130, 120)
			btn.name = "Badge_%s_%d" % [group.id, t]
			btn.disabled = not open
			btn.pressed.connect(func() -> void: _tap(String(b.id)))
			add_child(btn)

	func _tap(id: String) -> void:
		var v: Control = _views[id]
		v.pivot_offset = v.size * 0.5
		var tw := create_tween()
		tw.tween_property(v, "scale", Vector2(1.25, 1.25), 0.08)
		tw.tween_property(v, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		toggled.emit(id)

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.93, 0.85, 0.8)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := String(group.name)
		draw_string(FONT, Vector2(16, 44), Cute.t(nm), HORIZONTAL_ALIGNMENT_LEFT, 160, Cute.fit_size(FONT, nm, 28, 160, 16), Color(0.35, 0.22, 0.15))
		var tx := String(group.text)
		draw_string(FONT, Vector2(16, 78), Cute.t(tx), HORIZONTAL_ALIGNMENT_LEFT, 160, Cute.fit_size(FONT, tx, 20, 160, 12), Color(0.5, 0.42, 0.38))
		var have := Badges.metric(String(group.key))
		var ht := "%s%s" % [Badges._comma(have), group.unit]
		draw_string(FONT, Vector2(16, 112), Cute.t(ht), HORIZONTAL_ALIGNMENT_LEFT, 160, Cute.fit_size(FONT, ht, 22, 160, 12), Color(0.2, 0.55, 0.5))
		var shows := Badges.showcase()
		for t in 3:
			var b := Badges.get_badge("%s_%d" % [group.id, t])
			var open := Badges.earned(b)
			var x := 186.0 + t * 160.0
			var need := "%s%s" % [Badges._comma(int(b.need)), group.unit]
			var on := shows.has(String(b.id))
			if on:    # 올린 배지: 주황 바탕 + 큰 알약 표시
				var hb := StyleBoxFlat.new()
				hb.bg_color = Color(1, 0.93, 0.72)
				hb.set_corner_radius_all(14)
				hb.border_color = Color(1, 0.55, 0.1)
				hb.set_border_width_all(4)
				draw_style_box(hb, Rect2(x - 8, 4, 146, 162))
			elif pending == String(b.id):
				var pb := StyleBoxFlat.new()
				pb.bg_color = Color(0.85, 0.95, 1)
				pb.set_corner_radius_all(14)
				pb.border_color = Color(0.2, 0.6, 0.9)
				pb.set_border_width_all(4)
				draw_style_box(pb, Rect2(x - 8, 4, 146, 162))
			elif open:
				pass
			draw_string(FONT, Vector2(x - 10, 158), Cute.t(need), HORIZONTAL_ALIGNMENT_CENTER, 150, Cute.fit_size(FONT, need, 20, 150, 12), Color(0.2, 0.55, 0.5) if open else Color(0.55, 0.5, 0.48))
			if on or pending == String(b.id):
				var pill := StyleBoxFlat.new()
				pill.bg_color = Color(1, 0.55, 0.1) if on else Color(0.2, 0.6, 0.9)
				pill.set_corner_radius_all(12)
				draw_style_box(pill, Rect2(x + 8, 0, 114, 28))
				draw_string(FONT, Vector2(x + 8, 22), Cute.t("진열 중" if on else "고른 중"), HORIZONTAL_ALIGNMENT_CENTER, 114, 22, Color.WHITE)
			elif not open:
				var frac := float(Badges.progress(b)) / float(b.need)
				draw_rect(Rect2(x + 10, 128, 110, 8), Color(0.92, 0.88, 0.84))
				draw_rect(Rect2(x + 10, 128, 110.0 * frac, 8), Color(1, 0.75, 0.3))


# ------------------------------------------------------------------ 무대 스티커
func _build_stickers(host: Control) -> void:
	var sub := Label.new()
	sub.name = "Sub"
	sub.text = "칸을 누르면 얻는 방법이 나와요! 판이 끝나면 붙어요."
	sub.name = "Sub"
	sub.position = Vector2(0, 160)
	sub.size = Vector2(720, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 26, Color(0.45, 0.4, 0.55), Color.WHITE, 5)
	Cute.fit_width(sub, 690.0, 0.6)
	host.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 204)
	scroll.size = Vector2(720, 950)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var y := 4.0
	for i in Rules.STAGES.size():
		var r := StickerRow.new()
		r.stage = i
		r.position = Vector2(20, y)
		r.size = Vector2(680, 168)
		r.picked.connect(func(st: int, lv: int, n: int) -> void:
			Sound.play("click", 1.0, 0.0)
			var got := Stickers.has(st, lv, n)
			sub.text = "%s(%s): %s%s" % [Stickers.name_of(st, n), Stickers.LEVELS[lv], Stickers.cond_text(st, lv, n), " (얻었어요!)" if got else ""]
			sub.add_theme_color_override("font_color", Color(0.2, 0.55, 0.5) if got else Color(0.9, 0.4, 0.05))
			Cute.fit_width(sub, 690.0, 0.6))
		rows.add_child(r)
		y += 176.0
	rows.custom_minimum_size = Vector2(720, y + 8.0)
	Cute.touch_scroll(scroll)


class StickerRow extends Control:
	const PALETTE := [Color(0.95, 0.6, 0.25), Color(0.4, 0.75, 0.3), Color(0.45, 0.75, 0.95), Color(0.95, 0.35, 0.2), Color(0.65, 0.4, 0.85), Color(0.85, 0.5, 0.65), Color(0.95, 0.8, 0.25), Color(0.5, 0.8, 0.95), Color(0.35, 0.35, 0.75), Color(0.45, 0.35, 0.55)]
	signal picked(stage: int, lv: int, n: int)
	var stage := 0

	func _ready() -> void:
		var col: Color = PALETTE[stage % PALETTE.size()]
		for lv in 3:
			for n in 3:
				var v := StickerModels.make_view(n, col, lv, Vector2(70, 70), Stickers.has(stage, lv, n))
				v.position = Vector2(14 + lv * 220 + n * 68, 70)
				v.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(v)
				var btn := Button.new()
				btn.flat = true
				btn.name = "Sticker_%d_%d" % [lv, n]
				btn.position = v.position
				btn.size = Vector2(68, 80)
				btn.pressed.connect(func() -> void:
					v.pivot_offset = v.size * 0.5
					var tw := create_tween()
					tw.tween_property(v, "scale", Vector2(1.25, 1.25), 0.08)
					tw.tween_property(v, "scale", Vector2.ONE, 0.14)
					picked.emit(stage, lv, n))
				add_child(btn)

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1)
		sb.set_corner_radius_all(14)
		var all_got := Stickers.count_stage(stage) >= 9
		sb.border_color = Color(0.45, 0.85, 0.6) if all_got else Color(0.93, 0.85, 0.8)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := "%d. %s" % [stage + 1, String(Rules.STAGES[stage].name)]
		draw_string(FONT, Vector2(16, 34), Cute.t(nm), HORIZONTAL_ALIGNMENT_LEFT, 440, Cute.fit_size(FONT, nm, 28, 440, 18), Color(0.35, 0.22, 0.15))
		var cnt := "%d/9" % Stickers.count_stage(stage)
		draw_string(FONT, Vector2(500, 34), cnt, HORIZONTAL_ALIGNMENT_RIGHT, 160, 28, Color(0.2, 0.55, 0.5) if all_got else Color(0.85, 0.5, 0.15))
		for lv in 3:
			var t := "%s %d/3" % [Cute.t(String(Stickers.LEVELS[lv])), Stickers.count_at(stage, lv)]
			draw_string(FONT, Vector2(14 + lv * 220, 62), t, HORIZONTAL_ALIGNMENT_LEFT, 200, 22, Color(0.5, 0.42, 0.38))


# ------------------------------------------------------------------ 똥 모양 스킨
static var _skin_hero := "kid"


func _skin_heroes() -> Array:
	var out: Array = []
	for h in Rules.HEROES:
		if Skins.supports(String(h)):
			out.append(String(h))
	return out


func _build_skins(host: Control) -> void:
	var heroes := _skin_heroes()
	if not heroes.has(_skin_hero):
		_skin_hero = String(heroes[0])
	var idx := heroes.find(_skin_hero)
	# 위쪽: 고른 영웅이 스킨을 입은 3D 모습 + ◀ ▶
	var view := HeroPreview.new()
	view.hid = _skin_hero
	view.position = Vector2(250, 156)
	view.size = Vector2(220, 190)
	view.name = "HeroPreview"
	host.add_child(view)
	for dir in [-1, 1]:
		var a := Cute.button("◀" if dir < 0 else "▶", Vector2(90, 90), 36, Cute.MINT)
		a.name = "Arrow_%d" % dir
		a.position = Vector2(110 if dir < 0 else 520, 206)
		a.size = Vector2(90, 90)
		var to := String(heroes[(idx + dir + heroes.size()) % heroes.size()])
		a.pressed.connect(func() -> void: Sound.play("click", 1.0, 0.0); _skin_hero = to; _open("skin"))
		host.add_child(a)
	var nm := Label.new()
	nm.name = "HeroName"
	nm.text = String(Rules.HEROES[_skin_hero].name)
	nm.position = Vector2(0, 340)
	nm.size = Vector2(720, 36)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(nm, 28, Color(0.35, 0.22, 0.15), Color.WHITE, 5)
	Cute.fit_width(nm, 690.0, 0.6)
	host.add_child(nm)
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 384)
	scroll.size = Vector2(720, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var y := 4.0
	var head1 := Label.new()
	head1.text = "몸 색"
	head1.position = Vector2(24, y)
	head1.size = Vector2(600, 36)
	Cute.style_label(head1, 28, Color(0.85, 0.4, 0.15), Color.WHITE, 6)
	rows.add_child(head1)
	y += 42.0
	y = _skin_grid(rows, "color", y)
	var head2 := Label.new()
	head2.text = "장식 모양"
	head2.position = Vector2(24, y)
	head2.size = Vector2(600, 36)
	Cute.style_label(head2, 28, Color(0.85, 0.4, 0.15), Color.WHITE, 6)
	rows.add_child(head2)
	y += 42.0
	y = _skin_grid(rows, "deco", y)
	# 나올 확률 공개: 스크롤 밖 고정 칸이라 아래가 잘리지 않아요
	var odds := Label.new()
	odds.name = "Odds"
	odds.text = "보스를 물리칠 때 가끔 나와요 (돈으로 살 수 없어요)\n" + "\n".join(Skins.odds_lines())
	odds.position = Vector2(20, 908)
	odds.size = Vector2(680, 250)
	odds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(odds, 22, Color(0.45, 0.4, 0.55))
	host.add_child(odds)
	rows.custom_minimum_size = Vector2(720, y + 10.0)
	Cute.touch_scroll(scroll)


func _skin_grid(rows: Control, kind: String, y0: float) -> float:
	var i := 0
	for sk in Skins.LIST:
		if String(sk.kind) != kind:
			continue
		var c := SkinCard.new()
		c.skin = sk
		c.hid = _skin_hero
		c.position = Vector2(20 + (i % 3) * 228, y0 + (i / 3) * 176)
		c.size = Vector2(216, 166)
		c.chosen.connect(func(id: String) -> void: Sound.play("click", 1.0, 0.0); Skins.toggle(_skin_hero, id); _open("skin"))
		rows.add_child(c)
		i += 1
	return y0 + ceil(i / 3.0) * 176.0 + 10.0


class HeroPreview extends Control:
	var hid := "kid"

	func _ready() -> void:
		var box := SubViewportContainer.new()
		box.stretch = true
		box.size = size
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_2X
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		box.add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.8, 0.75, 0.7)
		env.environment.ambient_light_energy = 0.5
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, -30, 0)
		vp.add_child(sun)
		var cam := Camera3D.new()
		cam.fov = 30.0
		vp.add_child(cam)
		if hid == "ddonggun" or hid == "ddongyeon":
			cam.look_at_from_position(Vector3(0, 2.2, 7.4), Vector3(0, 1.3, 0), Vector3.UP)
		else:
			cam.look_at_from_position(Vector3(0, 1.9, 5.6), Vector3(0, 1.08, 0), Vector3.UP)
		var hero := HeroModels.make_dressed(hid)
		hero.rotation.y = -0.4
		vp.add_child(hero)
		add_child(box)


class SkinCard extends Control:
	signal chosen(id: String)
	var skin := {}
	var hid := "kid"

	func _ready() -> void:
		var own := Skins.owned(String(skin.id))
		var v := SkinModels.make_view(skin, Vector2(100, 100), own)
		v.position = Vector2(58, 4)
		add_child(v)
		var b := Button.new()
		b.flat = true
		b.size = size
		b.name = "Skin_" + String(skin.id)
		b.disabled = not own
		b.pressed.connect(func() -> void: chosen.emit(String(skin.id)))
		add_child(b)

	func _draw() -> void:
		var own := Skins.owned(String(skin.id))
		var on := Skins.equipped(hid, String(skin.kind)) == String(skin.id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1) if own else Color(0.93, 0.91, 0.9)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.45, 0.85, 0.6) if on else Skins.GRADE_COLORS[int(skin.grade)].lightened(0.2)
		sb.set_border_width_all(4 if on else 3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := String(skin.name) if own else "???"
		draw_string(FONT, Vector2(8, 118), Cute.t(nm), HORIZONTAL_ALIGNMENT_CENTER, 200, Cute.fit_size(FONT, nm, 22, 200, 13), Color(0.35, 0.22, 0.15) if own else Color(0.55, 0.52, 0.55))
		var tag := Cute.t(String(Skins.GRADES[int(skin.grade)]))
		if on:
			tag = Cute.t("끼는 중")
		draw_string(FONT, Vector2(8, 138), tag, HORIZONTAL_ALIGNMENT_CENTER, 200, 17, Color(0.2, 0.55, 0.5) if on else Skins.GRADE_COLORS[int(skin.grade)].darkened(0.2))
		if own and skin.has("fx"):    # 몸 색 효과 (2026-12-15)
			var ft := Skins.fx_text(skin)
			draw_string(FONT, Vector2(6, 158), ft, HORIZONTAL_ALIGNMENT_CENTER, 204, Cute.fit_size(FONT, ft, 17, 204, 10), Color(0.75, 0.38, 0.1))
