extends Control
## 타이틀 화면: 게임 제목과 시작 버튼을 보여줘요.
## 시작하기를 누르면 1장 '등장' 스테이지로 가요.
## "상점"은 나중에 물건을 팔 자리예요 (지금은 준비 중).
## 배경은 로딩 화면과 같은 맑은 낮 똥 제국 마을이에요 (scripts/view3d/village_scene.gd).

const I18n := preload("res://scripts/i18n.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const STAGE_SCENE := "res://scenes/chapter1/stage1.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const SHOP_SCENE := "res://scenes/title/shop.tscn"
const RANK_SCENE := "res://scenes/title/ranking.tscn"
const RAID_SCENE := "res://scenes/survivor/raid_select.tscn"
const TOWER_SCENE := "res://scenes/survivor/tower_select.tscn"
const StaminaBadge := preload("res://scripts/stamina_badge.gd")
const SURVIVOR_LOBBY := "res://scenes/title/chapter_select.tscn"
const SurvivorRules := preload("res://scenes/survivor/survivor_rules.gd")
const Session := preload("res://scripts/game_session.gd")
const Save := preload("res://scripts/save_data.gd")
const Chapters := preload("res://scripts/chapters.gd")
const Cute := preload("res://scripts/art/cute.gd")
const StageView := preload("res://scripts/view3d/stage_view.gd")
const Village := preload("res://scripts/view3d/village_scene.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const AgeGate := preload("res://scripts/age_gate.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Stats := preload("res://scripts/stats.gd")
const Rank := preload("res://scripts/rank.gd")
const Coupon := preload("res://scripts/coupon.gd")
const CouponUI := preload("res://scenes/title/coupon_ui.gd")
const Gift := preload("res://scripts/gift.gd")
const PowerSaver := preload("res://scripts/power_saver.gd")
const AppVersion := preload("res://scripts/app_version.gd")
const Attendance := preload("res://scripts/attendance.gd")
const MissionTabs := preload("res://scenes/title/mission_tabs.gd")
const LevelUI := preload("res://scenes/title/level_ui.gd")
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
	# 순위표를 열 때 바로 뜨도록 첫 무대 세계 순위를 미리 받아 둬요 (로그인 전이면 조용히 건너뜀)
	if not Rank.enabled():
		preload("res://scripts/leaderboard.gd").prefetch(0)
	if not AgeGate.answered():
		_open_age_gate.call_deferred()
	_check_update.call_deferred()    # 이미 받아 둔 설정(로딩 화면에서 받았거나 지난번 사본)으로 바로 확인
	# 플레이에게 직접 새 버전이 있는지 물어봐요. 있으면 플레이의 전체 화면 업데이트 창이 바로 떠요.
	PlayUpdate.changed.connect(_on_play_update)
	PlayUpdate.check(not PlayUpdate.declined)
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	_add_version_label()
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
	# 첫 화면 단순화 (2026-12-07 주인님 "첫화면에 너무 많다"): 아래 작은 단추 한 줄(미션·순위표·쿠폰·설정)
	_small_row = HBoxContainer.new()
	_small_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_small_row.add_theme_constant_override("separation", 12)
	vb.add_child(_small_row)
	_add_cloud_button(_small_row)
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
	_soften_title()
	_add_attendance_button()
	_add_mission_button()
	_add_rank_button()
	_add_coupon_button()
	_add_settings_button()
	_fit_small_row()
	_add_level_pill()
	if tester_gift > 0:
		_show_tester_gift(tester_gift)


## 30일 출석 똥통 (2026-11-30 사용자: "출석체크 하루에 한번 똥통열면 똥전, 30일 출석").
## 오른쪽 위 작은 똥통 단추. 오늘 똥통을 안 열었으면 빨간 점이 콩콩 뛰어요. 원격 설정으로 끌 수 있어요.
var attend_button: Control = null
var _small_row: HBoxContainer = null


func _add_attendance_button() -> void:
	if not Attendance.enabled():
		return
	attend_button = AttendanceUI.make_button(open_attendance)
	attend_button.position = Vector2(560, 268)
	add_child(attend_button)


## 왼쪽 위 '쿠폰' 단추 (2026-12-06 주인님: 운영 웹에서 만든 쿠폰 입력). 원격 설정 switches.coupon 으로 끌 수 있어요.
var coupon_button: Control = null


func _add_coupon_button() -> void:
	if not Coupon.enabled() or (coupon_button and is_instance_valid(coupon_button)):
		return
	var b := CouponUI.make_button(func() -> void: CouponUI.open(self))
	b.custom_minimum_size = Vector2(148, 60)
	_small_row.add_child(b)
	_small_row.move_child(b, mini(2, _small_row.get_child_count()))
	coupon_button = b
	_fit_small_row()


## 미션 단추 (2026-12-06 주인님 "미션은 따로 빼줘"): 매일 미션·칭호 미션이 탭으로 들어 있어요. 받을 보상이 있으면 빨간 점.
var mission_button: Button = null


func _add_mission_button() -> void:
	if not (Remote.on("daily") or Remote.on("titles")) or (mission_button and is_instance_valid(mission_button)):
		return
	var b := Cute.button("미션", Vector2(148, 60), 24, Color(1, 0.6, 0.3))
	b.name = "Btn_미션"
	b.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/title/daily_ui.tscn" if Remote.on("daily") else "res://scenes/title/titles_ui.tscn"))
	_small_row.add_child(b)
	_small_row.move_child(b, 0)
	if MissionTabs.has_news():
		var dot := AttendanceUI.Badge.new()
		dot.name = "Badge"
		dot.position = Vector2(100, -22)
		dot.size = Vector2(46, 46)
		b.add_child(dot)
	mission_button = b


## 아래 작은 단추 줄이 5개가 되어도 화면 안에 들어가게 폭을 줄여요 (2026-12-13)
func _fit_small_row() -> void:
	if _small_row == null:
		return
	var n := _small_row.get_child_count()
	if n == 0:
		return
	_small_row.add_theme_constant_override("separation", 8)
	var w := minf(148.0, (700.0 - 8.0 * (n - 1)) / n)
	for c in _small_row.get_children():
		if c is Control:
			(c as Control).custom_minimum_size.x = w
			(c as Control).size.x = w


## 수집 단추 (2026-12-13): 도감·옷·부적·배지·스티커·모양 진행률을 한 화면에
func _add_collection_button() -> void:
	if not Remote.on("codex"):
		return
	var b := Cute.button("수집", Vector2(148, 60), 24, Color(0.55, 0.78, 0.45))
	b.name = "Btn_수집"
	b.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/title/collection_ui.tscn"))
	_small_row.add_child(b)
	_small_row.move_child(b, mini(2, _small_row.get_child_count()))


func _add_rank_button() -> void:
	var rank_btn := Cute.button("Ranks" if I18n.is_en() else "순위표", Vector2(148, 60), 24, Color(1, 0.72, 0.3))
	rank_btn.name = "Btn_순위표"
	rank_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(RANK_SCENE))
	_small_row.add_child(rank_btn)
	_small_row.move_child(rank_btn, mini(1, _small_row.get_child_count()))


## 설정 창: 소리 설정과 구글 연동을 한 곳에 (2026-12-07 첫 화면 단순화)
func _add_settings_button() -> void:
	var b := Cute.button("설정", Vector2(148, 60), 24, Color(0.6, 0.75, 1.0))
	b.name = "Btn_설정"
	b.pressed.connect(_open_settings)
	_small_row.add_child(b)


## 말 고르기 팝업: 목록에서 골라요 (2026-12-15, 누를 때마다 바뀌던 것을 고침). 고르면 바로 적용하고 처음 화면을 다시 만들어요.
## 처음 한 번: 태어난 해 확인 (중립 화면, 닫기 없음). 13세 이상만 구글 연동을 써요.
func _open_age_gate() -> void:
	if get_node_or_null("AgeGate"):
		return
	var shade := ColorRect.new()
	shade.name = "AgeGate"
	shade.color = Color(0, 0, 0, 0.7)
	shade.size = Vector2(720, 1280)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.97, 0.9), 36))
	(panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(32)
	shade.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	panel.add_child(vb)
	var head := Label.new()
	head.text = "태어난 해를 알려 주세요"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 38, Color(0.45, 0.25, 0.1))
	vb.add_child(head)
	var sub := Label.new()
	sub.text = "나이에 맞는 기능을 보여 주려고 물어요.\n기기에만 저장하고 어디로도 보내지 않아요."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.custom_minimum_size = Vector2(480, 0)
	Cute.style_label(sub, 26, Color(0.45, 0.25, 0.1))
	vb.add_child(sub)
	var pick := OptionButton.new()
	pick.name = "BirthYear"
	pick.add_item("태어난 해 고르기", 0)
	var yr := int(Time.get_date_dict_from_system().year)
	for y in range(yr, yr - 80, -1):
		pick.add_item(str(y), y)
	pick.add_theme_font_override("font", load(Cute.FONT_PATH))
	pick.add_theme_font_size_override("font_size", 36)
	pick.custom_minimum_size = Vector2(480, 84)
	pick.get_popup().add_theme_font_override("font", load(Cute.FONT_PATH))
	pick.get_popup().add_theme_font_size_override("font_size", 34)
	vb.add_child(pick)
	var ok := Cute.button("확인", Vector2(480, 88), 36, Cute.MINT)
	ok.name = "Btn_나이확인"
	ok.pressed.connect(func() -> void:
		if pick.get_selected_id() <= 0:
			return    # 해를 골라야 해요
		_finish_age_gate(shade, pick.get_selected_id()))
	vb.add_child(ok)
	var skip := Cute.button("말하고 싶지 않아요", Vector2(480, 72), 28, Color(0.95, 0.72, 0.4))
	skip.name = "Btn_나이건너뛰기"
	skip.pressed.connect(func() -> void: _finish_age_gate(shade, 0))
	vb.add_child(skip)
	panel.reset_size()
	panel.position = Vector2((720.0 - panel.size.x) / 2.0, (1280.0 - panel.size.y) / 2.0)


