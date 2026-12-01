extends Control
## 타이틀 화면: 게임 제목과 시작 버튼을 보여줘요.
## 시작하기를 누르면 1장 '등장' 스테이지로 가요.
## "상점"은 나중에 물건을 팔 자리예요 (지금은 준비 중).
## 배경은 3D 무대예요 (제안): 불타는 밤 마을, 거대한 보라색 가시 드래곤, 검을 치켜든 3D 똥 왕자.

const Sound := preload("res://scripts/audio/sound.gd")
const STAGE_SCENE := "res://scenes/chapter1/stage1.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const SHOP_SCENE := "res://scenes/title/shop.tscn"
const RANK_SCENE := "res://scenes/title/ranking.tscn"
const SURVIVOR_LOBBY := "res://scenes/title/chapter_select.tscn"
const SurvivorRules := preload("res://scenes/survivor/survivor_rules.gd")
const Session := preload("res://scripts/game_session.gd")
const Save := preload("res://scripts/save_data.gd")
const Chapters := preload("res://scripts/chapters.gd")
const Cute := preload("res://scripts/art/cute.gd")
const StageView := preload("res://scripts/view3d/stage_view.gd")
const Prince3D := preload("res://scripts/view3d/prince_3d.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const Dragon3D := preload("res://scripts/view3d/dragon_3d.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Remote := preload("res://scripts/remote_config.gd")
const AppVersion := preload("res://scripts/app_version.gd")
const Attendance := preload("res://scripts/attendance.gd")
const AttendanceUI := preload("res://scenes/title/attendance_ui.gd")

@onready var start_button: Button = %StartButton
@onready var hard_button: Button = %HardButton
@onready var select_button: Button = %SelectButton
@onready var title_label: Label = %TitleLabel


var tester_gift := 0    # 이번에 켤 때 받은 테스터 감사 똥전 (0이면 없음)


func _ready() -> void:
	tester_gift = Save.grant_tester_gift()    # 다른 저장보다 먼저: 예전 기록이 있던 기기인지 봐요
	# 원격 설정 받기 (앱을 켤 때 한 번, 뒤에서). 실패해도 마지막 사본이나 기본값으로 그대로 놀아요.
	Remote.fetch(get_tree(), _on_remote_config)
	_check_update.call_deferred()    # 이미 받아 둔 설정(로딩 화면에서 받았거나 지난번 사본)으로 바로 확인
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	Sound.ensure()
	if StageView.can_show():
		$Background.visible = false
		_build_3d()
	Session.restore()
	_add_mode_buttons()
	Cute.style_button(start_button, Cute.CARAMEL, 26)
	Cute.style_button(hard_button, Cute.LILAC, 26)
	Cute.style_button(select_button, Cute.MINT, 26)
	for b in [start_button, hard_button, select_button]:
		b.custom_minimum_size = Vector2(220, 60)
	# 제목은 맨 위, 버튼은 작게 아래에 모아서 드래곤과 왕자가 잘 보이게 (2026-11-28 사용자 요청)
	var vb: Control = title_label.get_parent()
	vb.remove_child(title_label)
	add_child(title_label)
	title_label.position = Vector2(0, 70)
	title_label.size = Vector2(720, 150)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)
	for b in [start_button, select_button]:
		b.reparent(row)
	# 순위표 (2026-11-29 사용자: "순위를 보는 곳이 없네")
	var rank_btn := Cute.button("순위표", Vector2(180, 60), 24, Color(1, 0.72, 0.3))
	rank_btn.name = "Btn_순위표"
	rank_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(RANK_SCENE))
	row.add_child(rank_btn)
	var sound_btn := Cute.button("소리 설정", Vector2(180, 60), 24, Color(0.6, 0.75, 1.0))
	sound_btn.name = "Btn_소리설정"
	sound_btn.pressed.connect(_open_sound_settings)
	row.add_child(sound_btn)
	_add_cloud_button(row)
	start_button.text = "처음부터"
	start_button.visible = false    # 처음 화면에서는 빼고 스토리 모드 안으로 (2026-11-29 사용자: "첫 페이지에서 처음부터는 빼고 스토리 모드 안에 넣어")
	start_button.pressed.connect(_on_start_pressed.bind(false))
	hard_button.pressed.connect(_on_start_pressed.bind(true))
	hard_button.visible = false    # 어려움 모드는 없앴어요 (2026-11-28 사용자 요청)
	# 장 고르기는 빼고 그 자리에 상점 (2026-11-29 사용자: "장고르기는 삭제하고 나중을 위한 상점 탭")
	select_button.text = "상점"
	select_button.name = "ShopButton"
	Cute.style_button(select_button, Color(1, 0.55, 0.5), 26)
	select_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(SHOP_SCENE))
	select_button.visible = false    # 상점은 일단 뺐어요 (2026-11-29 사용자: "상점은 일단 빼두자")
	_play_title_bounce()
	_add_attendance_button()
	if tester_gift > 0:
		_show_tester_gift(tester_gift)


