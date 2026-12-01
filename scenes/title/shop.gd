extends Control
## 똥 상점 (2026-11-29 사용자: "나중을 위한 상점 탭 준비").
## 지금은 자리만 있어요. 진짜로 사고파는 것(구글 플레이 결제)은 출시 준비 때 붙여요.
## 결제를 붙일 때: 구글 플레이 결제 플러그인, 어린이 대상 가족 정책, 환불·부모 동의 안내를 확인해요.
## 무작위 뽑기형 유료 상품은 넣지 않아요 (확률 공개 의무가 있고 어린이 게임에 맞지 않아요).

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const TITLE_SCENE := "res://scenes/title/title_screen.tscn"

## 진열대 (이름, 설명, 색). 값은 아직 정하지 않았어요.
const ITEMS := [
	["똥전 꾸러미", "똥전을 한 번에 많이 받아요", Color(1, 0.8, 0.3)],
	["광고 없애기", "광고 없이 이어하기와 똥전 2배", Color(0.6, 0.8, 1.0)],
	["반짝 옷 세트", "똥 옷장에 특별한 옷이 생겨요", Color(1, 0.6, 0.75)],
	["새 똥 친구", "새로운 똥 캐릭터를 데려와요", Color(0.6, 0.9, 0.6)],
]


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	Sound.ensure()
	var bg := ColorRect.new()
	bg.color = Cute.CREAM
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := Label.new()
	title.text = "똥 상점"
	title.position = Vector2(0, 50)
	title.size = Vector2(720, 80)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 64, Color(0.9, 0.45, 0.35), Color.WHITE, 12)
	add_child(title)
	var coins := Label.new()
	coins.name = "Coins"
	coins.text = "내 똥전 %d" % Save.survivor_coins()
	coins.position = Vector2(0, 140)
	coins.size = Vector2(720, 50)
	coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(coins, 32, Color(0.55, 0.35, 0.15))
	add_child(coins)
	var soon := Label.new()
	soon.text = "곧 문을 열어요!"
	soon.position = Vector2(0, 200)
	soon.size = Vector2(720, 50)
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(soon, 36, Color(0.9, 0.45, 0.35))
	add_child(soon)
	var list := VBoxContainer.new()
	list.position = Vector2(60, 280)
	list.size = Vector2(600, 760)
	list.add_theme_constant_override("separation", 22)
	add_child(list)
	for it in ITEMS:
		list.add_child(_card(String(it[0]), String(it[1]), it[2]))
	var back := Cute.button("처음으로", Vector2(300, 96), 36, Cute.PINK)
	back.name = "Btn_처음으로"
	back.position = Vector2(210, 1120)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	add_child(back)


func _card(item_name: String, desc: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(600, 160)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(24)
	sb.border_color = col.darkened(0.15)
	sb.set_border_width_all(6)
	sb.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	p.add_child(row)
	var dot := ColorRect.new()
	dot.color = col
	dot.custom_minimum_size = Vector2(90, 90)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	var col_box := VBoxContainer.new()
	col_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col_box)
	var n := Label.new()
	n.text = item_name
	Cute.style_label(n, 34, Color(0.35, 0.2, 0.12))
	col_box.add_child(n)
	var d := Label.new()
	d.text = desc
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(d, 24, Color(0.5, 0.38, 0.3))
	col_box.add_child(d)
	var tag := Label.new()
	tag.text = "준비 중"
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Cute.style_label(tag, 26, Color(0.6, 0.6, 0.6))
	row.add_child(tag)
	return p
