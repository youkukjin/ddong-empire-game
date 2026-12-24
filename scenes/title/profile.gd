extends Control
const LevelUI := preload("res://scenes/title/level_ui.gd")
const Badges := preload("res://scripts/badges.gd")
const BadgeModels := preload("res://scripts/view3d/badge_models.gd")
const UserLevel := preload("res://scripts/user_level.gd")
## 내 이름과 나라 (2026-11-28 사용자: "닉네임을 만들고 순위에는 닉네임과 나라 국기").
## 지금은 이 기기의 순위표에 보여요. 다른 사람과 겨루는 세계 순위는 출시 때 붙여요.

const I18n := preload("res://scripts/i18n.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const FlagIcon := preload("res://scripts/art/flag_icon.gd")
const NickPick := preload("res://scripts/nick_pick.gd")
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"

var name_edit: Label
var warn_label: Label
var flag_buttons := {}
var preview: FlagIcon
var chosen := "KR"


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	Sound.ensure()
	var bg := ColorRect.new()
	bg.color = Cute.CREAM
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := Label.new()
	title.text = "내 이름과 나라"
	title.position = Vector2(0, 50)
	title.size = Vector2(720, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 56, Cute.PINK.darkened(0.15), Color.WHITE, 10)
	add_child(title)
	chosen = Save.country()
	preview = FlagIcon.new(chosen)
	preview.position = Vector2(285, 150)
	preview.size = Vector2(150, 100)
	add_child(preview)
	var hint := Label.new()
	hint.text = "내 이름 (바꾸려면 다시 뽑기)"
	hint.position = Vector2(0, 280)
	hint.size = Vector2(720, 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(hint, 28, Cute.COCOA)
	add_child(hint)
	name_edit = Label.new()
	name_edit.name = "NameEdit"
	name_edit.text = Save.nickname()
	name_edit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_edit.position = Vector2(140, 325)
	name_edit.size = Vector2(440, 84)
	name_edit.add_theme_font_override("font", load(Cute.FONT_PATH))
	name_edit.add_theme_font_size_override("font_size", 40)
	name_edit.add_theme_color_override("font_color", Cute.COCOA)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1)
	sb.set_corner_radius_all(18)
	sb.border_color = Cute.COCOA
	sb.set_border_width_all(4)
	name_edit.add_theme_stylebox_override("normal", sb)
	add_child(name_edit)
	var reroll := Cute.button("다시 뽑기", Vector2(200, 64), 28, Cute.MINT)
	reroll.position = Vector2(260, 415)
	reroll.pressed.connect(func() -> void:
		name_edit.text = NickPick.roll()
		Sound.play("click", 1.0, -8.0))
	add_child(reroll)
	if UserLevel.enabled():
		var inf := UserLevel.info()
		var card := PanelContainer.new()
		card.name = "LevelCard"
		var lst := Cute.round_box(Color(0.3, 0.2, 0.3, 0.8), 28, Color(1, 0.85, 0.4), 3)
		lst.set_content_margin_all(14)
		card.add_theme_stylebox_override("panel", lst)
		card.position = Vector2(110, 826)
		card.custom_minimum_size = Vector2(500, 0)
		var cc := VBoxContainer.new()
		cc.add_theme_constant_override("separation", 8)
		card.add_child(cc)
		var ll := Label.new()
		ll.text = "Lv.%d" % int(inf.level)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Cute.style_label(ll, 32, Color(1, 0.95, 0.75), Color(0.2, 0.1, 0.1), 5)
		cc.add_child(ll)
		cc.add_child(LevelUI.bar(inf, 470.0, 16.0))
		var xl := Label.new()
		xl.text = "경험치 %d/%d" % [int(inf.into), int(inf.need)] if int(inf.need) > 0 else "최고 레벨!"
		xl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Cute.style_label(xl, 24, Color(1, 0.95, 0.75), Color(0.2, 0.1, 0.1), 4)
		cc.add_child(xl)
		for ln in [[LevelUI.effect_text(int(inf.level)), 28], [I18n.t("다음 레벨 보상 똥전 +%d") % int(Remote.num("user_level_coins")), 26]]:
			var el := Label.new()
			el.text = ln[0]
			el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Cute.style_label(el, int(ln[1]), Color(0.7, 1.0, 0.7) if int(ln[1]) == 28 else Color(1, 0.9, 0.5), Color(0.2, 0.1, 0.1), 4)
			cc.add_child(el)
		var shown := Badges.showcase() if Badges.on() else []
		if not shown.is_empty():    # 배지 진열대 (2026-12-13 수집): 고른 메달 최대 3개
			var br := HBoxContainer.new()
			br.name = "BadgeShelf"
			br.alignment = BoxContainer.ALIGNMENT_CENTER
			br.add_theme_constant_override("separation", 16)
			for bid in shown:
				var bd := Badges.get_badge(String(bid))
				br.add_child(BadgeModels.make_view(String(bd.shape), bd.col, Vector2(96, 96)))
			cc.add_child(br)
			cc.move_child(br, 0)
		add_child(card)
	var i := 0
	for c in FlagIcon.COUNTRIES:
		if not Remote.country_open(String(c), Save.country()):
			continue    # 아직 안 열린 나라는 안 보여요 (열리면 원격 설정으로 나타나요)
		var b := Cute.button("", Vector2(150, 150), 24, Color(1, 0.92, 0.8))
		b.name = "Flag_" + c
		b.position = Vector2(30 + (i % 4) * 170, 460 + (i / 4) * 180)
		b.pressed.connect(_pick.bind(String(c)))
		add_child(b)
		var f := FlagIcon.new(String(c))
		f.position = Vector2(25, 20)
		f.size = Vector2(100, 66)
		b.add_child(f)
		var l := Label.new()
		l.text = String(FlagIcon.COUNTRIES[c])
		l.position = Vector2(0, 96)
		l.size = Vector2(150, 40)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Cute.style_label(l, 26, Cute.COCOA)
		b.add_child(l)
		flag_buttons[c] = b
		i += 1
	var save := Cute.button("저장하고 돌아가기", Vector2(460, 100), 34, Cute.MINT)
	save.name = "Btn_저장"
	save.position = Vector2(130, 1160)
	save.pressed.connect(_save)
	add_child(save)
	_refresh()


## 안내 글씨 (잠깐 보였다가 사라져요)
func _warn(text: String) -> void:
	if warn_label == null:
		warn_label = Label.new()
		warn_label.name = "Warn"
		warn_label.position = Vector2(10, 410)
		warn_label.size = Vector2(700, 44)
		warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Cute.style_label(warn_label, 28, Color(0.85, 0.2, 0.2), Color.WHITE, 8)
		add_child(warn_label)
	warn_label.text = text
	Sound.play("hurt", 1.0, -8.0)


## 잠긴 나라 표시: 어두운 막 + 자물쇠 (눌러도 못 고름)
func _lock_badge(b: Button) -> void:
	var dim := ColorRect.new()
	dim.name = "Lock"
	dim.color = Color(0.25, 0.2, 0.2, 0.55)
	dim.size = b.size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(dim)
	var lk := Control.new()
	lk.position = Vector2(55, 28)
	lk.size = Vector2(40, 50)
	lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lk.draw.connect(func() -> void:
		lk.draw_arc(Vector2(20, 18), 11, PI, TAU, 16, Color(0.75, 0.75, 0.8), 6.0)
		lk.draw_line(Vector2(9, 18), Vector2(9, 26), Color(0.75, 0.75, 0.8), 6.0)
		lk.draw_line(Vector2(31, 18), Vector2(31, 26), Color(0.75, 0.75, 0.8), 6.0)
		lk.draw_rect(Rect2(2, 24, 36, 24), Color(0.35, 0.2, 0.1))
		lk.draw_rect(Rect2(4, 26, 32, 10), Color(1, 0.8, 0.25))
		lk.draw_rect(Rect2(4, 36, 32, 10), Color(0.9, 0.62, 0.12))
		lk.draw_circle(Vector2(20, 35), 4, Color(0.3, 0.18, 0.08)))
	b.add_child(lk)


func _pick(c: String) -> void:
	if not Remote.country_open(c, Save.country()):
		_warn("아직 열리지 않은 나라예요")
		return
	chosen = c
	Sound.play("power", 1.3, -6.0)
	_refresh()


func _refresh() -> void:
	preview.code = chosen
	for c in flag_buttons:
		Cute.style_button(flag_buttons[c], Cute.MINT if c == chosen else Color(1, 0.92, 0.8), 24)


func _save() -> void:
	Save.set_nickname(name_edit.text)
	Save.set_country(chosen)
	get_tree().change_scene_to_file(SELECT_SCENE)