## 30일 출석 똥통 (2026-11-30 사용자: "출석체크 하루에 한번 똥통열면 똥전, 30일 출석").
## 오른쪽 위 작은 똥통 단추. 오늘 똥통을 안 열었으면 빨간 점이 콩콩 뛰어요. 원격 설정으로 끌 수 있어요.
var attend_button: Control = null


func _add_attendance_button() -> void:
	if not Attendance.enabled():
		return
	attend_button = AttendanceUI.make_button(open_attendance)
	attend_button.position = Vector2(560, 268)
	add_child(attend_button)


func open_attendance() -> Control:
	if get_node_or_null("Attendance"):
		return get_node("Attendance")
	return AttendanceUI.open(self, func() -> void:
		if attend_button and is_instance_valid(attend_button):
			AttendanceUI.refresh_button(attend_button))


## 클라우드 저장 (구글 Play 게임즈). 처음에는 "구글 연동" 버튼, 연동되면 "구글 연동됨"으로 바뀌어요.
## 클라우드에서 더 최근 저장을 받으면 처음 화면을 다시 그려요 (똥전·기록이 바로 보이게).
var _cloud_btn: Button = null


func _add_cloud_button(row: Control) -> void:
	var cloud := get_node_or_null("/root/CloudSave")
	if cloud == null:
		return
	cloud.restored.connect(_on_cloud_restored)
	# 맨 아래 작은 글씨로 클라우드 상태를 한 줄 보여 줘요 (문제를 찾을 때 봐요)
	# 버튼 줄 아래, 같은 세로 줄(Center)에 넣어서 버튼과 겹치지 않게 해요
	var st := Label.new()
	st.name = "CloudStatus"
	st.custom_minimum_size = Vector2(600, 0)
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.add_theme_font_size_override("font_size", 22)
	st.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	st.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	st.add_theme_constant_override("outline_size", 8)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vb: Node = row.get_parent()
	vb.add_child(st)
	vb.move_child(st, row.get_index() + 1)
	cloud.status_changed.connect(func() -> void: st.text = cloud.note)
	st.text = cloud.note
	if not cloud.available():
		return
	_cloud_btn = Cute.button("구글 연동", Vector2(180, 60), 24, Color(0.55, 0.85, 0.6))
	_cloud_btn.name = "Btn_구글저장"
	_cloud_btn.pressed.connect(func() -> void: cloud.sign_in())
	row.add_child(_cloud_btn)
	cloud.status_changed.connect(_refresh_cloud_button)
	_refresh_cloud_button()


func _refresh_cloud_button() -> void:
	var cloud := get_node_or_null("/root/CloudSave")
	if _cloud_btn and is_instance_valid(_cloud_btn) and cloud:
		# 연동 전: "구글 연동" (누르면 구글 로그인 창). 연동 뒤: "구글 연동됨" (저장·불러오기는 자동)
		_cloud_btn.text = "구글 연동됨" if cloud.signed_in else "구글 연동"
		_cloud_btn.disabled = cloud.signed_in or cloud.busy


