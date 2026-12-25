extends RefCounted
## 귀여운 디자인 (제안) 한 곳 모음이에요.
## 색, 둥근 젤리 버튼, 창, 귀여운 눈·볼터치·구름 그리기를 여기서 가져다 써요.
## 색을 바꾸고 싶으면 이 파일의 숫자만 고치면 게임 전체가 같이 바뀌어요.
##
## 2차 (제안): 깔끔하게. 버튼·창은 테두리를 줄이고 그림자로 떠 있는 느낌을 줘요.
## 3D 화면에서도 버튼·창·글자는 이 파일의 2D 모양을 그대로 써요.
##
## 원작 인물 설정(똥 왕자의 왕관·검·사슬 무기, 보라색 가시 드래곤 등)은 그대로 두고
## 색감과 모양만 부드럽게 바꿨어요.

const I18n := preload("res://scripts/i18n.gd")
const FONT_PATH := "res://assets/fonts/Jua-Regular.ttf"   # 둥근 한글 글꼴 '주아' (OFL 무료 글꼴)

# ---------------------------------------------------------------- 색 (제안: 파스텔)
const CREAM := Color(1.0, 0.969, 0.91)        # 종이 바탕
const CREAM_DOT := Color(1.0, 0.89, 0.84)      # 바탕 물방울
const COCOA := Color(0.43, 0.26, 0.17)         # 글자, 테두리
const PINK := Color(1.0, 0.6, 0.69)
const PEACH := Color(1.0, 0.7, 0.47)
const MINT := Color(0.42, 0.82, 0.66)
const SKY := Color(0.47, 0.74, 0.98)
const LEMON := Color(1.0, 0.8, 0.3)
const LILAC := Color(0.7, 0.58, 0.95)
const CARAMEL := Color(0.9, 0.6, 0.33)         # 기본 버튼
const LOCKED := Color(0.78, 0.75, 0.72)
const BLUSH := Color(1.0, 0.42, 0.55, 0.5)
const INK := Color(0.2, 0.11, 0.08)            # 눈동자

## 장마다 버튼 색 (장 고르기 화면)
const CHAPTER_COLORS := [PEACH, PINK, CARAMEL, SKY, LILAC, MINT, LEMON, PINK]


# ---------------------------------------------------------------- 버튼과 창

## 통통한 젤리 버튼이에요. 아래쪽 두꺼운 테두리가 그림자처럼 보이고, 누르면 쏙 들어가요.
## 폰에서 손가락으로 끌어 목록을 밀 수 있게: 목록 안 칸·단추가 터치를 붙잡지 않고 ScrollContainer까지 넘겨요.
## (Panel·Control·Button 기본값 STOP 이면 그 위에서 끌어도 안 움직여요) 2026-12-01 주인님 "팝업이 아래로 스크롤이 안되는것같아"
## 창이 막 떴을 때 잠깐(원격 설정 ui_input_lock, 기본 0.5초) 투명 방패로 터치를 막아요.
## 방패 위에서 시작한 누름은 방패가 사라진 뒤 손가락을 떼도 단추를 안 눌러요(단추는 '그 위에서 눌렀다 뗄 때'만 눌림).
## 2026-12-06 주인님 "레벨업 할때 바로 엉뚱한게 눌려". 방패는 창(dim) 맨 위 자식이에요.
static func input_shield(window: Control, secs := -1.0) -> void:
	pop_in(window)
	if secs < 0.0:
		secs = preload("res://scripts/remote_config.gd").num("ui_input_lock")
	if secs <= 0.0 or not is_instance_valid(window):
		return
	var sh := ColorRect.new()
	sh.name = "InputShield"
	sh.color = Color(0, 0, 0, 0)
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	sh.mouse_filter = Control.MOUSE_FILTER_STOP
	window.add_child(sh)
	window.set_meta("lock_until", Time.get_ticks_msec() + int(secs * 1000.0))
	var tw := sh.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(secs)
	tw.tween_callback(sh.queue_free)


