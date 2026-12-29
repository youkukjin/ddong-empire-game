extends Control
## 오늘의 황당 규칙 창 (2026-12-29 오빠 "매일 하고 싶은 새 놀이", 모두 [제안]).
## 오늘 규칙 그림(3D)과 설명, 도장판, 시작 단추. 3분 버티면 성공. 도장·똥전은 그날 첫 성공 한 번만.
const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const RaidSelect := preload("res://scenes/survivor/raid_select.gd")
const OddDay := preload("res://scripts/odd_day.gd")
const Odd3D := preload("res://scripts/view3d/odd_3d.gd")
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const TITLE_SCENE := "res://scenes/title/title_screen.tscn"
const HERO_SCENE := "res://scenes/survivor/hero_select.tscn"

var _rule := ""


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)
	Sound.ensure()
	_rule = OddDay.today_rule()
	var oi := OddDay.info(_rule)
	add_child(RaidSelect.RaidSky.new())
	var title := Label.new()
	title.text = "오늘의 황당 규칙"
	title.position = Vector2(0, 20)
	title.size = Vector2(720, 76)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 58, Cute.LILAC.darkened(0.25), Color.WHITE, 12)
	add_child(title)
	add_child(_art(Vector2(30, 104), Vector2(660, 330), _rule, oi.color))
	_card(oi)
	_stamps()
	_buttons()


## 3D 그림 상자
func _art(pos: Vector2, sz: Vector2, id: String, col: Color) -> Control:
	var wrap := Control.new()
	wrap.position = pos
	wrap.size = sz
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", Cute.round_box(col.lightened(0.55), 40, col, 5))
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(back)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.8, 0.8)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 3.4, 8.2), Vector3(0, 1.1, 0), Vector3.UP)
	var m := Odd3D.new()
	vp.add_child(m)
	m.setup(id)
	return wrap


func _card(oi: Dictionary) -> void:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", Cute.round_box(Cute.CREAM, 34, Color(0.8, 0.62, 0.45), 4))
	card.position = Vector2(30, 450)
	card.size = Vector2(660, 250)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var n := Label.new()
	n.text = String(oi.name)
	n.position = Vector2(0, 12)
	n.size = Vector2(660, 66)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(n, 52, Color(oi.color).darkened(0.35), Color.WHITE, 8)
	card.add_child(n)
	var d := Label.new()
	d.text = String(oi.desc)
	d.position = Vector2(20, 84)
	d.size = Vector2(620, 100)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(d, 32, Cute.COCOA)
	card.add_child(d)
	var tm := Label.new()
	var tomorrow := OddDay.info(OddDay.rule_for_weekday((OddDay.weekday() + 1) % 7))
	tm.text = "%d초만 버티면 성공!   내일은 \"%s\"" % [int(OddDay.secs()), String(tomorrow.name)]
	tm.position = Vector2(20, 192)
	tm.size = Vector2(620, 44)
	tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(tm, 26, Cute.COCOA.lightened(0.25))
	tm.add_theme_font_size_override("font_size", Cute.fit_size(tm.get_theme_font("font"), tm.text, Cute.fs(26), 610, 18))
	card.add_child(tm)


## 도장판: 30칸 (7일 규칙 7개 중 어느 것을 깼는지는 따로 안 세고, 도장 수만 모아요. 빠진 날 벌 없음)
func _stamps() -> void:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", Cute.round_box(Color(1.0, 0.93, 0.8), 30, Color(0.9, 0.7, 0.45), 3))
	panel.position = Vector2(30, 714)
	panel.size = Vector2(660, 220)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var n := OddDay.stamps()
	var head := Label.new()
	var nx := OddDay.next_reward()
	head.text = ("도장 %d개   다음 보상: %d개" % [n, int(nx.need)]) if not nx.is_empty() else ("도장 %d개   모두 모았어요!" % n)
	head.position = Vector2(0, 8)
	head.size = Vector2(660, 44)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 32, Color(0.6, 0.35, 0.1), Color.WHITE, 6)
	panel.add_child(head)
	var grid := Control.new()
	grid.position = Vector2(24, 60)
	grid.size = Vector2(612, 150)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(grid)
	grid.add_child(StampGrid.new(n))


func _buttons() -> void:
	var done := OddDay.done_today()
	var go := Cute.button("도전하기!" if not done else "또 해 보기 (도장은 받았어요)", Vector2(660, 116), 46, Color(0.95, 0.6, 0.3))
	go.name = "Btn_도전"
	go.position = Vector2(30, 954)
	go.size = Vector2(660, 116)
	go.disabled = not OddDay.on()
	go.pressed.connect(func() -> void:
		Rules.odd_mode = _rule
		get_tree().change_scene_to_file(SURVIVOR_SCENE))
	add_child(go)
	var note := Label.new()
	note.position = Vector2(30, 1076)
	note.size = Vector2(660, 40)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hid := Save.survivor_hero()
	note.text = "나갈 똥: %s" % String(Rules.HEROES.get(hid, Rules.HEROES["kid"]).name)
	Cute.style_label(note, 28, Cute.LILAC.darkened(0.35), Color.WHITE, 6)
	add_child(note)
	var heroes := Cute.button("캐릭터", Vector2(318, 92), 34, Cute.MINT)
	heroes.name = "Btn_캐릭터"
	heroes.position = Vector2(30, 1128)
	heroes.size = Vector2(318, 92)
	heroes.pressed.connect(func() -> void:
		Rules.from_odd = true
		get_tree().change_scene_to_file(HERO_SCENE))
	add_child(heroes)
	var back := Cute.button("뒤로", Vector2(318, 92), 34, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(372, 1128)
	back.size = Vector2(318, 92)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	add_child(back)


## 30칸 도장판: 모은 칸은 빨간 동그란 도장, 보상 칸(3·7·14·21·30)은 금색 테두리
class StampGrid extends Control:
	var _n := 0

	func _init(n: int) -> void:
		_n = n
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(612, 150)

	func _draw() -> void:
		var needs: Array = []
		for r in OddDay.STAMP_REWARDS:
			needs.append(int(r.need))
		for i in 30:
			var col := i % 10
			var row := i / 10
			var c := Vector2(30.0 + col * 61.0, 26.0 + row * 50.0)
			var got := i < _n
			var big := needs.has(i + 1)
			draw_circle(c, 21.0, Color(0.98, 0.86, 0.6) if big else Color(0.95, 0.88, 0.76))
			if big:
				draw_arc(c, 21.0, 0, TAU, 28, Color(0.95, 0.7, 0.15), 4.0)
			if got:
				draw_circle(c, 15.0, Color(0.88, 0.22, 0.25))
				draw_circle(c + Vector2(-4, -5), 4.0, Color(1, 0.7, 0.7))