func _on_cloud_restored() -> void:
	if is_inside_tree():
		get_tree().reload_current_scene()


## 소리 설정 창: 배경음과 효과음 크기를 따로 (2026-11-29 사용자: "초반 설정에서 소리 조정이 가능했으면")
var _sound_panel: Control = null


func _open_sound_settings() -> void:
	if _sound_panel and is_instance_valid(_sound_panel):
		_sound_panel.visible = true
		return
	var shade := ColorRect.new()
	shade.name = "SoundSettings"
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(720, 1280)
	add_child(shade)
	_sound_panel = shade
	var box := PanelContainer.new()
	box.position = Vector2(80, 380)
	box.size = Vector2(560, 440)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.9)
	sb.set_corner_radius_all(26)
	sb.border_color = Color(0.45, 0.3, 0.2)
	sb.set_border_width_all(6)
	sb.set_content_margin_all(30)
	box.add_theme_stylebox_override("panel", sb)
	shade.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	box.add_child(col)
	var head := Label.new()
	head.text = "소리 설정"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, Color(0.35, 0.2, 0.12))
	col.add_child(head)
	for item in [["배경음", Sound.music_volume(), "Music"], ["효과음", Sound.sfx_volume(), "SFX"]]:
		var lab := Label.new()
		lab.text = String(item[0])
		Cute.style_label(lab, 30, Color(0.35, 0.2, 0.12))
		col.add_child(lab)
		var sl := HSlider.new()
		sl.name = "Slider_" + String(item[2])
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(item[1])
		sl.custom_minimum_size = Vector2(480, 56)
		# 아이도 잡기 쉽게 굵은 막대와 큰 동그라미
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.85, 0.75, 0.62)
		track.set_corner_radius_all(12)
		track.content_margin_top = 12
		track.content_margin_bottom = 12
		var fill := track.duplicate() as StyleBoxFlat
		fill.bg_color = Color(1, 0.6, 0.3)
		sl.add_theme_stylebox_override("slider", track)
		sl.add_theme_stylebox_override("grabber_area", fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", fill)
		var knob := GradientTexture2D.new()
		knob.width = 48
		knob.height = 48
		knob.fill = GradientTexture2D.FILL_RADIAL
		knob.fill_from = Vector2(0.5, 0.5)
		knob.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 0.95, 0.85))
		g.set_color(1, Color(1, 0.95, 0.85, 0.0))
		g.add_point(0.78, Color(0.55, 0.35, 0.2))
		g.add_point(0.8, Color(0.55, 0.35, 0.2, 0.0))
		knob.gradient = g
		sl.add_theme_icon_override("grabber", knob)
		sl.add_theme_icon_override("grabber_highlight", knob)
		col.add_child(sl)
		sl.value_changed.connect(func(_v: float) -> void:
			var m: HSlider = col.get_node("Slider_Music")
			var f: HSlider = col.get_node("Slider_SFX")
			Sound.set_volumes(m.value, f.value)
			if item[2] == "SFX":
				Sound.play("coin"))
	var close := Cute.button("닫기", Vector2(220, 70), 30, Cute.PINK)
	close.name = "Btn_닫기"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: shade.visible = false)
	col.add_child(close)


var story_button: Button = null
var survivor_button: Button = null


## 처음 화면에서 바로 고르는 두 모드 (2026-11-28 사용자: "여기서 바로 스토리 모드와 서바이버 모드").
## 스토리 모드는 이어할 장부터, 서바이버 모드는 무대·캐릭터를 고르는 곳으로 가요.
func _add_mode_buttons() -> void:
	var parent := start_button.get_parent()
	var n := Save.continue_chapter(Chapters.COUNT) if Save.has_progress() else 1
	var sub := "%d장부터 이어하기" % n if Save.has_progress() else "1장부터 시작"
	story_button = Cute.button("스토리 모드\n" + sub, Vector2(460, 112), 32, Cute.PINK)
	story_button.name = "StoryButton"
	story_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(story_button)
	parent.move_child(story_button, start_button.get_index())
	story_button.pressed.connect(_on_story_pressed.bind(n))
	survivor_button = Cute.button("서바이버 모드\n" + SurvivorRules.STAGES[Save.survivor_stage()].name, Vector2(460, 112), 32, Color(1, 0.72, 0.25))
	survivor_button.name = "SurvivorButton"
	survivor_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(survivor_button)
	parent.move_child(survivor_button, start_button.get_index())
	survivor_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(SURVIVOR_LOBBY))
	# 자리 바꿈 (2026-11-29 사용자: "서바이버 모드와 스토리모드 자리 바꿔줘"): 서바이버가 위, 스토리가 아래
	parent.move_child(survivor_button, story_button.get_index())