## 창이 뿅 하고 부드럽게 떠요: 바탕은 서서히 어두워지고, 첫 번째 상자는 0.92배에서 말랑하게 커져요.
static func pop_in(window: Control) -> void:
	if not is_instance_valid(window) or window.has_meta("popped"):
		return
	window.set_meta("popped", true)
	window.modulate.a = 0.0
	var tw := window.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(window, "modulate:a", 1.0, 0.16)
	for c in window.get_children():
		if c is Panel or c is PanelContainer:
			var p := c as Control
			p.pivot_offset = p.size * 0.5
			p.scale = Vector2(0.92, 0.92)
			tw.tween_property(p, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			break


static func input_locked(window: Node) -> bool:
	return is_instance_valid(window) and window.has_meta("lock_until") and Time.get_ticks_msec() < int(window.get_meta("lock_until"))


static func touch_scroll(root: Node) -> void:
	for c in root.get_children():
		if c is Control and (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		touch_scroll(c)


## 직접 그리는 글·글자 너비 재기용 번역 (영어일 때 영어로, 아니면 그대로). 라벨·버튼은 Godot 가 알아서 번역해요.
static func t(s: String) -> String:
	return I18n.t(s)


## 영어일 때, 손으로 폭을 정한 한 줄/여러 줄 라벨의 글씨를 줄여 폭 안에 넣어요 (영어는 한국어보다 길어요).
static func fit_width(l: Label, width: float, min_scale := 0.6) -> void:
	if not I18n.is_foreign() or width <= 0.0:
		return
	if not l.has_meta("fs0"):
		l.set_meta("fs0", l.get_theme_font_size("font_size"))
	var fs0 := int(l.get_meta("fs0"))
	var font := l.get_theme_font("font")
	var w := 0.0
	for line in I18n.t(l.text).split("\n"):
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0).x)
	var fs := fs0 if w <= width else maxi(int(floor(fs0 * width / w)), int(fs0 * min_scale))
	l.add_theme_font_size_override("font_size", fs)


## 영어일 때, 줄바꿈하는 라벨(폭·높이를 손으로 정함)의 글씨를 줄여 높이 안에 넣어요. 낱말 하나가 폭보다 길어도 줄여요.
static func fit_wrap(l: Label, max_h: float, min_scale := 0.6) -> void:
	if not I18n.is_foreign() or max_h <= 0.0 or l.size.x <= 0.0:
		return
	if not l.has_meta("fs0"):
		l.set_meta("fs0", l.get_theme_font_size("font_size"))
	var fs0 := int(l.get_meta("fs0"))
	var font := l.get_theme_font("font")
	var txt := I18n.t(l.text)
	var w := l.size.x
	var fs := fs0
	var floor_fs := maxi(int(fs0 * min_scale), 10)
	while fs > floor_fs:
		var too_wide := false
		for word in ([] if I18n.is_ja() else txt.split(" ")):    # 일본어는 글자 사이 어디서나 줄바꿈이 돼요
			if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
				too_wide = true
				break
		var h := font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
		h += (h / maxf(font.get_height(fs), 1.0)) * l.get_theme_constant("line_spacing")    # 줄 사이 간격도 더해요
		if not too_wide and h <= max_h:
			break
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)


static func button(text: String, min_size: Vector2, font_size: int, color := CARAMEL) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	style_button(btn, color, font_size)
	return btn


## 읽기 좋은 글씨 크기예요. 2026-11-30 주인님 "전반적으로 글씨가 너무 작다":
## 34보다 작은 글씨는 34 쪽으로 절반쯤 끌어올려요 (18 -> 25, 22 -> 27, 26 -> 30). 큰 제목은 그대로예요.
static func fs(n: int) -> int:
	if n <= 0 or n >= 34:
		return n
	return int(round(n + (34 - n) * 0.45))


## 한 줄에 다 들어가도록 글씨를 줄여요 (가장 작아도 min_size).
static func fit_size(font: Font, text: String, size: int, width: float, min_size := 20) -> int:
	text = t(text)
	var n := size
	if I18n.is_foreign():
		min_size = int(min_size * 0.6)    # 영어는 더 길어서 더 작게까지 줄여요
	while n > min_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > width:
		n -= 1
	return n


