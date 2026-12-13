extends Control
## 매일 미션 화면 (2026-12-06 주인님 "칭호랑 일일 미션은 분리하자"). 장 고르기의 '매일 미션' 단추로 열어요.
## 하루 5개, 달성하면 똥전 조금. 규칙은 scripts/daily_missions.gd

const Sound := preload("res://scripts/audio/sound.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Gags := preload("res://scripts/gags.gd")
const Daily := preload("res://scripts/daily_missions.gd")
const Save := preload("res://scripts/save_data.gd")
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const SELECT_SCENE := "res://scenes/title/title_screen.tscn"
const MissionTabs := preload("res://scenes/title/mission_tabs.gd")

var _coin: Label
var _items := {}


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)
	Sound.ensure()
	Cute.paper(self)
	MissionTabs.add(self, "daily")
	var sub := Label.new()
	sub.text = "하루 %d개, 날마다 새로 나와요!" % Daily.count()
	sub.position = Vector2(0, 116)
	sub.size = Vector2(720, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 28, Color(0.88, 0.45, 0.1), Color.WHITE, 6)
	add_child(sub)
	_coin = Label.new()
	_coin.position = Vector2(0, 162)
	_coin.size = Vector2(720, 44)
	_coin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(_coin, 32, Color(0.88, 0.55, 0.1), Color.WHITE, 8)
	add_child(_coin)
	var y := 250.0
	if Daily.on():
		for m in Daily.todays():
			var row := DailyRow.new()
			row.m = m
			row.position = Vector2(20, y)
			row.size = Vector2(680, 120)
			add_child(row)
			var b := Cute.button("", Vector2(210, 70), 28, Color(1, 0.72, 0.3))
			b.name = "Daily_" + String(m.id)
			b.position = Vector2(450, 36)
			b.size = Vector2(210, 70)
			b.pressed.connect(func() -> void:
				if Daily.claim(m) > 0:
					Sound.play("click", 1.2, 0.0)
					_claim_quip()
				_refresh())
			row.add_child(b)
			_items[String(m.id)] = [b, m, row]
			y += 140.0
	else:
		var off := Label.new()
		off.text = "지금은 쉬는 중이에요"
		off.position = Vector2(0, 400)
		off.size = Vector2(720, 60)
		off.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Cute.style_label(off, 34, Cute.COCOA)
		add_child(off)
	var back := Cute.button("뒤로", Vector2(300, 90), 32, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(210, 1170)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(SELECT_SCENE))
	add_child(back)
	_refresh()


func _refresh() -> void:
	_coin.text = "똥전 %d" % Save.survivor_coins()
	for id in _items:
		var db: Button = _items[id][0]
		var dm: Dictionary = _items[id][1]
		var got := Daily.claimed(dm)
		db.disabled = got or not Daily.done(dm)
		db.text = "받음" if got else ("똥전 %d 받기" % Daily.reward(dm) if Daily.done(dm) else "똥전 %d" % Daily.reward(dm))
		Cute.style_button(db, Color(0.78, 0.75, 0.72) if db.disabled else Color(1, 0.72, 0.3), 28)
		_items[id][2].queue_redraw()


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
		draw_string(FONT, Vector2(16, 48), Cute.t(t), HORIZONTAL_ALIGNMENT_LEFT, 420, Cute.fit_size(FONT, t, 32, 420, 18), Color(0.45, 0.3, 0.2))
		var pr := "%d / %d" % [Daily.progress(m), int(m.need)]
		draw_string(FONT, Vector2(16, 92), Cute.t(pr), HORIZONTAL_ALIGNMENT_LEFT, 460, 22, Color(0.2, 0.55, 0.5) if done else Color(0.55, 0.45, 0.4))


## 새 개그: 미션을 받으면 한마디가 떠올라요 (2026-12-11)
func _claim_quip() -> void:
	if not Gags.more():
		return
	var l := Label.new()
	l.text = Gags.pick(Gags.CLAIM_LINES)
	l.position = Vector2(0, 330)
	l.size = Vector2(720, 60)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Cute.style_label(l, 38, Color(1, 0.95, 0.6), Cute.COCOA, 10)
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", 270.0, 1.2)
	tw.tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)