func _on_story_pressed(n: int) -> void:
	if not Save.has_progress():
		story_button.disabled = true
		_on_start_pressed(false)
		return
	_open_story_menu(n)


## 스토리 모드: 이어하기 / 처음부터 고르는 작은 창
var _story_panel: Control = null


func _open_story_menu(n: int) -> void:
	if _story_panel and is_instance_valid(_story_panel):
		_story_panel.visible = true
		return
	var shade := ColorRect.new()
	shade.name = "StoryMenu"
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(720, 1280)
	add_child(shade)
	_story_panel = shade
	var box := PanelContainer.new()
	box.position = Vector2(110, 420)
	box.size = Vector2(500, 400)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.9)
	sb.set_corner_radius_all(26)
	sb.border_color = Color(0.45, 0.3, 0.2)
	sb.set_border_width_all(6)
	sb.set_content_margin_all(30)
	box.add_theme_stylebox_override("panel", sb)
	shade.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	box.add_child(col)
	var head := Label.new()
	head.text = "스토리 모드"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, Color(0.35, 0.2, 0.12))
	col.add_child(head)
	var cont := Cute.button("%d장부터 이어하기" % n, Vector2(440, 96), 32, Cute.PINK)
	cont.name = "Btn_이어하기"
	cont.pressed.connect(_continue_story.bind(n))
	col.add_child(cont)
	var fresh := Cute.button("처음부터", Vector2(440, 80), 28, Cute.CARAMEL)
	fresh.name = "Btn_처음부터"
	fresh.pressed.connect(_on_start_pressed.bind(false))
	col.add_child(fresh)
	var close := Cute.button("닫기", Vector2(440, 64), 24, Color(0.75, 0.7, 0.65))
	close.name = "Btn_닫기"
	close.pressed.connect(func() -> void: shade.visible = false)
	col.add_child(close)


func _continue_story(n: int) -> void:
	story_button.disabled = true
	Session.hard_mode = false
	# 1장은 중간 저장이 있으면 거기서부터 (5·6장 중간 저장은 그 장이 알아서 불러요)
	Session.resume_checkpoint = n == 1 and Session.has_checkpoint
	get_tree().change_scene_to_file(Chapters.scene(n))


func _on_start_pressed(hard: bool) -> void:
	start_button.disabled = true
	hard_button.disabled = true
	Session.hard_mode = hard
	Session.clear_checkpoint()
	get_tree().change_scene_to_file(Chapters.scene(1))


## 귀여운 제목 (2026-11-29 사용자: "제목 글자를 좀 더 귀엽게, 너무 밋밋해").
## 한 가지 노란 색에 두꺼운 초코 테두리, 살짝 기울여서 하나씩 통통 튀어요.
const TITLE_COLOR := Color(1.0, 0.8, 0.22)    # 한 가지 색: 노란 꿀색 (2026-11-29 사용자: "알록달록은 빼고")
var _title_chars: Array[Label] = []


const TitleLogo := preload("res://scripts/art/title_logo.gd")
const LOGO_STYLE := 0    # 아드님 표지 글씨 (0 한 줄, 1 두 줄, 2 스티커) (2026-11-29)