func _finish_age_gate(shade: Control, year: int) -> void:
	AgeGate.answer(year)
	CloudSave.start()    # 13세 이상이면 구글 연동을 켜고, 아니면 끈 채로 둬요
	shade.queue_free()
	get_tree().reload_current_scene()


func _open_lang_popup() -> void:
	if get_node_or_null("LangPopup"):
		return
	var shade := ColorRect.new()
	shade.name = "LangPopup"
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(720, 1280)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.97, 0.9), 36))
	(panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(28)
	shade.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(460, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(vb)
	panel.add_child(sc)
	var head := Label.new()
	head.text = "언어 선택"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, Color(0.45, 0.25, 0.1))
	vb.add_child(head)
	var names := {"ko": "한국어", "en": "English", "ja": "日本語"}
	for code in I18n.LANGS:
		var cur: bool = code == I18n.lang()
		var b := Cute.button(String(names[code]) + ("  (현재)" if cur else ""), Vector2(420, 84), 36, Color(0.55, 0.85, 0.6) if cur else Color(0.95, 0.72, 0.4))
		b.name = "Btn_언어_" + String(code)
		b.pressed.connect(func() -> void:
			shade.queue_free()
			if not cur:
				I18n.set_lang(code)
				get_tree().reload_current_scene())
		vb.add_child(b)
	var close := Cute.close_button(420, 72)
	close.pressed.connect(func() -> void: shade.queue_free())
	vb.add_child(close)
	Cute.touch_scroll(sc)
	panel.reset_size()
	panel.position = Vector2((720.0 - panel.size.x) / 2.0, (1280.0 - panel.size.y) / 2.0)


func _open_settings() -> void:
	if get_node_or_null("SettingsPanel"):
		return
	var shade := ColorRect.new()
	shade.name = "SettingsPanel"
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(720, 1280)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.97, 0.9), 36))
	(panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(28)
	shade.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)
	var head := Label.new()
	head.text = "설정"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, Color(0.45, 0.25, 0.1))
	vb.add_child(head)
	var snd := Cute.button("소리 설정", Vector2(420, 72), 30, Color(0.6, 0.75, 1.0))
	snd.pressed.connect(func() -> void:
		shade.queue_free()
		_open_sound_settings())
	vb.add_child(snd)
	# 말 고르기 (2026-12-10 영어, 2026-12-15 일본어): 한국어 -> English -> 日本語. 바꾸면 처음 화면을 다시 만들어요.
	var lang := Cute.button(I18n.lang_button_text(), Vector2(420, 72), 30, Color(0.95, 0.72, 0.4))
	lang.name = "Btn_언어"
	lang.pressed.connect(func() -> void:
		shade.queue_free()
		_open_lang_popup())
	vb.add_child(lang)
	var cloud := get_node_or_null("/root/CloudSave")
	if cloud and cloud.available():
		_cloud_btn = Cute.button("구글 연동", Vector2(420, 72), 30, Color(0.55, 0.85, 0.6))
		_cloud_btn.name = "Btn_구글저장"
		_cloud_btn.pressed.connect(func() -> void: cloud.sign_in())
		vb.add_child(_cloud_btn)
		_refresh_cloud_button()
	var st := get_node_or_null("Center/CloudStatus") as Label
	if st:
		var note := Label.new()
		note.name = "CloudNote"
		note.text = st.text
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(420, 0)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Cute.style_label(note, 22, Color(0.45, 0.3, 0.15))
		vb.add_child(note)
	var close := Cute.close_button(420, 64)
	close.pressed.connect(shade.queue_free)
	vb.add_child(close)
	panel.reset_size()
	panel.position = Vector2((720.0 - panel.size.x) / 2.0, (1280.0 - panel.size.y) / 2.0)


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
	cloud.synced_now.connect(func(got_cloud: bool) -> void:
		if not got_cloud:    # 클라우드 기록을 받으면 화면을 다시 그리니, 새 화면이 띄워요
			_show_cloud_welcome())
	_show_cloud_welcome.call_deferred()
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
	st.visible = false    # 저장 안내 글씨는 설정 창 안으로
	cloud.status_changed.connect(func() -> void: st.text = cloud.note)
	st.text = cloud.note
	if not cloud.available():
		return
	cloud.status_changed.connect(_refresh_cloud_button)


