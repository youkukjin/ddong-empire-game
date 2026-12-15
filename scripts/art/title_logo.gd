extends Control
## 처음 화면 제목 그림. 아드님이 그린 책 표지 글씨를 살렸어요 (2026-11-29 사용자: "아들이 만든 표지").
## 표지: "똥"이 아주 크고 받침 ㅇ 자리에 왕관 쓴 똥, "제국"은 연한 갈색, "의"는 작게, "위기"는 빨강.
## style 0: 한 줄 표지 글씨, 1: 두 줄(큰 똥 + 제국의 위기), 2: 한 글자씩 스티커.

const I18n := preload("res://scripts/i18n.gd")
const CARAMEL := Color(0.86, 0.6, 0.33)
const RED := Color(0.9, 0.16, 0.14)
const INK := Color(0.3, 0.14, 0.05)
const CREAM := Color(1, 0.98, 0.9)
const SKY := Color(0.3, 0.72, 1.0)

var style := 0
var _t := 0.0
var _poop: Control = null
var _letters: Array[Control] = []


func _init(s := 0) -> void:
	style = s
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(720, 260)


func _ready() -> void:
	match style:
		0:
			_line_layout()
		1:
			_two_line_layout()
		_:
			_sticker_layout()


## 글자 하나: 하얀 스티커 테두리 + 진한 갈색 테두리 + 색 글자
func _letter(text: String, at: Vector2, font: int, col: Color, tilt := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font_size = font
	ls.font_color = col
	ls.outline_size = maxi(8, font / 7)
	ls.outline_color = INK
	l.label_settings = ls
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(font * 1.25 * text.length(), font * 1.35)
	l.position = at - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.rotation = deg_to_rad(tilt)
	l.set_meta("base_y", l.position.y)
	var back := Label.new()
	back.text = text
	var bs := LabelSettings.new()
	bs.font_size = font
	bs.font_color = CREAM
	bs.outline_size = maxi(18, font / 3)
	bs.outline_color = CREAM
	bs.shadow_size = 1
	bs.shadow_color = Color(0, 0, 0, 0.5)
	bs.shadow_offset = Vector2(0, font * 0.08)
	back.label_settings = bs
	back.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	back.size = l.size
	back.show_behind_parent = true
	l.add_child(back)
	add_child(l)
	_letters.append(l)
	return l


func _make_poop(center: Vector2, w: float) -> Control:
	var p := PoopMark.new()
	p.size = Vector2(w, w * 0.95)
	p.position = center - p.size / 2.0
	p.pivot_offset = p.size / 2.0
	add_child(p)
	_poop = p
	return p


## 표지처럼 한 줄: 큰 "또" + 아래 똥 받침, 그 옆에 제국 / 작은 의 / 빨간 위기
func _line_layout() -> void:
	if I18n.is_en():
		_line_layout_en()
		return
	if I18n.is_ja():
		_line_layout_ja()
		return
	_letter("또", Vector2(150, 78), 120, CARAMEL, -4.0)
	_make_poop(Vector2(150, 178), 124)
	_letter("제국", Vector2(338, 168), 84, CARAMEL, 3.0)
	_letter("의", Vector2(452, 186), 46, CARAMEL)
	_letter("위기", Vector2(568, 164), 92, RED, -5.0)
	# 2026-12-01 앱 이름을 "똥 제국의 위기 서바이버"로: 아래에 하늘색 "서바이버" (아이콘 바탕과 같은 색)
	_letter("서바이버", Vector2(410, 262), 60, SKY, 2.0)


## 영어 표지 (2026-12-10): 왼쪽에 왕관 쓴 똥, 오른쪽 위 "POOP", 아래 "EMPIRE in PERIL"(빨강), 맨 아래 하늘색 "SURVIVOR".
func _line_layout_en() -> void:
	_make_poop(Vector2(116, 100), 150)
	_letter("POOP", Vector2(398, 82), 118, CARAMEL, -4.0)
	_letter("EMPIRE", Vector2(232, 196), 76, CARAMEL, 3.0)
	_letter("IN", Vector2(396, 212), 44, CARAMEL)
	_letter("PERIL", Vector2(556, 190), 86, RED, -5.0)
	_letter("SURVIVOR", Vector2(410, 272), 56, SKY, 2.0)


## 일본어 표지 (2026-12-15): 영어 표지와 같은 짜임. 왼쪽 왕관 쓴 똥, 오른쪽 위 "うんち", 아래 "帝国の"(갈색)·"ピンチ"(빨강), 맨 아래 하늘색 "サバイバー".
func _line_layout_ja() -> void:
	_make_poop(Vector2(116, 100), 150)
	_letter("うんち", Vector2(398, 82), 112, CARAMEL, -4.0)
	_letter("帝国の", Vector2(250, 196), 74, CARAMEL, 3.0)
	_letter("ピンチ", Vector2(520, 192), 86, RED, -5.0)
	_letter("サバイバー", Vector2(410, 272), 54, SKY, 2.0)


## 두 줄: 가운데 아주 큰 "또"와 똥 받침, 아래 줄에 "제국의 위기"
func _two_line_layout() -> void:
	_letter("또", Vector2(360, 62), 116, CARAMEL, -3.0)
	_make_poop(Vector2(360, 150), 110)
	_letter("제국", Vector2(205, 226), 70, CARAMEL, -4.0)
	_letter("의", Vector2(318, 238), 40, CARAMEL)
	_letter("위기", Vector2(470, 222), 84, RED, 5.0)


## 한 글자씩 스티커 (표지 색)
func _sticker_layout() -> void:
	var chars := ["똥", "제", "국", "의", "위", "기"]
	var sizes := [116, 88, 88, 54, 100, 100]
	var xs := [92, 200, 292, 372, 482, 600]
	for i in chars.size():
		var col := RED if i >= 4 else CARAMEL
		_letter(chars[i], Vector2(xs[i], 110 + (8 if i % 2 else 0) + (18 if i == 3 else 0)), sizes[i], col, -7.0 if i % 2 == 0 else 6.0)


func _process(delta: float) -> void:
	_t += delta
	for i in _letters.size():
		var l := _letters[i]
		var ph := fmod(_t * 1.1 - i * 0.13, 2.0)
		var hop := sin(ph * PI * 2.5) * 8.0 if ph < 0.4 else 0.0
		l.scale = Vector2(1.0 - hop * 0.004, 1.0 + hop * 0.006)
		l.position.y = float(l.get_meta("base_y")) - absf(hop)
	if _poop:
		_poop.rotation = sin(_t * 2.2) * 0.06
		_poop.scale = Vector2.ONE * (1.0 + sin(_t * 4.4) * 0.03)


## 왕관 쓴 똥 (표지 "똥"의 받침 ㅇ 자리)
class PoopMark extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _blob(c: Vector2, rx: float, ry: float, col: Color) -> void:
		draw_set_transform(c, 0.0, Vector2(1.0, ry / rx))
		draw_circle(Vector2.ZERO, rx, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw() -> void:
		var w := size.x
		var cx := w * 0.5
		var h := size.y
		var tiers := [[h * 0.78, w * 0.46, h * 0.17], [h * 0.56, w * 0.36, h * 0.15], [h * 0.37, w * 0.25, h * 0.13]]
		var brown := Color(0.62, 0.36, 0.16)
		var dark := Color(0.3, 0.14, 0.05)
		# 바깥 하얀 스티커 → 진한 테두리 → 몸
		for pass_i in 3:
			var grow: float = [w * 0.07, w * 0.035, 0.0][pass_i]
			var col: Color = [Color(1, 0.98, 0.9), dark, brown][pass_i]
			for t in tiers:
				_blob(Vector2(cx, t[0]), t[1] + grow, t[2] + grow, col)
			# 꼭지
			_blob(Vector2(cx + w * 0.05, h * 0.22), w * 0.09 + grow, h * 0.08 + grow, col)
		# 윤기
		for t in tiers:
			_blob(Vector2(cx - t[1] * 0.4, t[0] - t[2] * 0.35), t[1] * 0.22, t[2] * 0.25, Color(1, 0.85, 0.6, 0.55))
		# 눈 (화난 듯 귀엽게)
		for s in [-1.0, 1.0]:
			var e := Vector2(cx + s * w * 0.12, h * 0.56)
			draw_circle(e, w * 0.085, dark)
			draw_circle(e, w * 0.07, Color.WHITE)
			draw_circle(e + Vector2(-s * w * 0.015, w * 0.01), w * 0.035, Color(0.05, 0.03, 0.02))
			draw_line(e + Vector2(-s * w * 0.1, -w * 0.11), e + Vector2(s * w * 0.03, -w * 0.07), dark, w * 0.03)
		# 왕관
		var cy := h * 0.12
		var crown := PackedVector2Array([
			Vector2(cx - w * 0.17, cy + h * 0.1), Vector2(cx - w * 0.19, cy - h * 0.06), Vector2(cx - w * 0.09, cy + h * 0.02),
			Vector2(cx, cy - h * 0.1), Vector2(cx + w * 0.09, cy + h * 0.02), Vector2(cx + w * 0.19, cy - h * 0.06),
			Vector2(cx + w * 0.17, cy + h * 0.1)])
		var ol := crown.duplicate()
		ol.append(crown[0])
		draw_polyline(ol, Color(1, 0.98, 0.9), w * 0.09, true)
		draw_colored_polygon(crown, Color(1, 0.8, 0.15))
		draw_polyline(ol, dark, w * 0.03, true)
		draw_circle(Vector2(cx, cy + h * 0.03), w * 0.03, Color(0.9, 0.15, 0.2))
