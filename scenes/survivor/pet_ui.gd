extends Control
## 펫 창 (2026-12-19 오빠 "펫 뽑기·펫 바꾸기"): 뽑기(똥전/광고)·확률 공개·가진 펫 바꾸기를 한 창에서 해요.
## 끼운 펫은 영웅 옆을 따라다니며 능력치를 더해요. 닫으면 closed 신호.

signal closed

const Sound := preload("res://scripts/audio/sound.gd")
const Cute := preload("res://scripts/art/cute.gd")
const Save := preload("res://scripts/save_data.gd")
const Pets := preload("res://scripts/pets.gd")
const PetModels := preload("res://scripts/view3d/pet_models.gd")
const Ads := preload("res://scripts/ads.gd")
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const GOLD := Color(1.0, 0.72, 0.3)

var rng := RandomNumberGenerator.new()
var _body: Control
var _box: Panel
var _busy := false


static func open(parent: Node) -> Control:
	var ui = load("res://scenes/survivor/pet_ui.gd").new()
	ui.name = "PetUI"
	parent.add_child(ui)
	return ui


func _ready() -> void:
	rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Cute.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	Cute.input_shield.call_deferred(self)
	_box = Panel.new()
	_box.position = Vector2(8, 80)
	_box.size = Vector2(704, 1100)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1)
	sb.set_corner_radius_all(22)
	sb.border_color = GOLD
	sb.set_border_width_all(5)
	_box.add_theme_stylebox_override("panel", sb)
	add_child(_box)
	_body = Control.new()
	_body.name = "Body"
	_body.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_body)
	var close := Cute.button("닫기", Vector2(240, 66), 32, Color(0.6, 0.6, 0.65))
	close.name = "Btn_닫기"
	close.position = Vector2(232, 1022)
	close.pressed.connect(_close)
	_box.add_child(close)
	_build()


func _label(text: String, pos: Vector2, sz: Vector2, fs: int, col: Color, name := "") -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if name != "":
		l.name = name
	Cute.style_label(l, fs, col, Color(1, 1, 1), 6)
	Cute.fit_width(l, sz.x, 0.55)
	_body.add_child(l)
	return l


func _build() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_label("똥 펫", Vector2(0, 10), Vector2(704, 56), 40, Color(0.93, 0.42, 0.55))
	var eq := Pets.equipped()
	var view_id := eq if eq != "" else "chick"
	var v := PetModels.make_view(view_id, Vector2(230, 190), eq != "")
	v.name = "EquippedView"
	v.position = Vector2(237, 62)
	_body.add_child(v)
	var info := "펫이 없어요. 뽑기로 만나요!"
	if eq != "":
		var p := Pets.get_pet(eq)
		info = "%s Lv%d  %s" % [String(p.name), Pets.level(eq), Pets.fx_text(p, Pets.level(eq))]
	_label(info, Vector2(20, 254), Vector2(664, 40), 21, Color(0.2, 0.55, 0.5), "EquippedInfo")
	_label("내 똥전 %s   모은 펫 %d/%d" % [_num(Save.survivor_coins()), Pets.owned_count(), Pets.LIST.size()], Vector2(20, 296), Vector2(664, 40), 26, Color(0.75, 0.38, 0.1), "CoinInfo")
	var paid := Cute.button("똥전 뽑기 (%s)" % _num(Pets.cost()), Vector2(330, 76), 30, Color(0.95, 0.6, 0.25))
	paid.name = "Btn_똥전뽑기"
	paid.position = Vector2(20, 342)
	paid.size = Vector2(330, 76)
	paid.disabled = Save.survivor_coins() < Pets.cost()
	paid.pressed.connect(_pull_paid)
	_body.add_child(paid)
	var ad := Cute.button("광고 뽑기 (오늘 %d/%d)" % [Pets.ad_left(), int(Remote_num("pet_ad_daily"))], Vector2(330, 76), 28, Color(0.35, 0.65, 0.9))
	ad.name = "Btn_광고뽑기"
	ad.position = Vector2(354, 342)
	ad.size = Vector2(330, 76)
	ad.disabled = Pets.ad_left() <= 0 or not Ads.available()
	ad.pressed.connect(_pull_ad)
	_body.add_child(ad)
	var odds := Cute.button("확률 보기", Vector2(200, 54), 26, Color(0.55, 0.5, 0.7))
	odds.name = "Btn_확률"
	odds.position = Vector2(252, 426)
	odds.size = Vector2(200, 54)
	odds.pressed.connect(_show_odds)
	_body.add_child(odds)
	_label("누르면 그 펫으로 바꿔요. 한 번 더 누르면 빼요", Vector2(20, 484), Vector2(664, 34), 22, Color(0.45, 0.4, 0.4), "Note")
	var scroll := ScrollContainer.new()
	scroll.name = "PetScroll"
	scroll.position = Vector2(6, 522)
	scroll.size = Vector2(692, 494)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var i := 0
	for p in Pets.LIST:
		var c := PetCard.new()
		c.pet = p
		c.position = Vector2(8 + (i % 3) * 226, 6 + (i / 3) * 190)
		c.size = Vector2(216, 180)
		c.chosen.connect(_equip)
		rows.add_child(c)
		i += 1
	rows.custom_minimum_size = Vector2(692, 6 + ceil(i / 3.0) * 190.0 + 10.0)
	Cute.touch_scroll(scroll)