func _refresh_cloud_button() -> void:
	var cloud := get_node_or_null("/root/CloudSave")
	if _cloud_btn and is_instance_valid(_cloud_btn) and cloud:
		# 연동 전: "구글 연동" (누르면 구글 로그인 창). 연동 뒤: "구글 연동됨" (저장·불러오기는 자동)
		_cloud_btn.text = "구글 연동됨" if cloud.signed_in else "구글 연동"
		_cloud_btn.disabled = cloud.signed_in or cloud.busy


## 구글 연동 알림: 위쪽에 둥근 띠로 3초 (2026-12-01 주인님: 다른 게임은 켤 때 "~님, 안녕하세요"가 떠서 연동된 걸 알 수 있음)
func _show_cloud_welcome() -> void:
	var cloud := get_node_or_null("/root/CloudSave")
	if cloud == null or String(cloud.welcome) == "" or not is_inside_tree():
		return
	var text := String(cloud.welcome)
	cloud.welcome = ""
	var band := PanelContainer.new()
	band.name = "CloudWelcome"
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_theme_stylebox_override("panel", Cute.round_box(Color(0.16, 0.17, 0.19, 0.94), 40))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	band.add_child(row)
	var dot := Label.new()
	dot.text = "G"
	Cute.style_label(dot, 34, Color(0.45, 0.85, 0.5))
	row.add_child(dot)
	var l := Label.new()
	l.text = text
	Cute.style_label(l, 26, Color(1, 1, 1))
	row.add_child(l)
	(band.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(18)
	add_child(band)
	band.reset_size()
	band.position = Vector2((720.0 - band.size.x) / 2.0, -band.size.y)
	var tw := band.create_tween()
	tw.tween_property(band, "position:y", 40.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_property(band, "modulate:a", 0.0, 0.4)
	tw.tween_callback(band.queue_free)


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
	box.position = Vector2(80, 130)
	box.size = Vector2(560, 570)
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
	# 절전 모드 (2026-12-02 주인님: 폰 발열): 초당 30번만 그려서 폰이 덜 뜨거워져요
	var saver := CheckButton.new()
	saver.name = "Check_절전"
	saver.text = "절전 모드 (30프레임)"
	saver.button_pressed = PowerSaver.saver_on()
	saver.add_theme_font_size_override("font_size", 30)
	saver.add_theme_color_override("font_color", Color(0.35, 0.2, 0.12))
	saver.add_theme_color_override("font_pressed_color", Color(0.35, 0.2, 0.12))
	saver.add_theme_color_override("font_hover_color", Color(0.35, 0.2, 0.12))
	saver.custom_minimum_size = Vector2(480, 64)
	saver.toggled.connect(func(on: bool) -> void: PowerSaver.set_saver(on))
	col.add_child(saver)
	var lowfx := CheckButton.new()
	lowfx.name = "Check_효과줄이기"
	lowfx.text = "효과 줄이기"
	lowfx.button_pressed = PowerSaver.low_fx()
	for k in ["font_color", "font_pressed_color", "font_hover_color"]:
		lowfx.add_theme_color_override(k, Color(0.35, 0.2, 0.12))
	lowfx.add_theme_font_size_override("font_size", 30)
	lowfx.custom_minimum_size = Vector2(480, 64)
	lowfx.toggled.connect(func(on: bool) -> void: PowerSaver.set_low_fx(on))
	col.add_child(lowfx)
	for item in [["스틱 감도", PowerSaver.stick_sens(), 0.6, 1.6, 0.1, "Slider_감도"], ["스틱 데드존", PowerSaver.stick_dead(), 0.0, 30.0, 2.0, "Slider_데드존"]]:
		var sl2 := HSlider.new()
		sl2.name = String(item[5])
		sl2.min_value = float(item[2])
		sl2.max_value = float(item[3])
		sl2.step = float(item[4])
		sl2.value = float(item[1])
		sl2.custom_minimum_size = Vector2(480, 44)
		var lab2 := Label.new()
		lab2.text = String(item[0])
		Cute.style_label(lab2, 28, Color(0.35, 0.2, 0.12))
		col.add_child(lab2)
		col.add_child(sl2)
		sl2.value_changed.connect(func(v: float) -> void:
			if String(item[5]) == "Slider_감도":
				PowerSaver.set_stick_sens(v)
			else:
				PowerSaver.set_stick_dead(v))
	var hint := Label.new()
	hint.text = "폰이 뜨거우면 켜 보세요. 조금 덜 부드러워요."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART    # 영어는 길어서 줄을 바꿔요
	hint.custom_minimum_size = Vector2(480, 0)
	Cute.style_label(hint, 24, Color(0.5, 0.35, 0.25))
	col.add_child(hint)
	var close := Cute.close_button(220, 70)
	close.name = "Btn_닫기"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: shade.visible = false)
	col.add_child(close)


var story_button: Button = null
var survivor_button: Button = null


## 처음 화면에서 바로 고르는 두 모드 (2026-11-28 사용자: "여기서 바로 스토리 모드와 서바이버 모드").
## 스토리 모드는 이어할 장부터, 서바이버 모드는 무대·캐릭터를 고르는 곳으로 가요.
var raid_button: Button = null
var tower_button: Button = null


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
	# 혼자 하는 레이드 (2026-12-06 주인님 "첫화면에 레이드"): 서바이버 아래, 스토리 위. 오늘 남은 횟수를 보여 줘요.
	var left := 0
	var free_bosses := 0
	for k in ["mutant", "octo"]:
		var l := maxi(int(Remote.num("raid_daily_limit")) - Save.raid_tries_today(k), 0)
		left += l
		if l > 0 and Save.raid_tries_today(k) < int(Remote.num("raid_free")):
			free_bosses += 1
	var sub_r := "무료 도전 %d번 남음!" % free_bosses if free_bosses > 0 else ("오늘 남은 도전 %d번" % left if left > 0 else "오늘 도전 끝, 내일 또!")
	raid_button = Cute.button("혼자 하는 레이드\n" + sub_r, Vector2(460, 112), 32, Color(0.62, 0.4, 0.9))
	raid_button.name = "RaidButton"
	raid_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	raid_button.disabled = not Remote.on("raid")
	parent.add_child(raid_button)
	parent.move_child(raid_button, story_button.get_index())
	raid_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(RAID_SCENE))
	# 무한의 탑 (2026-12-13 주인님 "무한의 탑 같은 장르"): 레이드 아래
	var t_left := maxi(int(Remote.num("tower_daily_limit")) - Save.tower_tries_today(), 0)
	var sub_t := "최고 %d층" % Save.tower_best() if Save.tower_best() > 0 else "층층이 끝없이 올라가요"
	if t_left <= 0:
		sub_t = "오늘 도전 끝, 내일 또!"
	tower_button = Cute.button("무한의 탑\n" + sub_t, Vector2(460, 112), 32, Color(0.35, 0.6, 0.85))
	tower_button.name = "TowerButton"
	tower_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tower_button.disabled = not Remote.on("tower")
	parent.add_child(tower_button)
	parent.move_child(tower_button, story_button.get_index())
	tower_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(TOWER_SCENE))
	# 스테미나 표시 (2026-12-06 아드님 제안): 쿠폰·미션 단추 아래 왼쪽
	# 스테미나 표시는 숨김 (2026-12-08 주인님 요청, 시스템은 그대로)
	# add_child(StaminaBadge.make(Vector2(372, 6)))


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
	var close := Cute.close_button(440, 64)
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


