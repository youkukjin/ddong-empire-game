extends Control
## 똥 옷장 (2026-11-28 사용자: "똥전을 모아서 아이템도 착용할 수 있으면").
## 모자·신발·장신구를 똥전으로 사서 한 칸에 하나씩 끼워요. 위에 지금 고른 똥이 끼운 모습으로 보여요.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Daily := preload("res://scripts/daily_missions.gd")
const StarBadge := preload("res://scripts/star_badge.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const Stamina := preload("res://scripts/stamina.gd")
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")

const BG := Color(1.0, 0.969, 0.91)    # 2026-11-29 사용자 "UI 귀엽고 깔끔하게": 밝은 크림 바탕 (메뉴와 같게)
const SHELF := Color(1, 1, 1)
const CREAM := Color(0.43, 0.26, 0.17)    # 글자 (코코아색)
const GOLD := Color(1.0, 0.72, 0.3)

var coin_label: Label
var _odds_note: Label
const SRC_SHORT := {"mid": "중간 보스", "final": "마지막 보스", "high": "6무대 보스", "hard_mid": "어려움에서", "hard_final": "어려움에서", "hell_mid": "지옥에서", "hell_final": "지옥에서"}
var _set_box: Control    # 세트 안내 (맞춘 벌 수와 덤 효과)
var _rows: Control    # 옷 줄이 담기는 스크롤 안쪽 (어려움 전용 옷이 늘어서 스크롤)
var buttons: Dictionary = {}     # id -> Button
var ups: Dictionary = {}         # id -> 강화 Button
var hero: Node3D
var hid := "kid"
## 캐릭터 고르기 창 안에 띄울 때 (2026-11-29 사용자: "똥옷장도 캐릭터창에서 고를 수 있게")
var overlay := false
var target_hero := ""
signal closed
signal switch_hero(to_id: String)


func _ready() -> void:
	if not overlay:
		ScreenMode.portrait(get_tree())
		ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤
	Sound.ensure()
	Save.migrate_equip_split(Rules.retired_equip())    # 공용 장비는 똥전으로 돌려줘요 (한 번)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	bg.queue_free()
	Cute.paper(self)
	var title := Label.new()
	title.text = "똥 옷장"
	title.position = Vector2(0, 20)
	title.size = Vector2(720, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 56, Color(0.93, 0.42, 0.55), Color(1, 1, 1), 12)
	add_child(title)
	Cute.fit_width(title, 360)    # '옷 확률' 단추(오른쪽 위)와 겹치지 않게 (영어는 글이 길어요)
	coin_label = Label.new()
	coin_label.position = Vector2(0, 84)
	coin_label.size = Vector2(720, 44)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(coin_label, 32, Color(0.88, 0.55, 0.1), Color(1, 1, 1), 8)
	add_child(coin_label)
	_odds_note = coin_label
	var odds := Cute.button("옷 확률", Vector2(150, 56), 24, Color(0.55, 0.6, 0.95))
	odds.name = "Btn_옷확률"
	odds.position = Vector2(540, 24)
	odds.pressed.connect(_show_odds)
	add_child(odds)
	hid = target_hero if target_hero != "" else Save.survivor_hero()
	if not Save.hero_unlocked(hid, int(Rules.HEROES.get(hid, {"cost": 0}).cost)):
		hid = "kid"
	# 2026-11-30 주인님 "옷장도 겹쳐": 캐릭터 그림이 아래 이름 글씨와 겹치지 않게 칸을 줄였어요
	var view := _hero_view(Vector2(210, 172))
	view.position = Vector2(255, 126)
	add_child(view)
	# 캐릭터마다 따로 입혀요: ◀ ▶로 열린 캐릭터를 바꿔요 (바꾼 캐릭터로 서바이버를 해요)
	var name_l := Label.new()
	name_l.text = "%s 옷장" % String(Rules.HEROES[hid].name)
	name_l.position = Vector2(0, 300)
	name_l.size = Vector2(720, 36)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(name_l, 26, Color(0.2, 0.6, 0.25), Color(1, 1, 1), 6)
	add_child(name_l)
	var open_heroes: Array = []
	for h in Rules.HEROES:
		if Save.hero_unlocked(String(h), int(Rules.HEROES[h].cost)):
			open_heroes.append(String(h))
	for side in [-1, 1]:
		var arrow := Cute.button("◀" if side < 0 else "▶", Vector2(90, 130), 40, Cute.MINT)
		arrow.name = "Btn_캐릭터" + ("앞" if side < 0 else "뒤")
		arrow.position = Vector2(140 if side < 0 else 490, 160)
		arrow.disabled = open_heroes.size() < 2
		var to: String = open_heroes[posmod(open_heroes.find(hid) + int(side), maxi(open_heroes.size(), 1))] if not open_heroes.is_empty() else hid
		arrow.pressed.connect(func() -> void:
			if overlay:
				switch_hero.emit(to)    # 창 안에서 캐릭터만 바꿔요
			else:
				Save.set_survivor_hero(to)
				get_tree().reload_current_scene())
		add_child(arrow)
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 338)
	scroll.size = Vector2(720, 822)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_rows = Control.new()
	scroll.add_child(_rows)
	var y := 0.0
	if Remote.on("sets") and Rules.set_of_hero(hid) != "":    # 세트 안내 칸 (2026-12-06 개그 세트)
		_set_box = SetBox.new()
		_set_box.name = "SetBox"
		_set_box.position = Vector2(20, 0)
		_set_box.size = Vector2(680, 128)
		_rows.add_child(_set_box)
		y = 138.0
	for slot in Rules.EQUIP_SLOTS:
		var head := Label.new()
		head.text = String(Rules.EQUIP_SLOTS[slot])
		head.position = Vector2(0, y)
		head.size = Vector2(720, 30)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Cute.style_label(head, 26, CREAM.darkened(0.2))
		_rows.add_child(head)
		y += 32.0
		for id in Rules.EQUIP:
			if Rules.EQUIP[id].slot == slot and Rules.equip_fits(String(id), hid):    # 지금 똥이 낄 수 있는 것만
				_row(String(id), Vector2(20, y))
				y += 46.0
	_rows.custom_minimum_size = Vector2(720, y + 8.0)
	Cute.touch_scroll(scroll)
	var play := Cute.button("서바이버 시작!", Vector2(400, 90), 32, Color(1, 0.72, 0.25))
	play.name = "Btn_시작"
	play.position = Vector2(20, 1170)
	play.pressed.connect(func() -> void: Stamina.gate(self, func() -> void: get_tree().change_scene_to_file(SURVIVOR_SCENE)))
	add_child(play)
	var back := Cute.button("뒤로", Vector2(260, 90), 30, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(440, 1170)
	back.pressed.connect(func() -> void:
		if overlay:
			closed.emit()
			queue_free()
		else:
			get_tree().change_scene_to_file(SELECT_SCENE))
	add_child(back)
	_refresh()


func _row(id: String, pos: Vector2) -> void:
	var row := EquipRow.new()
	row.id = id
	row.position = pos
	row.size = Vector2(680, 44)
	_rows.add_child(row)
	var b := Cute.button("", Vector2(170, 42), 22, GOLD)
	b.name = "Equip_" + id
	b.custom_minimum_size = Vector2(124, 42)
	b.size = Vector2(124, 42)
	b.position = Vector2(554, 1)
	b.pressed.connect(_press.bind(id))
	row.add_child(b)
	buttons[id] = b
	var u := Cute.button("", Vector2(112, 42), 20, Color(0.55, 0.6, 0.95))
	u.name = "Up_" + id
	u.custom_minimum_size = Vector2(112, 42)
	u.size = Vector2(112, 42)
	u.position = Vector2(436, 1)
	u.pressed.connect(_up.bind(id))
	row.add_child(u)
	ups[id] = u


func _press(id: String) -> void:
	var e: Dictionary = Rules.EQUIP[id]
	var slot := String(e.slot)
	if not Save.equip_owned(id):
		Sound.play("hurt", 1.2, -6.0)    # 옷은 살 수 없고 보스에게서만 나와요 (2026-12-06)
		_odds_note.text = "%s: %s를 물리치면 가끔 나와요" % [String(e.name), Rules.outfit_source_text(id)]
		return
	elif Save.equipped(slot, hid) == id:
		Save.set_equipped(slot, "", hid)      # 벗기
		Sound.play("swing", 1.2, -6.0)
	else:
		Save.set_equipped(slot, id, hid)
		Sound.play("power", 1.3, -6.0)
	_refresh()


## 옷 강화: 똥전으로 한 단계 (끝이면 안 돼요)
func _up(id: String) -> void:
	var lv := Save.equip_level(id)
	var cost := Rules.outfit_up_cost(id, lv)
	if not Save.equip_owned(id) or cost <= 0:
		return
	if Save.buy_equip_up(id, cost):
		Daily.bump("outfit")
		Sound.play("power", 1.4, -6.0)
	else:
		Sound.play("hurt", 1.2, -6.0)
		_odds_note.text = "똥전이 모자라요 (%d 필요)" % cost
		return
	_refresh()


## 옷 확률 창: 어디서 얼마나 나오는지 (원격 설정 숫자 그대로)
func _show_odds() -> void:
	Sound.play("click", 0.9, -6.0)
	var dim := ColorRect.new()
	dim.name = "OddsPanel"
	dim.color = Color(0.12, 0.07, 0.12, 0.8)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP    # 뒤 옷장이 눌리지 않게
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# 2026-12-06 주인님 "잘 안 보인다": 바탕 없는 Panel이라 뒤 옷장이 비쳤어요 → 불투명 크림 카드
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Cute.panel_style())
	box.set_anchors_preset(Control.PRESET_CENTER)    # 긴 폰·짧은 폰 모두 가운데
	box.offset_left = -330
	box.offset_right = 330
	box.offset_top = -400
	box.offset_bottom = 400
	dim.add_child(box)
	var l := Label.new()
	l.position = Vector2(36, 32)
	l.size = Vector2(588, 600)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = "옷은 살 수 없고 보스를 물리치면 땅에 떨어져요 (주워야 해요)\n아직 못 가진 이 똥의 옷만 나와요\n\n중간 보스 한 마리: %d%%\n   일반·고급 옷\n마지막 보스(대마왕·드래곤): %d%%\n   희귀·영웅 옷\n무대 6번부터 마지막 보스: %d%%\n   전설 옷\n\n어려움 전용 옷 (어려움에서만):\n중간 보스 %s%%: 모자·장갑·신발\n마지막 보스 %s%%: 갑옷·목걸이\n\n지옥 전용 옷 (지옥에서만, 전부 전설):\n중간 보스 %s%%: 모자·장갑·신발\n마지막 보스 %s%%: 갑옷·목걸이\n\n칸: 모자·장갑·신발·갑옷·목걸이 / 레이드에서는 안 나와요" % [roundi(Remote.num("outfit_p_mid") * 100.0), roundi(Remote.num("outfit_p_final") * 100.0), roundi(Remote.num("outfit_p_high") * 100.0), _pct1(Remote.num("outfit_p_hard_mid") * Remote.num("hard_drop_mult")), _pct1(Remote.num("outfit_p_hard_final") * Remote.num("hard_drop_mult")), _pct1(Remote.num("outfit_p_hell_mid") * Remote.num("hell_drop_mult")), _pct1(Remote.num("outfit_p_hell_final") * Remote.num("hell_drop_mult"))]
	Cute.style_label(l, 28, CREAM)
	Cute.fit_wrap(l, 600.0)    # 영어는 길어서 창 안에 들어갈 때까지 줄여요
	l.size = Vector2(588, 600)
	box.add_child(l)
	var ok := Cute.button("닫기", Vector2(240, 80), 30, Cute.CARAMEL)
	ok.position = Vector2(210, 676)
	ok.pressed.connect(dim.queue_free)
	box.add_child(ok)


