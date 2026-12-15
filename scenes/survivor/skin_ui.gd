extends Control
## 모양(스킨) 창 (2026-12-15 오빠 "캐릭터 고르기에 수집 모양도 넣어서 같이 수정"):
## 캐릭터 고르기 화면 위에 띄워서, 이 영웅이 입은 모습을 3D로 보며 바로 몸 색·장식을 바꿔요.
## 수집 화면의 모양 탭과 같은 저장(Skins)을 써요. 닫으면 closed 신호.

signal closed

const Sound := preload("res://scripts/audio/sound.gd")
const Cute := preload("res://scripts/art/cute.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Skins := preload("res://scripts/skins.gd")
const CollectionUI := preload("res://scenes/title/collection_ui.gd")
const GOLD := Color(1.0, 0.72, 0.3)

var hid := ""
var _body: Control


static func open(parent: Node, hero: String) -> Control:
	var ui = load("res://scenes/survivor/skin_ui.gd").new()
	ui.hid = hero
	ui.name = "SkinUI"
	parent.add_child(ui)
	return ui


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Cute.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	Cute.input_shield.call_deferred(self)
	var box := Panel.new()
	box.position = Vector2(8, 80)
	box.size = Vector2(704, 1100)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1)
	sb.set_corner_radius_all(22)
	sb.border_color = GOLD
	sb.set_border_width_all(5)
	box.add_theme_stylebox_override("panel", sb)
	add_child(box)
	_body = Control.new()
	_body.name = "Body"
	_body.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_body)
	var close := Cute.button("닫기", Vector2(240, 66), 32, Color(0.6, 0.6, 0.65))
	close.name = "Btn_닫기"
	close.position = Vector2(232, 1022)
	close.pressed.connect(_close)
	box.add_child(close)
	_build()


func _build() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var title := Label.new()
	title.position = Vector2(0, 12)
	title.size = Vector2(704, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "%s의 모양" % String(Rules.HEROES[hid].name).split(" ")[0]
	Cute.style_label(title, 40, Color(0.93, 0.42, 0.55), Color(1, 1, 1), 10)
	Cute.fit_width(title, 680.0, 0.6)
	_body.add_child(title)
	# 입은 모습 3D (끼운 스킨이 바로 보여요)
	var view := CollectionUI.HeroPreview.new()
	view.hid = hid
	view.name = "HeroPreview"
	view.position = Vector2(242, 68)
	view.size = Vector2(220, 190)
	_body.add_child(view)
	var note := Label.new()
	note.name = "Note"
	note.position = Vector2(20, 258)
	note.size = Vector2(664, 40)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.text = "누르면 입고, 한 번 더 누르면 벗어요 (%d/%d개 모았어요)" % [Skins.owned_count(), Skins.LIST.size()]
	Cute.style_label(note, 22, Color(0.2, 0.55, 0.5), Color(1, 1, 1), 5)
	Cute.fit_width(note, 664.0, 0.55)
	_body.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.name = "SkinScroll"
	scroll.position = Vector2(6, 304)
	scroll.size = Vector2(692, 708)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var y := 4.0
	for kind in ["color", "deco"]:
		var h := Label.new()
		h.text = "몸 색" if kind == "color" else "장식 모양"
		h.position = Vector2(16, y)
		h.size = Vector2(600, 36)
		Cute.style_label(h, 28, Color(0.85, 0.4, 0.15), Color.WHITE, 6)
		rows.add_child(h)
		y += 42.0
		var i := 0
		for sk in Skins.LIST:
			if String(sk.kind) != kind:
				continue
			var c := CollectionUI.SkinCard.new()
			c.skin = sk
			c.hid = hid
			c.position = Vector2(8 + (i % 3) * 226, y + (i / 3) * 176)
			c.size = Vector2(216, 166)
			c.chosen.connect(_toggle)
			rows.add_child(c)
			i += 1
		y += ceil(i / 3.0) * 176.0 + 10.0
	rows.custom_minimum_size = Vector2(692, y + 10.0)
	Cute.touch_scroll(scroll)


func _toggle(id: String) -> void:
	Sound.play("click", 1.1, -6.0)
	var keep := 0.0
	var sc := _body.get_node_or_null("SkinScroll") as ScrollContainer
	if sc:
		keep = sc.scroll_vertical
	Skins.toggle(hid, id)
	_build()
	var sc2 := _body.get_node_or_null("SkinScroll") as ScrollContainer
	if sc2:
		sc2.set_deferred("scroll_vertical", int(keep))


func _close() -> void:
	Sound.play("click", 1.0, -6.0)
	closed.emit()
	queue_free()