## 맑은 낮 똥 제국 마을 (2026-12-01 주인님: "로딩화면을 첫화면으로 써줘, 기존 거는 너무 어둡다").
## 로딩 화면과 같은 장면·같은 카메라라서 넘어올 때 그림이 그대로 이어져요.
func _build_3d() -> void:
	_scene = Village.build(self)


var _scene := {}


func _process(delta: float) -> void:
	_t += delta
	Village.animate(_scene, _t, delta)


static var _notice_shown := false


## 받기가 끝나면 (처음 화면이 이미 닫혔으면 불리지 않아요)
func _on_remote_config(_ok: bool) -> void:
	PowerSaver.apply()    # 새 설정의 프레임 제한 반영
	Stats.flush(get_tree())    # 익명 통계 보내기 (주소·스위치가 켜져 있을 때만)
	Rank.prefetch(get_tree(), SurvivorRules.STAGES.size())
	Rank.flush(get_tree())    # 못 올린 순위표 기록 다시 올리기
	Rank.claim_reward(get_tree(), _on_season_reward)    # 끝난 시즌 보상 (있으면 한 번)
	Gift.fetch(get_tree(), _on_gifts)    # 운영자가 이 기기 번호 앞으로 넣은 선물 (있으면 한 번)
	if is_inside_tree():
		_show_notice()
		_add_coupon_button()    # 서버 주소가 방금 들어왔을 수 있어요
		# 새 설정에 출석 시즌이 바뀌었을 수 있어요 (빨간 점·똥통 다시 그리기)
		if attend_button and is_instance_valid(attend_button):
			AttendanceUI.refresh_button(attend_button)
		_check_update()