func _pct1(v: float) -> String:
	return str(snappedf(v * 100.0, 0.1)).trim_suffix(".0")


func current_equip() -> Array:
	var out: Array = []
	for slot in Rules.EQUIP_SLOTS:
		var eid := Save.equipped(slot, hid)
		if eid != "" and Save.equip_owned(eid) and Rules.equip_fits(eid, hid):
			out.append(eid)
	return out


func _refresh() -> void:
	if _set_box:
		_set_box.update_for(hid, current_equip())
	coin_label.text = "똥전 %d  ·  옷은 보스에게서 나와요" % Save.survivor_coins()
	for id in buttons:
		var b: Button = buttons[id]
		var e: Dictionary = Rules.EQUIP[id]
		var row: EquipRow = b.get_parent()
		row.owned = Save.equip_owned(id)
		row.worn = Save.equipped(String(e.slot), hid) == id and row.owned
		if row.worn:
			b.text = "끼는 중"
			Cute.style_button(b, Cute.MINT, 22)
		elif row.owned:
			b.text = "끼우기"
			Cute.style_button(b, GOLD, 22)
		else:
			b.text = SRC_SHORT.get(Rules.outfit_source(id), "무대 보스")    # 살 수 없어요: 어디서 나오는지 보여 줘요
			Cute.style_button(b, Color(0.78, 0.75, 0.72), 22)
		var u: Button = ups[id]
		var lv := Save.equip_level(id)
		var cost := Rules.outfit_up_cost(id, lv)
		row.lv = lv
		row.stars = Save.equip_dup(id)
		u.visible = row.owned
		if cost <= 0:
			u.text = "최고!"
			u.disabled = true
		else:
			u.text = "강화 %d" % cost
			u.disabled = Save.survivor_coins() < cost

		row.queue_redraw()
	if hero:
		HeroModels.apply_gear(hero, {"equip": current_equip()})


