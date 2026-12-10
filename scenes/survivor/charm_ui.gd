extends Control
## 부적 창 (2026-12-06 주인님): 영웅마다 부적 한 칸. 6가지 중 미션을 깬 것만 골라 끼워요.
## 캐릭터 고르기 화면 위에 띄워요. 닫으면 closed 신호.

signal closed

const Sound := preload("res://scripts/audio/sound.gd")
const Cute := preload("res://scripts/art/cute.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Charms := preload("res://scenes/survivor/charms.gd")
const CharmModels := preload("res://scenes/survivor/charm_models.gd")
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const COCOA := Color(0.43, 0.26, 0.17)
const GOLD := Color(1.0, 0.72, 0.3)
const ROW_H := 176.0

var hid := ""
var _note: Label
var _list: Control
var _btns := {}


static func open(parent: Node, hero: String) -> Control:
	var ui = load("res://scenes/survivor/charm_ui.gd").new()
	ui.hid = hero
	ui.name = "CharmUI"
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
	box.position = Vector2(24, 80)
	box.size = Vector2(672, 1100)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1)
	sb.set_corner_radius_all(22)
	sb.border_color = GOLD
	sb.set_border_width_all(5)
	box.add_theme_stylebox_override("panel", sb)
	add_child(box)
	var title := Label.new()
	title.position = Vector2(0, 14)
	title.size = Vector2(672, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "%s의 부적" % String(Rules.HEROES[hid].name).split(" ")[0]
	Cute.style_label(title, 40, Color(0.93, 0.42, 0.55), Color(1, 1, 1), 10)
	box.add_child(title)
	_note = Label.new()
	_note.position = Vector2(20, 74)
	_note.size = Vector2(632, 64)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(_note, 24, Color(0.2, 0.55, 0.5), Color(1, 1, 1), 5)
	box.add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.name = "CharmScroll"
	scroll.position = Vector2(10, 142)
	scroll.size = Vector2(652, 872)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = Control.new()
	_list.custom_minimum_size = Vector2(640, Charms.ORDER.size() * (ROW_H + 8.0))
	scroll.add_child(_list)
	Cute.touch_scroll(scroll)
	var y := 0.0
	for id in Charms.ORDER:
		_row(String(id), y)
		y += ROW_H + 8.0
	var close := Cute.button("닫기", Vector2(240, 66), 32, Color(0.6, 0.6, 0.65))
	close.name = "Btn_닫기"
	close.position = Vector2(216, 1022)
	close.pressed.connect(_close)
	box.add_child(close)
	_refresh()


func _row(id: String, y: float) -> void:
	var d: Dictionary = Charms.DATA[id]
	var row := Panel.new()
	row.name = "Charm_" + id
	row.position = Vector2(0, y)
	row.size = Vector2(640, ROW_H)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.98, 0.93), 18, Color(d.col).darkened(0.1), 3))
	_list.add_child(row)
	row.add_child(_model(id, Vector2(120, 120)))
	(row.get_child(0) as Control).position = Vector2(6, 28)
	var nm := Label.new()
	nm.position = Vector2(132, 6)
	nm.size = Vector2(340, 36)
	Cute.style_label(nm, 27, COCOA, Color(1, 1, 1), 5)
	nm.text = String(d.name)
	Cute.fit_width(nm, 340.0)
	row.add_child(nm)
	var ds := Label.new()
	ds.name = "Desc"
	ds.position = Vector2(132, 42)
	ds.size = Vector2(350, 92)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(ds, 20, Color(0.2, 0.5, 0.45))
	row.add_child(ds)
	var ms := Label.new()
	ms.name = "Mission"
	ms.position = Vector2(132, 136)
	ms.size = Vector2(500, 34)
	Cute.style_label(ms, 21, Color(0.85, 0.45, 0.1))
	row.add_child(ms)
	var b := Cute.button("", Vector2(140, 60), 25, GOLD)
	b.name = "Wear_" + id
	b.position = Vector2(490, 50)
	b.pressed.connect(_press.bind(id))
	row.add_child(b)
	_btns[id] = row


func _model(id: String, size: Vector2) -> SubViewportContainer:
	var boxv := SubViewportContainer.new()
	boxv.stretch = true
	boxv.size = size
	boxv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	boxv.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.8, 0.75)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, 4.2), Vector3(0, 0.55, 0), Vector3.UP)
	var m := CharmModels.make(id)
	m.name = "Model"
	vp.add_child(m)
	var tw := m.create_tween().set_loops()
	tw.tween_property(m, "rotation:y", 0.6, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "rotation:y", -0.6, 1.6).set_trans(Tween.TRANS_SINE)
	return boxv


func _refresh() -> void:
	var cur := Charms.equipped(hid)
	for id in Charms.ORDER:
		var row: Control = _btns[id]
		var got := Charms.owned(id)
		var b: Button = row.get_node("Wear_" + id)
		var dsl := row.get_node("Desc") as Label
		dsl.text = Charms.desc(id)
		Cute.fit_wrap(dsl, 92.0)    # 영어는 길어서 칸 높이 안에 들어갈 때까지 줄여요
		var ms: Label = row.get_node("Mission")
		if got:
			ms.text = "미션 완료: " + Charms.mission_text(id)
			ms.add_theme_color_override("font_color", Color(0.25, 0.65, 0.25))
			b.text = "빼기" if cur == id else "끼우기"
			Cute.style_button(b, Color(0.9, 0.5, 0.5) if cur == id else Color(0.55, 0.8, 0.45), 25)
			b.disabled = false
		else:
			ms.text = "미션: %s (%s/%s)" % [Charms.mission_text(id), Charms._comma(Charms.progress(id)), Charms._comma(Charms.need(id))]
			ms.add_theme_color_override("font_color", Color(0.85, 0.45, 0.1))
			b.text = "잠김"
			Cute.style_button(b, Color(0.7, 0.7, 0.72), 25)
			b.disabled = true
		Cute.fit_width(ms, 490.0)
		(row.get_child(0) as Control).modulate = Color(1, 1, 1) if got else Color(0.35, 0.35, 0.4)
	if cur == "":
		_note.text = "미션을 깨면 부적이 열려요. 한 캐릭터에 하나만 끼워요"
	else:
		_note.text = "[%s] %s" % [String(Charms.DATA[cur].name), String(Charms.DATA[cur].gag)]


func _press(id: String) -> void:
	if not Charms.owned(id):
		return
	Sound.play("click", 1.1, -6.0)
	Charms.equip(hid, "" if Charms.equipped(hid) == id else id)
	_refresh()


func _close() -> void:
	Sound.play("click", 1.0, -6.0)
	closed.emit()
	queue_free()