func _play_title_bounce() -> void:
	title_label.modulate.a = 0.0    # 원래 제목 글은 자리만 지키고, 귀여운 글자를 위에 올려요
	if LOGO_STYLE >= 0:
		var logo := TitleLogo.new(LOGO_STYLE)
		logo.name = "CuteTitle"
		logo.position = Vector2(0, 30)
		add_child(logo)
		return
	var box := Control.new()
	box.name = "CuteTitle"
	box.position = Vector2(0, 60)
	box.size = Vector2(720, 170)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var chars := ["똥", "제", "국", "의", "위", "기"]
	var sizes := [112, 88, 88, 88, 100, 100]
	var xs := [88, 192, 282, 372, 506, 616]
	for i in chars.size():
		var l := Label.new()
		l.text = chars[i]
		var ls := LabelSettings.new()
		ls.font_size = sizes[i]
		ls.font_color = TITLE_COLOR
		ls.outline_size = 16
		ls.outline_color = Color(0.36, 0.17, 0.06)
		ls.shadow_size = 0
		ls.shadow_color = Color(0.12, 0.04, 0.02, 0.9)
		ls.shadow_offset = Vector2(0, 9)
		l.label_settings = ls
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(130, 150)
		l.position = Vector2(xs[i] - 65, 10 + (0 if i % 2 == 0 else 12))
		l.pivot_offset = l.size / 2.0
		l.rotation = deg_to_rad(-7.0 if i % 2 == 0 else 6.0)
		# 스티커처럼 바깥에 하얀 두꺼운 테두리를 한 겹 더 (어두운 밤하늘에서도 또렷하게)
		var back := Label.new()
		back.text = chars[i]
		var bs := LabelSettings.new()
		bs.font_size = sizes[i]
		bs.font_color = Color(1, 0.98, 0.9)
		bs.outline_size = 40
		bs.outline_color = Color(1, 0.98, 0.9)
		bs.shadow_size = 1
		bs.shadow_color = Color(0, 0, 0, 0.55)
		bs.shadow_offset = Vector2(0, 10)
		back.label_settings = bs
		back.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		back.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		back.size = l.size
		back.show_behind_parent = true
		l.add_child(back)
		box.add_child(l)
		# 반짝이는 하이라이트: 같은 글자를 밝게 겹쳐 위쪽만 살짝 보이게
		var hi := Label.new()
		hi.text = chars[i]
		var hs := LabelSettings.new()
		hs.font_size = sizes[i]
		hs.font_color = Color(1, 1, 1, 0.0)
		hs.outline_size = 6
		hs.outline_color = TITLE_COLOR.lightened(0.55)
		hi.label_settings = hs
		hi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hi.size = l.size
		hi.position = Vector2(-3, -4)
		l.add_child(hi)
		_title_chars.append(l)
		# 하나씩 차례로 통통
		var base_y := l.position.y
		var tw := create_tween().set_loops()
		tw.tween_interval(i * 0.12)
		tw.tween_property(l, "position:y", base_y - 16.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(l, "scale", Vector2(0.94, 1.08), 0.25)
		tw.tween_property(l, "position:y", base_y, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(l, "scale", Vector2(1.08, 0.93), 0.15)
		tw.tween_property(l, "scale", Vector2.ONE, 0.15)
		tw.tween_interval(1.6 - i * 0.12)


var _t := 0.0


func _build_3d() -> void:
	# 박력 있는 타이틀 (제안): 원작 표지처럼 밤 마을에 보라색 가시 드래곤이 나타나고,
	# 똥 왕자가 검을 치켜들고 맞서요.
	var view := StageView.new()
	view.name = "View3D"
	view.cam_height = 3.2
	view.cam_z = 13.0
	view.pitch_deg = -6.0    # 화면을 살짝 올려다봐서 드래곤 얼굴이 제목 아래로 보여요 (2026-11-29 사용자 요청)
	view.fov_deg = 62.0
	add_child(view)
	move_child(view, 0)
	view.setup(Color(0.02, 0.01, 0.08), Color(0.45, 0.08, 0.15), Color(0.45, 0.4, 0.7), Color(0.75, 0.75, 1.0), 0.8)
	# 땅과 검은 도로 (원작 표지: 차선 있는 도로)
	Kit.box(view, Vector3(80, 1, 60), Color(0.14, 0.16, 0.16), Vector3(0, -0.5, -20)).material_override = Kit.matte(Color(0.14, 0.16, 0.16))
	Kit.box(view, Vector3(80, 0.04, 3.0), Color(0.06, 0.05, 0.08), Vector3(0, 0.02, 1.0)).material_override = Kit.matte(Color(0.06, 0.05, 0.08))
	var x := -20.0
	while x < 20.0:
		Kit.box(view, Vector3(1.1, 0.05, 0.18), Color(1, 0.85, 0.3), Vector3(x, 0.05, 1.0), 0.3, false)
		x += 2.2
	# 붉은 달과 별
	Kit.sphere(view, 2.2, Color(0.9, 0.15, 0.1), Vector3(-9, 9.5, -30), Vector3.ONE, 1.2, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 50:
		Kit.sphere(view, rng.randf_range(0.04, 0.1), Color(1, 1, 0.85), Vector3(rng.randf_range(-30, 30), rng.randf_range(4, 16), -31), Vector3.ONE, 2.0, false)
	# 불타는 마을 (원작 그림: 드래곤이 마을에 불을 냄)
	for i in 7:
		var hx := -11.0 + i * 3.6
		var hz := -7.0 - (i % 2) * 1.6
		Kit.box(view, Vector3(1.6, 1.4, 1.3), Color(0.35, 0.3, 0.42), Vector3(hx, 0.7, hz))
		Kit.prism(view, Vector3(1.9, 1.0, 1.5), Color(0.5, 0.12, 0.15), Vector3(hx, 1.9, hz))
		Kit.box(view, Vector3(0.4, 0.4, 0.05), Color(1, 0.7, 0.3), Vector3(hx + 0.35, 0.8, hz + 0.67), 2.0, false)
		if i % 2 == 0:
			var fire := Node3D.new()
			fire.position = Vector3(hx - 0.3, 2.3, hz)
			view.add_child(fire)
			for j in 3:
				Kit.spike(fire, 0.4 - j * 0.08, 1.3 - j * 0.3, Color(1, 0.3 + j * 0.2, 0.05), Vector3((j - 1) * 0.3, -0.3, j * 0.1), Vector3((j - 1) * 0.2, 1, 0), false).material_override = Kit.mat(Color(1, 0.3 + j * 0.2, 0.05), 2.5)
			Kit.light(fire, Vector3(0, 0.5, 1.0), Color(1, 0.5, 0.15), 2.5, 6.0)
			_flames.append(fire)
	# 거대한 똥 드래곤 (원작: 보라색, 가시 머리, 날카로운 이빨)
	var dragon := Dragon3D.new()
	# 세로 화면: 드래곤이 제목 뒤 가운데에서 크게 내려다봐요 (2026-11-28 사용자: "드래곤이 잘 안 보인다")
	dragon.position = Vector3(1.8, 1.3, -8.0)    # 날개를 펴고 하늘에 떠 있어요
	dragon.scale = Vector3.ONE * 2.6
	view.add_child(dragon)
	dragon.facing = 1.0
	dragon.rotation.y = -2.25    # 머리가 왼쪽 앞(왕자와 화면 쪽)을 봐요
	dragon.mouth_open = 0.9
	dragon.angry = 0.3
	dragon.wings_up = true
	dragon.head_target = Vector3(1.9, 3.0, 0.3)
	_dragon = dragon
	# 검을 치켜든 똥 왕자
	var prince := Prince3D.new()
	prince.position = Vector3(-2.3, 3.2, -1.0)
	# 왕자는 높은 바위 위에서 드래곤과 맞서요
	Kit.cylinder(view, 0.9, 1.4, 3.2, Color(0.32, 0.27, 0.3), Vector3(-2.3, 1.6, -1.0))
	Kit.cylinder(view, 1.0, 0.9, 0.25, Color(0.4, 0.34, 0.36), Vector3(-2.3, 3.1, -1.0))
	prince.scale = Vector3.ONE * 1.15
	prince.cheer = true
	view.add_child(prince)
	prince.facing = 1.0
	_view = view
	# 제목 글자도 박력 있게: 주황빛 글자에 굵은 검은 테두리
	var ls: LabelSettings = title_label.label_settings.duplicate()
	ls.font_color = Color(1, 0.72, 0.15)
	ls.outline_color = Kit.INK
	ls.outline_size = 28
	ls.shadow_color = Color(0.8, 0.08, 0.05, 0.95)
	ls.shadow_size = 4
	ls.shadow_offset = Vector2(6, 10)
	title_label.label_settings = ls


var _flames: Array[Node3D] = []
var _dragon: Node3D
var _view: Node3D
var _roar := 3.0


func _process(delta: float) -> void:
	_t += delta
	for i in _flames.size():
		_flames[i].scale = Vector3(1, 1.0 + sin(_t * 9.0 + i) * 0.12, 1)
	# 가끔 드래곤이 크게 울부짖어요 (화면이 흔들려요)
	if _dragon:
		_roar -= delta
		_dragon.mouth_open = 0.6 + 0.4 * absf(sin(_t * 1.5))
		if _roar <= 0.0:
			_roar = 4.0
			_view.shake(0.08, 0.4)


static var _notice_shown := false


## 받기가 끝나면 (처음 화면이 이미 닫혔으면 불리지 않아요)
func _on_remote_config(_ok: bool) -> void:
	if is_inside_tree():
		_show_notice()
		# 새 설정에 출석 시즌이 바뀌었을 수 있어요 (빨간 점·똥통 다시 그리기)
		if attend_button and is_instance_valid(attend_button):
			AttendanceUI.refresh_button(attend_button)
		_check_update()


# ------------------------------------------------------------------ 업데이트 안내
## 2026-11-30 사용자: "껐다가 켤 때 업데이트 있으면 바로 상점으로" → 2026-12-01 "자동이 아니었어"
## 예전에는 받기가 성공했을 때만, 앱을 처음 켤 때만 스토어 페이지를 몰래 열었어요.
## 이제는 업데이트가 있으면 처음 화면에 큰 안내 창을 띄우고, 누르면 플레이 스토어로 가요.
##  - 방금 받은 설정이든 지난번 사본이든 상관없이 확인해요 (받기가 늦거나 실패해도 떠요)
##  - 앱을 껐다 켜지 않고 다시 앞으로 가져와도 설정을 다시 받아서 확인해요
##  - "나중에"로 닫아도 앱을 다시 켜거나 앞으로 가져오면 또 떠요 (원격 설정 switches.force_update 가 켜져 있으면 "나중에"가 없어요)
static var _update_asked := false        # 이번에 이미 안내했는지
static var dialog_everywhere := false    # 확인용: 안드로이드가 아니어도 안내 창을 띄워요
var _update_panel: Control = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_inside_tree():
		# 스토어에 다녀왔는데 아직 옛 버전이면 다시 안내해요
		if not (_update_panel and is_instance_valid(_update_panel)):
			_update_asked = false
		Remote.refetch(get_tree(), _on_remote_config)


## 업데이트가 있으면 안내 창을 띄워요. 띄웠으면(또는 이미 떠 있으면) true.
func _check_update() -> bool:
	if not is_inside_tree() or not Remote.update_available(AppVersion.VERSION_CODE):
		return false
	if _update_panel and is_instance_valid(_update_panel):
		return true
	if _update_asked:
		return false
	_update_asked = true
	if not OS.has_feature("android") and not dialog_everywhere:
		print("새 업데이트가 있어요 (안드로이드가 아니라 안내 창은 안 띄워요)")
		return true
	_show_update_dialog()
	return true


func _show_update_dialog() -> void:
	var shade := ColorRect.new()
	shade.name = "UpdateDialog"
	shade.color = Color(0, 0, 0, 0.6)
	shade.size = Vector2(720, 1280)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_update_panel = shade
	var box := PanelContainer.new()
	box.position = Vector2(80, 400)
	box.size = Vector2(560, 420)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.9)
	sb.set_corner_radius_all(26)
	sb.border_color = Color(0.45, 0.3, 0.2)
	sb.set_border_width_all(6)
	sb.set_content_margin_all(30)
	box.add_theme_stylebox_override("panel", sb)
	shade.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(col)
	var head := Label.new()
	head.text = "새 업데이트가 나왔어요!"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, Color(0.35, 0.2, 0.12))
	col.add_child(head)
	var body := Label.new()
	body.text = "플레이 스토어에서 업데이트하고\n새 버전으로 놀아요"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(body, 28, Color(0.4, 0.28, 0.18))
	col.add_child(body)
	var go := Cute.button("업데이트하기", Vector2(340, 90), 34, Color(0.55, 0.85, 0.6))
	go.name = "Btn_업데이트"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(_open_store)
	col.add_child(go)
	if not Remote.on("force_update"):
		var later := Cute.button("나중에", Vector2(200, 64), 26, Color(0.85, 0.8, 0.75))
		later.name = "Btn_나중에"
		later.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		later.pressed.connect(func() -> void:
			shade.queue_free()
			_update_panel = null)
		col.add_child(later)


## 플레이 스토어의 이 게임 페이지를 열어요 (안드로이드에서만)
func _open_store() -> void:
	if not OS.has_feature("android"):
		print("플레이 스토어 열기 (안드로이드가 아니라 안 열어요)")
		return
	if OS.shell_open(AppVersion.STORE_APP) != OK:
		OS.shell_open(AppVersion.STORE_WEB)

## 원격 설정의 알림 글 (notice). 비어 있으면 아무것도 안 떠요. 켤 때 한 번만, 아래쪽 띠로 보여요.
func _show_notice() -> void:
	var text := Remote.notice()
	if text == "" or _notice_shown:
		return
	_notice_shown = true
	var band := PanelContainer.new()
	band.name = "RemoteNotice"
	band.position = Vector2(40, 1110)
	band.size = Vector2(640, 0)
	band.custom_minimum_size = Vector2(640, 70)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.9, 0.95)
	sb.set_corner_radius_all(22)
	sb.border_color = Color(0.45, 0.3, 0.2)
	sb.set_border_width_all(4)
	sb.set_content_margin_all(14)
	band.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(l, 24, Color(0.35, 0.2, 0.12))
	band.add_child(l)
	band.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			band.queue_free())
	add_child(band)
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		if is_instance_valid(band):
			band.queue_free())


