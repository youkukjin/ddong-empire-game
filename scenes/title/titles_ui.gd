extends Control
## 칭호 미션 화면 (2026-12-06 주인님 "개그 요소로 칭호 효과 미션") [제안]
## 미션 숫자를 채우면 칭호를 얻고, 하나를 달면 작은 능력치가 생겨요. 처음 화면의 '칭호 미션' 단추로 열어요.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Daily := preload("res://scripts/daily_missions.gd")
const Titles := preload("res://scripts/titles.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"

var _now: Label
var _rows: Control
var _buttons := {}


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)
	Sound.ensure()
	Cute.paper(self)
	var title := Label.new()
	title.text = "칭호 미션"
	title.position = Vector2(0, 24)
	title.size = Vector2(720, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 56, Color(0.93, 0.42, 0.55), Color.WHITE, 12)
	add_child(title)
	_now = Label.new()
	_now.name = "Now"
	_now.position = Vector2(20, 100)
	_now.size = Vector2(680, 90)
	_now.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_now.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(_now, 28, Color(0.2, 0.55, 0.5), Color.WHITE, 6)
	add_child(_now)
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	var top := 200.0
	if Daily.on():
		top = _build_daily()
	scroll.position = Vector2(0, top)
	scroll.size = Vector2(720, 1160.0 - top)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_rows = Control.new()
	scroll.add_child(_rows)
	var y := 4.0
	for t in Titles.LIST:
		var row := TitleRow.new()
		row.t = t
		row.position = Vector2(20, y)
		row.size = Vector2(680, 112)
		_rows.add_child(row)
		var b := Cute.button("", Vector2(150, 56), 26, Color(1, 0.72, 0.3))
		b.name = "Wear_" + String(t.id)
		b.position = Vector2(516, 46)
		b.size = Vector2(150, 56)
		b.pressed.connect(_press.bind(String(t.id)))
		row.add_child(b)
		_buttons[String(t.id)] = b
		y += 120.0
	_rows.custom_minimum_size = Vector2(720, y + 8.0)
	Cute.touch_scroll(scroll)
	var back := Cute.button("뒤로", Vector2(300, 90), 32, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(210, 1170)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(SELECT_SCENE))
	add_child(back)
	_refresh()


var _daily_btns := {}


## 오늘의 미션 3줄 (위쪽). 아래 칭호 목록은 그만큼 내려가요. 칸의 아래 끝 y를 돌려줘요.
func _build_daily() -> float:
	var head := Label.new()
	head.text = "오늘의 미션 (매일 새로!)"
	head.position = Vector2(0, 192)
	head.size = Vector2(720, 36)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 28, Color(0.88, 0.45, 0.1), Color.WHITE, 6)
	add_child(head)
	var y := 232.0
	for m in Daily.todays():
		var row := DailyRow.new()
		row.m = m
		row.position = Vector2(20, y)
		row.size = Vector2(680, 76)
		add_child(row)
		var b := Cute.button("", Vector2(180, 52), 24, Color(1, 0.72, 0.3))
		b.name = "Daily_" + String(m.id)
		b.position = Vector2(486, 12)
		b.size = Vector2(180, 52)
		b.pressed.connect(func() -> void:
			if Daily.claim(m) > 0:
				Sound.play("click", 1.2, 0.0)
			_refresh())
		row.add_child(b)
		_daily_btns[String(m.id)] = [b, m, row]
		y += 82.0
	return y + 10.0


func _press(id: String) -> void:
	Sound.play("click", 1.0, 0.0)
	Titles.set_equipped("" if Titles.equipped() == id else id)
	_refresh()