# ------------------------------------------------------------------ 업데이트 안내
## 2026-11-30 사용자: "껐다가 켤 때 업데이트 있으면 바로 상점으로" → 2026-12-01 "자동이 아니었어"
## 2026-12-01 "최신 버전 아래면 무조건": 122 빌드부터는 플레이에게 직접 물어봐요 (scripts/play_update.gd).
## 플레이 창을 닫으면 아래 창이 "나중에" 없이 막아요. 플레이에 못 물어보면 원격 설정 숫자(아래)로 안내해요.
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
		# 플레이 업데이트 창을 닫고 돌아왔으면 우리 창이 이미 막고 있어요. 아니면 플레이에게 다시 물어봐요.
		PlayUpdate.check(not PlayUpdate.declined)


## 플레이가 답했어요: 플레이 업데이트 창을 닫았거나 못 띄웠으면 닫을 수 없는 우리 창으로 막아요.
func _on_play_update() -> void:
	if not is_inside_tree():
		return
	# 플레이가 받을 게 없다고 하면 숫자만 보고 띄운 창을 닫아요
	if PlayUpdate.says_latest() and _update_panel and is_instance_valid(_update_panel):
		_update_panel.queue_free()
		_update_panel = null
		return
	if not PlayUpdate.needs_dialog():
		return
	if not (_update_panel and is_instance_valid(_update_panel)):
		_update_asked = false
	_check_update()