## 테스터 감사 선물 창: 한 번만 떠요
func _show_tester_gift(amount: int) -> void:
	var shade := ColorRect.new()
	shade.name = "TesterGift"
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(720, 1280)
	add_child(shade)
	var box := PanelContainer.new()
	box.position = Vector2(80, 420)
	box.size = Vector2(560, 380)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.9)
	sb.set_corner_radius_all(26)
	sb.border_color = Color(0.45, 0.3, 0.2)
	sb.set_border_width_all(6)
	sb.set_content_margin_all(30)
	box.add_theme_stylebox_override("panel", sb)
	shade.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(col)
	var head := Label.new()
	head.text = "테스터 감사 선물"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, Color(0.35, 0.2, 0.12))
	col.add_child(head)
	var body := Label.new()
	body.text = "먼저 놀아 줘서 고마워요!\n똥전 %s개를 드려요." % _comma(amount)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(body, 30, Color(0.35, 0.2, 0.12))
	col.add_child(body)
	var ok := Cute.button("고마워요", Vector2(240, 64), 28, Color(1, 0.72, 0.3))
	ok.name = "Btn_선물받기"
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(shade.queue_free)
	col.add_child(ok)


func _comma(n: int) -> String:
	var t := str(n)
	var out := ""
	var cnt := 0
	for i in range(t.length() - 1, -1, -1):
		out = t[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			out = "," + out
	return out