## 지금 고른 똥이 장비를 끼운 모습 (살짝 좌우로 돌아요)
func _hero_view(size: Vector2) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size = size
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
	env.environment.ambient_light_color = Color(0.8, 0.75, 0.7)
	env.environment.ambient_light_energy = 0.5
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	if hid == "ddonggun" or hid == "ddongyeon":    # 키가 커서 모자가 잘리지 않게 조금 멀리서 봐요
		cam.look_at_from_position(Vector3(0, 2.2, 7.2), Vector3(0, 1.3, 0), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(0, 1.9, 5.6), Vector3(0, 1.08, 0), Vector3.UP)
	hero = HeroModels.make(hid)
	vp.add_child(hero)
	var tw := hero.create_tween().set_loops()
	tw.tween_property(hero, "rotation:y", 0.7, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hero, "rotation:y", -0.7, 1.6).set_trans(Tween.TRANS_SINE)
	return box


## 세트 안내 칸: 세트 이름, 입은 벌 수, 3벌·5벌 덤 효과 (맞춘 단계는 초록)
class SetBox extends Control:
	var sid := ""
	var count := 0
	var worn: Array = []

	func update_for(h: String, eq: Array) -> void:
		sid = Rules.set_of_hero(h)
		worn = eq
		count = 0
		for pc in Rules.OUTFIT_SETS[sid].pieces:
			if eq.has(pc):
				count += 1
		queue_redraw()

	func _draw() -> void:
		if sid == "":
			return
		var st: Dictionary = Rules.OUTFIT_SETS[sid]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.95, 0.78) if count < 3 else Color(0.82, 0.96, 0.82)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.95, 0.75, 0.3) if count < 3 else Color(0.4, 0.8, 0.5)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var head := "%s  %d/5벌" % [String(st.name), count]
		draw_string_outline(FONT, Vector2(14, 34), Cute.t(head), HORIZONTAL_ALIGNMENT_LEFT, 650, 30, 6, Color(1, 1, 1))
		draw_string(FONT, Vector2(14, 34), Cute.t(head), HORIZONTAL_ALIGNMENT_LEFT, 650, 30, Color(0.85, 0.4, 0.15))
		var c3 := Color(0.15, 0.55, 0.3) if count >= 3 else Color(0.55, 0.45, 0.4)
		var c5 := Color(0.15, 0.55, 0.3) if count >= 5 else Color(0.55, 0.45, 0.4)
		var t3 := "3벌: " + Rules.fx_text(st.fx3)
		var t5 := "5벌: " + Rules.fx_text(st.fx5) + "  (" + String(st.gag) + ")"
		draw_string(FONT, Vector2(14, 66), Cute.t(t3), HORIZONTAL_ALIGNMENT_LEFT, 650, Cute.fit_size(FONT, t3, 24, 650, 16), c3)
		draw_string(FONT, Vector2(14, 96), Cute.t(t5), HORIZONTAL_ALIGNMENT_LEFT, 650, Cute.fit_size(FONT, t5, 24, 650, 14), c5)
		var names: Array = []
		for pc in st.pieces:
			names.append(String(Rules.EQUIP[pc].name))
		var t6 := "필요한 옷: " + ", ".join(names)
		draw_string(FONT, Vector2(14, 120), Cute.t(t6), HORIZONTAL_ALIGNMENT_LEFT, 655, Cute.fit_size(FONT, t6, 22, 655, 14), Color(0.5, 0.4, 0.35))