## 업데이트가 있으면 안내 창을 띄워요. 띄웠으면(또는 이미 떠 있으면) true.
func _check_update() -> bool:
	if not is_inside_tree():
		return false
	# 원격 설정 숫자(예전 방식, 백업) 또는 플레이가 직접 알려 준 새 버전(이 창을 닫은 경우)
	# 플레이가 "받을 새 버전 없음" 이라고 직접 답했으면 숫자는 무시해요 (받을 게 없는데 막으면 무한 반복이에요)
	var by_number := Remote.update_available(AppVersion.VERSION_CODE) and not PlayUpdate.says_latest()
	if not (by_number or PlayUpdate.needs_dialog()):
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
	# 플레이가 새 버전이 있다고 직접 알려 줬으면 언제나 "나중에" 없이 막아요
	if not Remote.on("force_update") and not PlayUpdate.needs_dialog():
		var later := Cute.button("나중에", Vector2(200, 64), 26, Color(0.85, 0.8, 0.75))
		later.name = "Btn_나중에"
		later.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		later.pressed.connect(func() -> void:
			shade.queue_free()
			_update_panel = null)
		col.add_child(later)


## 업데이트하기: 플레이 업데이트 창을 다시 띄우고, 그게 안 되면 플레이 스토어의 이 게임 페이지를 열어요 (안드로이드에서만)
func _open_store() -> void:
	if PlayUpdate.can_retry_play():
		PlayUpdate.start_now()
		return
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
func _show_tester_gift(amount: int, title := "테스터 감사 선물", text := "먼저 놀아 줘서 고마워요!\n똥전 %s개를 드려요.") -> void:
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
	head.text = title
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, Color(0.35, 0.2, 0.12))
	col.add_child(head)
	var body := Label.new()
	body.text = text % _comma(amount)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(body, 30, Color(0.35, 0.2, 0.12))
	col.add_child(body)
	var ok := Cute.button("고마워요", Vector2(240, 64), 28, Color(1, 0.72, 0.3))
	ok.name = "Btn_선물받기"
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(shade.queue_free)
	col.add_child(ok)


