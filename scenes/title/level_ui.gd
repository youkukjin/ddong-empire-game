extends RefCounted
## 사용자 레벨 화면 도우미 (2026-12-06): 처음 화면 알약(Lv.12 + 경험치 바), 결과 창 줄, 레벨업 축하 연출.
const Cute := preload("res://scripts/art/cute.gd")
const Save := preload("res://scripts/save_data.gd")
const UserLevel := preload("res://scripts/user_level.gd")
const Remote := preload("res://scripts/remote_config.gd")
const I18n := preload("res://scripts/i18n.gd")
const Sound := preload("res://scripts/audio/sound.gd")


## 닉네임 옆 'Lv.12' 와 경험치 바가 든 알약. 레벨 기능이 꺼져 있으면 null.
static func make_pill(width := 300.0) -> Control:
	if not UserLevel.enabled():
		return null
	var inf := UserLevel.info()
	var pill := PanelContainer.new()
	pill.name = "LevelPill"
	var st := Cute.round_box(Color(0.3, 0.2, 0.3, 0.72), 28, Color(1, 0.85, 0.4), 3)
	st.set_content_margin_all(8)
	pill.add_theme_stylebox_override("panel", st)
	pill.custom_minimum_size = Vector2(width, 0)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(col)
	var l := Label.new()
	l.name = "Text"
	l.text = "Lv.%d  %s" % [int(inf.level), Save.nickname()]
	l.clip_text = true
	Cute.style_label(l, 24, Color(1, 0.95, 0.75), Color(0.2, 0.1, 0.1), 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	col.add_child(bar(inf, width - 20.0, 10.0))
	return pill


## 레벨 L에서 받는 효과 {atk(공격 +%), def(받는 피해 -%)} (원격 설정 user_level_bonus 그대로)
static func effect_of(level: int) -> Dictionary:
	var b := Remote.num("user_level_bonus") * float(level)
	return {"atk": int(round(b * 100.0)), "def": int(round((1.0 - 1.0 / (1.0 + b)) * 100.0))}


## '공격 +12% · 받는 피해 -11%' 한 줄
static func effect_text(level: int) -> String:
	var e := effect_of(level)
	return I18n.t("공격 +%d%% · 받는 피해 -%d%%") % [int(e.atk), int(e.def)]


## 경험치 바 (가득 차면 최고 레벨)
static func bar(inf: Dictionary, w: float, h: float) -> Control:
	var b := ProgressBar.new()
	b.name = "XpBar"
	b.show_percentage = false
	b.custom_minimum_size = Vector2(w, h)
	b.max_value = maxf(float(inf.need), 1.0)
	b.value = float(inf.into) if int(inf.need) > 0 else b.max_value
	b.add_theme_stylebox_override("background", Cute.round_box(Color(0.15, 0.1, 0.15, 0.8), 8))
	b.add_theme_stylebox_override("fill", Cute.round_box(Color(1, 0.8, 0.25), 8))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## 결과 창 한 줄: 이번 판 경험치, 레벨업, 남은 경험치
static func result_text(r: Dictionary) -> String:
	if r.is_empty() or int(r.gain) <= 0:
		return ""
	var inf: Dictionary = r.info
	var s := "사용자 경험치 +%d   Lv.%d" % [int(r.gain), int(inf.level)]
	if int(inf.need) > 0:
		s += " (%d/%d)" % [int(inf.into), int(inf.need)]
	else:
		s += " (최고 레벨!)"
	if int(r.to) > int(r.from):
		s += "\n레벨 업! Lv.%d → Lv.%d   똥전 +%d" % [int(r.from), int(r.to), int(r.coins)]
	s += "\n" + effect_text(int(inf.level))
	return s


## 레벨업 축하: 금빛 둥근 배지가 통통 튀며 나오고 별이 사방으로 터져요. 누르거나 2.6초 뒤에 사라져요.
static func celebrate(parent: Control, r: Dictionary) -> Control:
	if r.is_empty() or int(r.to) <= int(r.from):
		return null
	var root := Control.new()
	root.name = "LevelUp"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(root)
	var dim := ColorRect.new()
	dim.color = Cute.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var c := Vector2(360, 560)
	# 별 터짐
	for i in 18:
		var star := Label.new()
		star.text = "★"
		Cute.style_label(star, 40 + (i % 3) * 14, [Color(1, 0.85, 0.2), Color(1, 0.6, 0.7), Color(0.6, 0.9, 1.0)][i % 3], Color(0.4, 0.2, 0.1), 5)
		star.position = c
		star.pivot_offset = Vector2(20, 24)
		star.scale = Vector2.ZERO
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(star)
		var ang := TAU * float(i) / 18.0 + 0.2
		var far := c + Vector2(cos(ang), sin(ang)) * (240.0 + 90.0 * float(i % 2))
		var tw := root.create_tween().set_parallel(true)
		tw.tween_property(star, "position", far, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
		tw.tween_property(star, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_delay(0.15)
		tw.tween_property(star, "rotation", 1.2 * (1.0 if i % 2 == 0 else -1.0), 1.4)
	# 금빛 배지
	var badge := PanelContainer.new()
	var st := Cute.round_box(Color(1, 0.82, 0.28), 90, Color(1, 0.95, 0.6), 8)
	st.set_content_margin_all(26)
	st.shadow_color = Color(0.3, 0.15, 0.05, 0.5)
	st.shadow_size = 24
	st.shadow_offset = Vector2(0, 12)
	badge.add_theme_stylebox_override("panel", st)
	badge.custom_minimum_size = Vector2(560, 300)
	badge.position = c - Vector2(280, 160)
	badge.pivot_offset = Vector2(280, 150)
	badge.scale = Vector2.ZERO
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(badge)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(col)
	for it in [["레벨 업!", 46, Color(1, 1, 1)], ["Lv.%d" % int(r.to), 96, Color(1, 1, 1)],
			["똥전 +%d" % int(r.coins), 34, Color(0.45, 0.25, 0.1)], [effect_text(int(r.to)), 28, Color(0.45, 0.25, 0.1)]]:
		var l := Label.new()
		l.text = it[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Cute.style_label(l, int(it[1]), it[2], Color(0.5, 0.28, 0.1), 8 if int(it[1]) > 40 else 0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
	var tb := root.create_tween()
	tb.tween_property(badge, "scale", Vector2(1.12, 1.12), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tb.tween_property(badge, "scale", Vector2.ONE, 0.15)
	Sound.jingle(true)
	var close := func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	root.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			close.call())
	root.get_tree().create_timer(2.6).timeout.connect(close)
	return root