func Remote_num(key: String) -> float:
	return load("res://scripts/remote_config.gd").num(key)


func _num(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out


func _equip(id: String) -> void:
	Sound.play("click", 1.1, -6.0)
	var keep := 0.0
	var sc := _body.get_node_or_null("PetScroll") as ScrollContainer
	if sc:
		keep = sc.scroll_vertical
	Pets.toggle(id)
	_build()
	var sc2 := _body.get_node_or_null("PetScroll") as ScrollContainer
	if sc2:
		sc2.set_deferred("scroll_vertical", int(keep))


func _pull_paid() -> void:
	if _busy:
		return
	var res := Pets.pull_paid(rng)
	if res.is_empty():
		return
	Sound.play("click", 1.2, -4.0)
	_build()
	_show_result(res)


func _pull_ad() -> void:
	if _busy or Pets.ad_left() <= 0:
		return
	_busy = true
	Ads.show_rewarded(self, "pet", func(ok: bool) -> void:
		_busy = false
		if not ok or not is_inside_tree():
			return
		var res := Pets.pull_ad(rng)
		if res.is_empty():
			return
		_build()
		_show_result(res))


## 뽑은 결과 창: 3D 펫이 크게 나와요
func _show_result(res: Dictionary) -> void:
	var old := _box.get_node_or_null("Result")
	if old:
		old.queue_free()
	var p := Pets.get_pet(String(res.id))
	var layer := Control.new()
	layer.name = "Result"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.05, 0.15, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var card := Panel.new()
	card.position = Vector2(92, 250)
	card.size = Vector2(520, 560)
	var gc: Color = Pets.GRADE_COLORS[int(p.grade)]
	card.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.98, 0.92), 30, gc, 8))
	layer.add_child(card)
	var v := PetModels.make_view(String(res.id), Vector2(320, 270), true)
	v.name = "ResultView"
	v.position = Vector2(100, 70)
	card.add_child(v)
	var head := Label.new()
	head.name = "ResultHead"
	head.text = "새 친구예요!" if bool(res.new) else ("Lv %d (최고)" % int(res.lv) if int(res.refund) > 0 else "Lv %d 로 올랐어요!" % int(res.lv))
	head.position = Vector2(0, 10)
	head.size = Vector2(520, 56)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 38, Color(0.93, 0.42, 0.55), Color.WHITE, 8)
	Cute.fit_width(head, 500.0, 0.6)
	card.add_child(head)
	var nm := Label.new()
	nm.name = "ResultName"
	nm.text = "%s  %s" % [String(Pets.GRADES[int(p.grade)]), String(p.name)]
	nm.position = Vector2(0, 346)
	nm.size = Vector2(520, 50)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(nm, 36, gc.darkened(0.25), Color.WHITE, 8)
	Cute.fit_width(nm, 500.0, 0.6)
	card.add_child(nm)
	var sub := Label.new()
	sub.name = "ResultSub"
	sub.text = Pets.fx_text(p, int(res.lv))
	if int(res.refund) > 0:
		sub.text = "이미 최고 Lv 라서 똥전 %s 을 돌려받았어요" % _num(int(res.refund))
	sub.position = Vector2(20, 400)
	sub.size = Vector2(480, 50)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 26, Color(0.45, 0.4, 0.4), Color.WHITE, 5)
	Cute.fit_width(sub, 480.0, 0.5)
	card.add_child(sub)
	var ok := Cute.button("좋아요", Vector2(220, 70), 32, Color(0.95, 0.6, 0.25))
	ok.name = "Btn_좋아요"
	ok.position = Vector2(150, 468)
	ok.size = Vector2(220, 70)
	ok.pressed.connect(func() -> void: layer.queue_free())
	card.add_child(ok)