## 너비에 맞게 낱말 단위로 줄을 나눠요.
static func wrap_lines(font: Font, text: String, size: int, width: float) -> Array:
	text = t(text)
	var out: Array = []
	var line := ""
	if I18n.is_ja():    # 일본어는 띄어쓰기가 없어서 글자 하나씩 이어 붙여요
		for ch in text:
			if line != "" and font.get_string_size(line + ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
				out.append(line)
				line = ch
			else:
				line += ch
		if line != "":
			out.append(line)
		return out
	for w in text.split(" "):
		var t := w if line == "" else line + " " + w
		if line != "" and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			out.append(line)
			line = w
		else:
			line = t
	if line != "":
		out.append(line)
	return out


static func style_button(btn: Button, color: Color, font_size := 0) -> void:
	font_size = fs(font_size)
	if font_size > 0:
		btn.add_theme_font_size_override("font_size", font_size)
	# 2026-11-29 사용자 "UI 귀엽고 깔끔하게": 흰 글자에 진한 테두리로 또렷하게
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(s, Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.85))
	btn.add_theme_color_override("font_outline_color", color.darkened(0.55))
	var fs := font_size if font_size > 0 else 24
	btn.add_theme_constant_override("outline_size", clampi(int(fs * 0.24), 3, 11))
	btn.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	btn.add_theme_constant_override("shadow_offset_x", 0)
	btn.add_theme_constant_override("shadow_offset_y", 0)
	if _square_on():
		# 2026-12-25 둘째 의견 "버튼이 너무 똥글똥글해, 멋있는 네모네모로": 모서리를 깎은 금속 테두리 판 모양
		btn.add_theme_stylebox_override("normal", _metal(color, 0))
		btn.add_theme_stylebox_override("hover", _metal(color.lightened(0.1), 0))
		btn.add_theme_stylebox_override("focus", _metal(color.lightened(0.1), 0))
		btn.add_theme_stylebox_override("pressed", _metal(color.darkened(0.12), 1))
		btn.add_theme_stylebox_override("disabled", _metal(LOCKED, 2))
	else:
		var r := int(clampf(btn.custom_minimum_size.y * 0.5, 18, 48))
		btn.add_theme_stylebox_override("normal", _jelly(color, r, false))
		btn.add_theme_stylebox_override("hover", _jelly(color.lightened(0.08), r, false))
		btn.add_theme_stylebox_override("focus", _jelly(color.lightened(0.08), r, false))
		btn.add_theme_stylebox_override("pressed", _jelly(color.darkened(0.08), r, true))
		btn.add_theme_stylebox_override("disabled", _jelly(LOCKED, r, false))
	_press_anim(btn)


## 누르면 쏙 작아지고, 떼면 말랑하게 튀어 올라와요 (2026-12-06 주인님 "부드럽게"). 단추마다 한 번만 달아요.
static func _press_anim(btn: Button) -> void:
	if btn.has_meta("press_anim"):
		return
	btn.set_meta("press_anim", true)
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.button_down.connect(func() -> void:
		if btn.disabled:
			return
		btn.create_tween().tween_property(btn, "scale", Vector2(0.96, 0.96), 0.07))
	btn.button_up.connect(func() -> void:
		var tw := btn.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.22))


## 모든 창의 '닫기' 단추: 색·글씨 크기를 하나로 맞췄어요 (2026-12-23 UI 정리). 크기만 창에 맞게 넘겨요.
const CLOSE_COLOR := Color(0.74, 0.67, 0.62)
static func close_button(w := 240.0, h := 72.0) -> Button:
	return button("닫기", Vector2(w, h), 30, CLOSE_COLOR)


## 네모 금속 단추 (원격 설정 switches.square_buttons, 끄면 예전 둥근 젤리 단추)
static func _square_on() -> bool:
	return preload("res://scripts/remote_config.gd").on("square_buttons")


static var _metal_tex := {}


## 모서리를 깎은 금속 판 그림(회색)을 한 번만 만들어 두고, 단추 색으로 물들여서 써요.
## kind 0 = 보통, 1 = 눌림(안쪽이 눌려 어두움), 2 = 잠김
static func _metal(tint: Color, kind: int) -> StyleBoxTexture:
	if not _metal_tex.has(kind):
		const N := 48
		const CUT := 11.0
		var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
		for y in N:
			for x in N:
				var ex := mini(x, N - 1 - x)
				var ey := mini(y, N - 1 - y)
				var d := minf(float(mini(ex, ey)), float(ex + ey - CUT) * 0.7071)
				if d < 0.0:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
					continue
				var v: float
				var ty := float(y) / float(N - 1)
				if d < 1.6:
					v = 0.22    # 바깥 어두운 선
				elif d < 4.6:
					v = lerpf(1.0, 0.8, ty) if kind != 1 else lerpf(0.8, 0.95, ty)    # 금속 테두리 (눌리면 위아래가 뒤집혀 보여요)
					if d < 2.6:
						v = minf(v + 0.12, 1.0)    # 테두리 바깥쪽 반짝
				elif d < 5.6:
					v = 0.18    # 안쪽 어두운 선
				else:
					v = lerpf(0.92, 0.66, ty) if kind != 1 else lerpf(0.66, 0.78, ty)    # 판 안쪽: 위가 밝고 아래가 어두운 그라데이션
				if kind == 2:
					v = v * 0.85
				img.set_pixel(x, y, Color(v, v, v, 1.0))
		_metal_tex[kind] = ImageTexture.create_from_image(img)
	var sb := StyleBoxTexture.new()
	sb.texture = _metal_tex[kind]
	sb.modulate_color = tint
	sb.set_texture_margin_all(16.0)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8 if kind == 1 else 4
	sb.content_margin_bottom = 4 if kind == 1 else 8
	return sb