## 운영 선물을 받았을 때 (같은 창을 써요)
func _on_gifts(list: Array) -> void:
	if list.is_empty() or not is_inside_tree() or get_node_or_null("TesterGift"):
		return
	var total := 0
	var memo := ""
	for g in list:
		total += int(g.coins)
		if memo == "" and String(g.memo) != "":
			memo = String(g.memo)
	var text := "똥전 %s개를 드려요."
	if memo != "":
		text = memo.replace("%", "") + "\n" + text
	_show_tester_gift(total, "운영자 선물", text)


## 시즌 보상 창 (서버 순위표, 시즌이 끝난 뒤 한 번)
func _on_season_reward(r: Dictionary) -> void:
	if r.is_empty() or not is_inside_tree():
		return
	var month := String(r.season).trim_prefix("S")
	var m := int(month.substr(5, 2)) if month.length() >= 7 else 0
	var dd := int(month.substr(8, 2)) if month.length() >= 10 else 0
	var shade := ColorRect.new()
	shade.name = "SeasonReward"
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(720, 1280)
	add_child(shade)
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
	col.add_theme_constant_override("separation", 18)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(col)
	var head := Label.new()
	head.text = ("%d월 %d일 주 시즌 보상" % [m, dd]) if dd > 0 else "%d월 시즌 보상" % m
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 40, Color(0.35, 0.2, 0.12))
	col.add_child(head)
	var body := Label.new()
	body.text = "순위표 %s 달성!\n똥전 %s개를 드려요." % [Rank.TIER_NAMES.get(String(r.tier), ""), _comma(int(r.coins))]
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(body, 30, Color(0.35, 0.2, 0.12))
	col.add_child(body)
	var ok := Cute.button("고마워요", Vector2(240, 64), 28, Color(1, 0.72, 0.3))
	ok.name = "Btn_시즌보상받기"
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