func _refresh() -> void:
	var cur := Titles.equipped()
	if cur == "":
		_now.text = "단 칭호 없음\n미션을 채워 칭호를 얻어요!"
	else:
		var t := Titles.get_title(cur)
		_now.text = "[%s] 달았어요!\n%s" % [t.name, Rules.fx_text(t.fx)]
	for id in _daily_btns:
		var db: Button = _daily_btns[id][0]
		var dm: Dictionary = _daily_btns[id][1]
		var got := Daily.claimed(dm)
		db.disabled = got or not Daily.done(dm)
		db.text = "받음" if got else ("똥전 %d 받기" % Daily.reward(dm) if Daily.done(dm) else "똥전 %d" % Daily.reward(dm))
		Cute.style_button(db, Color(0.78, 0.75, 0.72) if db.disabled else Color(1, 0.72, 0.3), 24)
		_daily_btns[id][2].queue_redraw()
	for id in _buttons:
		var b: Button = _buttons[id]
		var open := Titles.unlocked(String(id))
		b.disabled = not open
		b.text = "벗기" if id == cur else ("달기" if open else "잠김")
		Cute.style_button(b, Cute.MINT if id == cur else (Color(1, 0.72, 0.3) if open else Color(0.78, 0.75, 0.72)), 26)
		b.get_parent().queue_redraw()


class DailyRow extends Control:
	var m := {}

	func _draw() -> void:
		var done := Daily.done(m)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 0.97, 0.85) if not Daily.claimed(m) else Color(0.9, 0.95, 0.9)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.95, 0.75, 0.3) if not done else Color(0.45, 0.85, 0.6)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var t := String(m.text)
		draw_string(FONT, Vector2(14, 34), t, HORIZONTAL_ALIGNMENT_LEFT, 460, Cute.fit_size(FONT, t, 28, 460, 18), Color(0.45, 0.3, 0.2))
		var pr := "%d / %d" % [Daily.progress(m), int(m.need)]
		draw_string(FONT, Vector2(14, 64), pr, HORIZONTAL_ALIGNMENT_LEFT, 460, 22, Color(0.2, 0.55, 0.5) if done else Color(0.55, 0.45, 0.4))


class TitleRow extends Control:
	var t := {}

	func _draw() -> void:
		var done := Titles.count(String(t.key)) >= int(t.need)
		var worn := Titles.equipped() == String(t.id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1) if not worn else Color(0.85, 0.96, 0.88)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.93, 0.85, 0.8) if not done else Color(0.45, 0.85, 0.6)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := String(t.name)
		draw_string_outline(FONT, Vector2(14, 34), nm, HORIZONTAL_ALIGNMENT_LEFT, 650, Cute.fit_size(FONT, nm, 30, 650, 20), 5, Color(1, 1, 1))
		draw_string(FONT, Vector2(14, 34), nm, HORIZONTAL_ALIGNMENT_LEFT, 650, Cute.fit_size(FONT, nm, 30, 650, 20), Color(0.85, 0.4, 0.15) if done else Color(0.45, 0.38, 0.35))
		var have := mini(Titles.count(String(t.key)), int(t.need))
		var mis := "미션: %s %s/%s" % [String(Titles.COUNTERS[t.key]), _num(have), _num(int(t.need))]
		draw_string(FONT, Vector2(14, 68), mis, HORIZONTAL_ALIGNMENT_LEFT, 490, Cute.fit_size(FONT, mis, 24, 490, 16), Color(0.2, 0.55, 0.5) if done else Color(0.5, 0.42, 0.38))
		var fx := "효과: " + Rules.fx_text(t.fx)
		draw_string(FONT, Vector2(14, 98), fx, HORIZONTAL_ALIGNMENT_LEFT, 490, Cute.fit_size(FONT, fx, 24, 490, 16), Color(0.45, 0.4, 0.55))
		# 진행 막대
		var frac := float(have) / float(t.need)
		draw_rect(Rect2(520, 14, 146, 18), Color(0.92, 0.88, 0.84))
		draw_rect(Rect2(520, 14, 146.0 * frac, 18), Color(0.45, 0.85, 0.6) if done else Color(1, 0.75, 0.3))

	static func _num(n: int) -> String:
		var s := str(n)
		var out := ""
		for i in s.length():
			if i > 0 and (s.length() - i) % 3 == 0:
				out += ","
			out += s[i]
		return out