## 반투명 흰 유리 카드: 배경 풍경이 살짝 비치는 둥근 칸 (메뉴 목록 칸에 써요)
static func glass(radius := 30, tint := Color(1, 1, 1), alpha := 0.88) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(tint, alpha)
	s.set_corner_radius_all(radius)
	s.border_color = Color(1, 1, 1, 0.95)
	s.set_border_width_all(3)
	s.shadow_color = Color(0.15, 0.25, 0.4, 0.2)
	s.shadow_size = 14
	s.shadow_offset = Vector2(0, 6)
	s.anti_aliasing = true
	return s


static func _jelly(color: Color, radius: int, pressed: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = color.darkened(0.22)
	s.set_border_width_all(2)    # 얇고 부드러운 테두리 (2026-12-06 주인님 "세련되게")
	s.border_width_bottom = 4 if pressed else 7
	s.shadow_color = Color(0.2, 0.1, 0.15, 0.14 if pressed else 0.22)
	s.shadow_size = 4 if pressed else 14
	s.shadow_offset = Vector2(0, 3 if pressed else 8)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10 if pressed else 5
	s.content_margin_bottom = 3 if pressed else 8
	s.expand_margin_top = -2.0 if pressed else 0.0
	s.anti_aliasing = true
	return s


## 결과·멈춤 창 바탕이에요: 크림색에 분홍 테두리.
static func panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = CREAM
	s.set_corner_radius_all(40)
	s.set_border_width_all(2)
	s.border_width_bottom = 8
	s.border_color = Color(0.93, 0.85, 0.8)
	s.set_content_margin_all(36)
	s.shadow_color = Color(0.2, 0.08, 0.15, 0.35)
	s.shadow_size = 30
	s.shadow_offset = Vector2(0, 16)
	return s


## 창 뒤를 살짝 어둡게 (검정 대신 포근한 자주색)
const DIM := Color(0.2, 0.12, 0.2, 0.45)


## 화면 위 표시줄 바탕: 아래가 둥근 반투명 띠.
static func hud_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.25, 0.15, 0.25, 0.42)
	s.corner_radius_bottom_left = 30
	s.corner_radius_bottom_right = 30
	s.shadow_color = Color(0, 0, 0, 0.12)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	return s


static func round_box(color: Color, radius := 24, border := Color(1, 1, 1, 0.0), border_w := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	if border_w > 0:
		s.set_border_width_all(border_w)
		s.border_color = border
	return s


static func style_label(l: Label, font_size: int, color := COCOA, outline := Color(1, 1, 1, 0), outline_size := 0) -> void:
	l.add_theme_font_size_override("font_size", fs(font_size))
	l.add_theme_color_override("font_color", color)
	if outline_size > 0:
		l.add_theme_color_override("font_outline_color", outline)
		l.add_theme_constant_override("outline_size", outline_size)


# ---------------------------------------------------------------- 그리기 도우미

## 반짝이는 큰 눈이에요. look: 바라보는 쪽 (-1~1)
static func eye(ci: CanvasItem, c: Vector2, r: float, look := Vector2.ZERO, white := true) -> void:
	if white:
		ci.draw_circle(c, r, Color.WHITE)
	var p := c + look * r * 0.25
	var pr := r * (0.8 if white else 1.0)
	ci.draw_circle(p, pr, INK)
	ci.draw_circle(p + Vector2(-pr * 0.32, -pr * 0.36), pr * 0.36, Color.WHITE)
	ci.draw_circle(p + Vector2(pr * 0.35, pr * 0.3), pr * 0.16, Color(1, 1, 1, 0.9))


## 웃는 눈 (^ ^)
static func happy_eye(ci: CanvasItem, c: Vector2, r: float, color := INK) -> void:
	ci.draw_arc(c + Vector2(0, r * 0.4), r * 0.8, PI + 0.4, TAU - 0.4, 10, color, maxf(r * 0.35, 2.0))


static func blush(ci: CanvasItem, c: Vector2, r: float) -> void:
	_oval(ci, c, Vector2(r, r * 0.6), BLUSH)


## 작게 웃는 입 (w: 입 너비의 절반)
static func smile(ci: CanvasItem, c: Vector2, w: float, color := INK, open := false) -> void:
	if open:
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI * i / 12.0
			pts.append(c + Vector2(cos(a) * w, sin(a) * w * 0.9))
		ci.draw_colored_polygon(pts, Color(0.55, 0.15, 0.2))
		ci.draw_circle(c + Vector2(0, w * 0.55), w * 0.4, Color(1, 0.5, 0.55))
	else:
		ci.draw_arc(c, w, 0.35, PI - 0.35, 10, color, maxf(w * 0.35, 2.5))


## 몽글몽글 구름
static func cloud(ci: CanvasItem, c: Vector2, s: float, color := Color(1, 1, 1, 0.9)) -> void:
	ci.draw_circle(c + Vector2(-s * 0.55, s * 0.1), s * 0.45, color)
	ci.draw_circle(c + Vector2(s * 0.55, s * 0.12), s * 0.42, color)
	ci.draw_circle(c + Vector2(-s * 0.1, -s * 0.2), s * 0.6, color)
	ci.draw_circle(c + Vector2(s * 0.3, -s * 0.05), s * 0.45, color)
	ci.draw_rect(Rect2(c + Vector2(-s * 0.55, 0), Vector2(s * 1.1, s * 0.55)), color)


## 네 갈래 반짝이
static func sparkle(ci: CanvasItem, c: Vector2, r: float, color := Color(1, 1, 0.85)) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := i * PI / 4.0
		var rr := r if i % 2 == 0 else r * 0.28
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, color)


