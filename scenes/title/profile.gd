extends Control
## 내 이름과 나라 (2026-11-28 사용자: "닉네임을 만들고 순위에는 닉네임과 나라 국기").
## 지금은 이 기기의 순위표에 보여요. 다른 사람과 겨루는 세계 순위는 출시 때 붙여요.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const FlagIcon := preload("res://scripts/art/flag_icon.gd")
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"

var name_edit: LineEdit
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
	hint.text = "이름 (8글자까지)"
	hint.position = Vector2(0, 280)
	hint.size = Vector2(720, 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(hint, 28, Cute.COCOA)
	add_child(hint)
	name_edit = LineEdit.new()
	name_edit.name = "NameEdit"
	name_edit.text = Save.nickname()
	name_edit.max_length = 8
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	name_edit.add_theme_stylebox_override("focus", sb)
	add_child(name_edit)
	var i := 0
	for c in FlagIcon.COUNTRIES:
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
	save.position = Vector2(130, 1120)
	save.pressed.connect(_save)
	add_child(save)
	_refresh()


func _pick(c: String) -> void:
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
