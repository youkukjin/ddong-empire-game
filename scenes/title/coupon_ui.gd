extends RefCounted
## 쿠폰 입력 창 (처음 화면 왼쪽 위 '쿠폰' 단추). 코드를 넣고 '받기'를 누르면 목록을 받아 맞춰 봐요.
## 쓰는 법: CouponUI.open(parent) -> 창(ColorRect, 이름 "Coupon")

const Cute := preload("res://scripts/art/cute.gd")
const Coupon := preload("res://scripts/coupon.gd")
const Operator := preload("res://scripts/operator_mode.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const INK := Color(0.35, 0.2, 0.12)


static func make_button(on_press: Callable) -> Button:
	var b := Cute.button("쿠폰", Vector2(130, 72), 28, Color(0.7, 0.55, 1.0))
	b.name = "Btn_쿠폰"
	b.pressed.connect(on_press)
	return b


static func open(parent: Node, server_url := "") -> Control:
	var old := parent.get_node_or_null("Coupon")
	if old:
		return old
	var shade := ColorRect.new()
	shade.name = "Coupon"
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(720, 1280)
	parent.add_child(shade)
	var box := PanelContainer.new()
	box.position = Vector2(50, 170)    # 키보드가 올라와도 가리지 않게 위쪽
	box.size = Vector2(620, 650)
	box.add_theme_stylebox_override("panel", Cute.panel_style())
	shade.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	box.add_child(col)
	var head := Label.new()
	head.text = "쿠폰 입력"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, INK)
	col.add_child(head)
	var hint := Label.new()
	hint.text = "받은 코드 12글자를 넣어 주세요"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(hint, 26, Color(0.5, 0.35, 0.25))
	col.add_child(hint)
	var edit := LineEdit.new()
	edit.name = "CodeEdit"
	edit.placeholder_text = "ABCD-EFGH-JKLM"
	edit.max_length = 20
	edit.custom_minimum_size = Vector2(540, 76)
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.add_theme_font_size_override("font_size", 36)
	edit.add_theme_color_override("font_color", INK)
	for st in ["normal", "focus"]:
		var sb := Cute.round_box(Color(1, 1, 1), 16, Color(0.75, 0.55, 0.35), 4)
		sb.set_content_margin_all(10)
		edit.add_theme_stylebox_override(st, sb)
	col.add_child(edit)
	var msg := Label.new()
	msg.name = "Msg"
	msg.custom_minimum_size = Vector2(540, 120)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(msg, 28, INK)
	col.add_child(msg)
	var idrow := HBoxContainer.new()
	idrow.alignment = BoxContainer.ALIGNMENT_CENTER
	idrow.add_theme_constant_override("separation", 12)
	col.add_child(idrow)
	var idl := Label.new()
	idl.name = "GiftId"
	idl.text = "내 선물 번호  %s" % Coupon.device_id()
	Cute.style_label(idl, 24, Color(0.5, 0.35, 0.25))
	idrow.add_child(idl)
	var cp := Cute.button("복사", Vector2(110, 52), 24, Color(0.7, 0.55, 1.0))
	cp.name = "Btn_번호복사"
	cp.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(Coupon.device_id())
		msg.text = "복사했어요! 운영자에게 알려 주세요")
	idrow.add_child(cp)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)
	var go := Cute.button("받기", Vector2(240, 72), 30, Color(1, 0.72, 0.3))
	go.name = "Btn_받기"
	row.add_child(go)
	var close := Cute.button("닫기", Vector2(240, 72), 30, Cute.PINK)
	close.name = "Btn_닫기"
	close.pressed.connect(shade.queue_free)
	row.add_child(close)
	var run := func() -> void:
		var code := edit.text
		var op := Operator.try_code(Coupon.normalize(code))
		if op != "":
			msg.text = op
			edit.text = ""
			Sound.play("coin")
			return
		if Coupon.normalize(code).length() != Coupon.CODE_LEN:
			msg.text = "코드는 12글자예요 (예: ABCD-EFGH-JKLM)"
			return
		go.disabled = true
		msg.text = "확인하는 중..."
		Coupon.redeem(parent.get_tree(), code, func(r: Dictionary) -> void:
			if not is_instance_valid(shade):
				return
			go.disabled = false
			msg.text = _result_text(r)
			if r.ok:
				edit.text = ""
				Sound.play("coin"), server_url)
	go.pressed.connect(run)
	edit.text_submitted.connect(func(_t: String) -> void: run.call())
	Cute.touch_scroll(shade)
	return shade


static func _result_text(r: Dictionary) -> String:
	if not r.ok:
		return String(r.msg)
	var parts: Array = []
	if int(r.coins) > 0:
		parts.append("똥전 %s개" % _comma(int(r.coins)))
	for n in r.runes:
		parts.append("룬 %s" % n)
	return "%s\n%s" % [r.msg, ", ".join(parts)]


static func _comma(n: int) -> String:
	var t := str(n)
	var out := ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0:
			out += ","
		out += t[i]
	return out