## 확률 창 (등급 확률·펫마다 확률·규칙을 숨김없이 보여요)
func _show_odds() -> void:
	var old := _box.get_node_or_null("Odds")
	if old:
		old.queue_free()
	var layer := Control.new()
	layer.name = "Odds"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.05, 0.15, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var card := Panel.new()
	card.position = Vector2(40, 230)
	card.size = Vector2(624, 640)
	card.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.98, 0.92), 30, GOLD, 8))
	layer.add_child(card)
	var title := Label.new()
	title.text = "펫 뽑기 확률"
	title.position = Vector2(0, 14)
	title.size = Vector2(624, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 38, Color(0.93, 0.42, 0.55), Color.WHITE, 8)
	card.add_child(title)
	var lines: Array = Pets.odds_lines()
	lines.append("")
	lines.append("뽑기 1번: 똥전 %s 또는 광고 (하루 %d번)" % [_num(Pets.cost()), int(Remote_num("pet_ad_daily"))])
	lines.append("같은 펫이 또 나오면 Lv +1 (최고 Lv %d)" % Pets.MAX_LV)
	lines.append("최고 Lv 에서 또 나오면 똥전 %s 돌려줘요" % _num(int(Remote_num("pet_max_refund"))))
	var t := Label.new()
	t.name = "OddsText"
	t.text = "\n".join(lines)
	t.position = Vector2(26, 84)
	t.size = Vector2(572, 460)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(t, 27, Color(0.35, 0.22, 0.15), Color.WHITE, 4)
	card.add_child(t)
	var ok := Cute.button("닫기", Vector2(220, 70), 32, Color(0.6, 0.6, 0.65))
	ok.name = "Btn_확률닫기"
	ok.position = Vector2(202, 548)
	ok.size = Vector2(220, 70)
	ok.pressed.connect(func() -> void: layer.queue_free())
	card.add_child(ok)


func _close() -> void:
	Sound.play("click", 1.0, -6.0)
	closed.emit()
	queue_free()


## 펫 한 칸: 3D 그림, 이름, Lv, 등급, 효과. 가진 펫만 눌러 바꿀 수 있어요
class PetCard extends Control:
	signal chosen(id: String)
	var pet := {}

	func _ready() -> void:
		var own := Pets.owned(String(pet.id))
		var v := PetModels.make_view(String(pet.id), Vector2(110, 96), own)
		v.position = Vector2(53, 2)
		add_child(v)
		var b := Button.new()
		b.flat = true
		b.size = size
		b.name = "Pet_" + String(pet.id)
		b.disabled = not own
		b.pressed.connect(func() -> void: chosen.emit(String(pet.id)))
		add_child(b)

	func _draw() -> void:
		var id := String(pet.id)
		var own := Pets.owned(id)
		var on := Pets.equipped() == id
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1) if own else Color(0.93, 0.91, 0.9)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.45, 0.85, 0.6) if on else Pets.GRADE_COLORS[int(pet.grade)].lightened(0.2)
		sb.set_border_width_all(5 if on else 3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := ("%s Lv%d" % [String(pet.name), Pets.level(id)]) if own else "???"
		draw_string(FONT, Vector2(8, 118), Cute.t(nm), HORIZONTAL_ALIGNMENT_CENTER, 200, Cute.fit_size(FONT, nm, 22, 200, 13), Color(0.35, 0.22, 0.15) if own else Color(0.55, 0.52, 0.55))
		var tag := Cute.t("끼는 중") if on else Cute.t(String(Pets.GRADES[int(pet.grade)]))
		draw_string(FONT, Vector2(8, 140), tag, HORIZONTAL_ALIGNMENT_CENTER, 200, 18, Color(0.2, 0.55, 0.5) if on else Pets.GRADE_COLORS[int(pet.grade)].darkened(0.2))
		if own:
			var ft := Pets.fx_text(pet, Pets.level(id))
			draw_string(FONT, Vector2(6, 164), Cute.t(ft), HORIZONTAL_ALIGNMENT_CENTER, 204, Cute.fit_size(FONT, ft, 17, 204, 10), Color(0.75, 0.38, 0.1))