## 처음 화면 부드럽게 (2026-12-06 주인님 "첫화면 ui 부드럽게"):
## 아래쪽에 포근한 어둠 띠를 깔아 단추 글씨가 또렷하게, 단추는 위로 떠오르며 차례로 나타나고,
## 반짝이 먼지가 천천히 떠올라요. 기능·위치는 그대로예요.
func _soften_title() -> void:
	var shade := Control.new()
	shade.name = "BottomShade"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.position = Vector2(0, 640)
	shade.size = Vector2(720, 640)
	shade.draw.connect(func() -> void:
		var top := Color(0.25, 0.12, 0.2, 0.0)
		var bot := Color(0.25, 0.12, 0.2, 0.42)
		shade.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(720, 0), Vector2(720, 640), Vector2(0, 640)]), PackedColorArray([top, top, bot, bot])))
	add_child(shade)
	move_child(shade, 1)    # 3D 배경 바로 위, 단추 아래
	var i := 0
	for b in [raid_button, tower_button, survivor_button, story_button]:
		if b == null:
			continue
		b.modulate.a = 0.0
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.12 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.45)
		i += 1
	var dust := Control.new()
	dust.name = "Dust"
	dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dust.set_anchors_preset(Control.PRESET_FULL_RECT)
	var st := {"t": 0.0, "acc": 0.0}
	dust.draw.connect(func() -> void:
		for k in 14:
			var ph := float(k) * 1.7
			var x := fposmod(60.0 + k * 53.0 + sin(st.t * 0.4 + ph) * 30.0, 720.0)
			var y := fposmod(1180.0 - fposmod(st.t * (14.0 + k % 4 * 5.0) + k * 97.0, 1000.0), 1280.0)
			var a := 0.55 * sin(st.t * 1.5 + ph) * sin(st.t * 1.5 + ph)
			dust.draw_circle(Vector2(x, y), 3.0 + k % 3, Color(1, 0.97, 0.75, a)))
	dust.set_process(true)
	add_child(dust)
	var timer := Timer.new()
	timer.wait_time = 1.0 / 30.0
	timer.timeout.connect(func() -> void:
		st.t += 1.0 / 30.0
		dust.queue_redraw())
	add_child(timer)
	timer.start()


## 맨 아래 오른쪽 구석에 작게 버전을 보여 줘요 ("v0.25.19 (137)"). 긴 폰·제스처 막대 안쪽에 와요.
func _add_version_label() -> void:
	var lb := Label.new()
	lb.name = "VersionLabel"
	lb.text = "v%s (%d)" % [AppVersion.VERSION_NAME, AppVersion.VERSION_CODE]
	lb.add_theme_font_size_override("font_size", 22)
	lb.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	lb.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	lb.add_theme_constant_override("outline_size", 6)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var safe := ScreenMode.safe_insets(get_tree())
	lb.offset_right = -16
	lb.offset_bottom = -(10.0 + safe.y)
	add_child(lb)


## 사용자 레벨 (2026-12-06 아드님 제안): 왼쪽 위에 'Lv.12 닉네임'과 경험치 바. 누르면 이름 바꾸는 창으로 가요.
func _add_level_pill() -> void:
	# 첫 화면 레벨·닉네임 표시는 숨김 (2026-12-09 주인님 요청, 시스템은 그대로)
	return
	var p := LevelUI.make_pill(330.0)
	if p == null:
		return
	p.position = Vector2(24, 6)
	add_child(p)