## 통통한 하트
static func heart(ci: CanvasItem, c: Vector2, s: float, color: Color, shine := true) -> void:
	ci.draw_circle(c + Vector2(-s * 0.45, -s * 0.2), s * 0.52, color)
	ci.draw_circle(c + Vector2(s * 0.45, -s * 0.2), s * 0.52, color)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-s * 0.93, 0.0), c + Vector2(s * 0.93, 0.0), c + Vector2(0, s * 0.92)]), color)
	if shine:
		ci.draw_circle(c + Vector2(-s * 0.5, -s * 0.32), s * 0.16, Color(1, 1, 1, 0.75))


## 둥근 별 (선 대신 통통한 모양)
static func star(ci: CanvasItem, c: Vector2, r: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.52
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, COCOA if filled else Color(0.6, 0.55, 0.5), 7.0, true)
	ci.draw_colored_polygon(pts, LEMON if filled else Color(0.88, 0.85, 0.8))
	if filled:
		ci.draw_circle(c + Vector2(-r * 0.22, -r * 0.18), r * 0.12, Color(1, 1, 1, 0.85))
		eye(ci, c + Vector2(-r * 0.18, r * 0.05), r * 0.09, Vector2.ZERO, false)
		eye(ci, c + Vector2(r * 0.18, r * 0.05), r * 0.09, Vector2.ZERO, false)


## 반투명 동그라미 물방울 무늬 (종이 바탕용)
static func dots(ci: CanvasItem, area: Vector2, color := CREAM_DOT, step := 90.0) -> void:
	var row := 0
	var y := 30.0
	while y < area.y + step:
		var x := 30.0 + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < area.x + step:
			ci.draw_circle(Vector2(x, y), 9, color)
			x += step
		y += step * 0.8
		row += 1


static func _oval(ci: CanvasItem, c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	ci.draw_colored_polygon(pts, col)


## 종이 바탕 (크림색 + 물방울)
class Paper extends Control:
	var color := CREAM

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), color)
		var step := 120.0
		var row := 0
		var y := 30.0
		while y < size.y + step:
			var x := 30.0 + (step * 0.5 if row % 2 == 1 else 0.0)
			while x < size.x + step:
				draw_circle(Vector2(x, y), 6, Color(CREAM_DOT, 0.55))
				x += step
			y += step * 0.8
			row += 1


## 크림 바탕 + 물방울 무늬 (메뉴 화면들이 같은 바탕을 써요)
static func paper(parent: Node) -> void:
	var bg := ColorRect.new()
	bg.color = CREAM
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	var d := Dots.new()
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(d)


class Dots extends Control:
	func _draw() -> void:
		var row := 0
		var y := 30.0
		while y < size.y + 90.0:
			var x := 30.0 + (45.0 if row % 2 == 1 else 0.0)
			while x < size.x + 90.0:
				draw_circle(Vector2(x, y), 9, Color(1.0, 0.89, 0.84))
				x += 90.0
			y += 72.0
			row += 1