class EquipRow extends Control:
	var id := ""
	var owned := false
	var worn := false
	var lv := 0
	var stars := 0    # 같은 옷을 또 얻은 별 (5개마다 노란 별 -> 보라 별 -> 무지개 별)

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = SHELF if not worn else SHELF.lerp(Color(0.4, 0.75, 0.55), 0.3)
		sb.set_corner_radius_all(12)
		sb.border_color = Color(0.93, 0.85, 0.8) if not worn else Color(0.45, 0.85, 0.6)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var e: Dictionary = Rules.EQUIP[id]
		var mine := String(e.get("hero", "")) != ""
		var gr: Dictionary = Rules.OUTFIT_GRADES[Rules.outfit_grade(id)]
		var nc: Color = gr.color.darkened(0.2)    # 이름 빛깔 = 등급 (룬처럼)
		# 2026-11-30 주인님 "글씨가 너무 작다": 이름 28, 효과 글씨 24 안팎 (칸에 맞게 조금 줄어들 수 있어요)
		var label := String(e.name) + (" +%d" % lv if lv > 0 else "")    # 강화한 옷은 이름 뒤에 단계
		var nx := 14.0
		if stars > 0:
			var ti: Array = StarBadge.tier_of(stars)
			StarBadge.draw(self, Vector2(22, 22), 13.0, int(ti[0]))
			draw_string(FONT, Vector2(18, 28), str(ti[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.25, 0.1, 0.05))
			nx = 40.0
		var ns := Cute.fit_size(FONT, label, 28, 176 - (nx - 14.0), 20)
		draw_string_outline(FONT, Vector2(nx, 34), Cute.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, ns, 5, Color(1, 1, 1))
		draw_string(FONT, Vector2(nx, 34), Cute.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, ns, nc)
		var dtxt := Rules.outfit_desc(id, lv)    # 지금 단계의 효과
		var ds := Cute.fit_size(FONT, dtxt, 24, 220, 16)
		draw_string(FONT, Vector2(198, 33), Cute.t(dtxt), HORIZONTAL_ALIGNMENT_LEFT, -1, ds, Color(0.2, 0.55, 0.5))
