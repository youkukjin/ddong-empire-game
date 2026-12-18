extends Control
## 스토리 모드 그림 이야기책 (2026-11-28 사용자: "스토리 모드 세로 전용으로 쉽게").
## 장마다 동화책 그림 쪽을 읽다가, 그 장면에 맞는 짧은 놀이를 해요
## (2026-11-29 사용자: "스토리모드 게임성 있게 만들어줘").
## 놀이 종류: 톡톡 잡기(whack), 타이밍 맞추기(timing), 굴 달리기(run), 보스 싸움(boss), 마구 연타(mash).
## 놀이 규칙과 숫자는 모두 제안이에요. 이야기 글과 순서는 동화책 그림을 따라요.
## 보스 싸움과 굴 달리기만 하트가 있고, 하트가 다 떨어지면 바로 다시 해요. 별은 실수가 적을수록 많아요.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const SurvivorRules := preload("res://scenes/survivor/survivor_rules.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Chapters := preload("res://scripts/chapters.gd")
const StageView := preload("res://scripts/view3d/stage_view.gd")
const Prince3D := preload("res://scripts/view3d/prince_3d.gd")
const Dragon3D := preload("res://scripts/view3d/dragon_3d.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const TITLE_SCENE := "res://scenes/title/title_screen.tscn"

const POOP := Color(0.56, 0.33, 0.15)
const LANES := [-2.2, 0.0, 2.2]      # 피하기 놀이의 세 줄 (왼쪽·가운데·오른쪽)
const PRINCE_HOME := Vector3(-1.6, 0.0, 2.0)
## 2026-11-30 주인님 "똥왕자 너무 커": 1.3 → 작게 (앞이 가리지 않게)
const PRINCE_SCALE := 0.8
const CAM_HEIGHT := 6.0
const CAM_Z := 10.0
const CAM_PITCH := 22.0
const CAM_FOV := 64.0
## 위쪽 막대(타이밍·보스 체력·힘): 놀이를 가리지 않게 얇게, 맨 위로 (2026-11-30 주인님 "드래곤 체력바 가리고")
## 보스 싸움 때 드래곤 자리: 얼굴이 위쪽 막대 아래, 화면 가운데쯤 오게
const BOSS_SPOT := Vector3(1.8, -1.7, -19.0)
const BAR_W := 500.0
const BAR_H := 46.0
## 놀이 중 글 상자 자리 (2026-12-01 주인님 "글씨도 캐릭터를 가리네"):
## 왕자·길이 보이게 화면 맨 아래에서 잰 자리에 얇게 둬요. 긴 폰이면 더 아래로 내려가요.
const PLAY_PANEL_FROM_BOTTOM := 265.0
const PLAY_PANEL_H := 150.0
const ARROW_FROM_BOTTOM := 280.0     # ◀ ▶ 버튼 윗변 (높이 150)

## 장마다 이야기 흐름. 동화책 그림(assets/book)을 한 장씩 보여 주며 그림 속 장면 그대로 읽어 줘요
## (2026-11-29 사용자: "스토리 모드 너무 스킵했다, 동화책 내용과 똑같이").
## flow: 배열 = 이야기 쪽들(글만 있으면 String, 그림이 있으면 [그림 이름, 글]), 사전 = 놀이 하나
const BOOK := {
	1: {"scene": "village", "sky": [Color(0.04, 0.02, 0.1), Color(0.45, 0.08, 0.15)],
		"flow": [
			[["cover", "똥 제국에 큰일이 났어요!"],
			["cover", "날카로운 이빨이 가득한 똥 드래곤이\n백성들을 덥석 삼키려고 해요!"],
			["night", "초승달이 뜬 깜깜한 밤이었어요.\n가시 머리의 보라색 똥 드래곤이 나타났어요."],
			["night", "드래곤이 보라색 숨을 후우 뿜자\n집들이 활활 불타올랐어요."],
			["night", "둥근 지붕 아래 숨은 백성들이 소리쳤어요.\n\"끼야아악!\""],
			"그때 왕관을 쓴 똥 왕자가 달려왔어요.\n\"내가 막을게!\""],
			{"kind": "whack", "look": "fire", "goal": 8, "life": 3.0, "max_on": 3, "every": 0.9,
				"say": "톡톡! 불을 꺼요\n번지기 전에 빨리!", "word": "칙!"},
			{"kind": "boss", "weak": "nose", "hp": 3, "weak_dmg": 1, "body_dmg": 0,
				"attack_every": 3.4, "warn": 1.4, "open_every": 2.6, "open_time": 1.8,
				"say": "코가 반짝일 때 톡!\n보라 숨은 ◀ ▶ 로 피해요", "word": "에취!"},
			["드래곤이 깜짝 놀라 날아갔어요.\n똥 왕자는 다짐했어요. \"꼭 물리칠 거야!\""]]},
	2: {"scene": "training", "sky": [Color(0.35, 0.6, 0.95), Color(0.95, 0.85, 0.6)],
		"flow": [
			[["training", "똥 왕자는 드래곤을 물리치려고\n준비를 시작했어요."],
			["training", "마을 길가에서 무거운 아령을 번쩍 들고,\n검을 휘두르고, 사슬 무기도 휙휙 돌렸어요."]],
			{"kind": "timing", "fx": "lift", "goal": 4, "speed": 0.8, "speed_up": 0.12, "width": 0.3, "shrink": 0.03,
				"say": "노란 칸에 오면 톡!\n아령을 번쩍 들어요"},
			[["training", "벽에는 엑스 표를 친 드래곤 그림을 붙였어요.\n\"꼭 이길 거야!\""]],
			{"kind": "whack", "look": "poster", "goal": 8, "life": 2.4, "max_on": 2, "every": 0.8,
				"say": "드래곤 그림이 나오면\n톡! 검으로 쳐요", "word": "챙!"},
			["열심히 준비했어요.\n이제 드래곤을 찾으러 가요!"]]},
	3: {"scene": "cave", "sky": [Color(0.05, 0.04, 0.06), Color(0.2, 0.14, 0.12)],
		"flow": [
			[["hole", "까만 도로 한가운데에\n동그란 구멍이 뚫려 있었어요."],
			["hole", "똥 왕자는 검을 들고\n구멍 속으로 풍덩 뛰어들었어요!"],
			["hole", "그때 옆 구멍에서 보라색 둥근 것이 튀어나왔어요.\n\"뾰이잉!!\""]],
			{"kind": "run", "goal": 8, "speed": 8.0,
				"say": "◀ ▶ 로 돌을 피하고\n반짝이는 돌 8개 모아요"},
			["어두운 굴 끝에서 드래곤의 본거지가 보였어요.\n그런데 단단한 성벽이 막고 있었어요."]]},
	4: {"scene": "wall", "sky": [Color(0.12, 0.05, 0.1), Color(0.5, 0.15, 0.12)],
		"flow": [
			[["wall", "굴 끝에는 벽돌로 쌓은 높은 성벽이 있었어요.\n하늘에는 동그란 검은 벌레들이 윙윙 날아다녔어요."]],
			{"kind": "whack", "look": "bug", "goal": 8, "life": 3.6, "max_on": 3, "every": 0.9,
				"say": "윙윙 나는 검은 벌레를\n톡톡! 잡아요", "word": "퍽!"},
			[["wall", "똥 왕자가 팔의 무기를 쭉 뻗자\n초록 소용돌이가 뿜어져 나왔어요."]],
			{"kind": "timing", "fx": "whirl", "goal": 3, "speed": 0.95, "speed_up": 0.15, "width": 0.28, "shrink": 0.03,
				"say": "노란 칸에 오면 톡!\n초록 소용돌이 발사!"},
			[["wall", "콰지직! 성벽이 와르르 무너졌어요."],
			["wall", "무너진 벽 너머에서\n보라색 망토의 똥 대마왕과 무사들이 기다리고 있었어요."]],
			["성벽에 큰 구멍이 뚫렸어요!\n이제 대마왕과 싸울 차례예요."]]},
	5: {"scene": "demon", "sky": [Color(0.1, 0.03, 0.12), Color(0.45, 0.1, 0.25)],
		"flow": [
			[["demon", "별 모양 마법진 아래,\n보라색 망토를 두른 똥 대마왕이 나타났어요."],
			["demon", "방패를 든 똥 무사들이 앞을 막았어요.\n\"여기는 못 지나간다!\""]],
			{"kind": "whack", "look": "soldier", "goal": 6, "life": 0.0, "max_on": 3, "every": 0.6,
				"say": "방패를 내렸을 때 톡!\n방패를 치면 팅! 튕겨요", "word": "퍽!"},
			[["demon", "똥 왕자는 사슬 무기를 휘두르며 돌진했어요.\n탕!"]],
			{"kind": "boss", "weak": "spot", "hp": 14, "weak_dmg": 3, "body_dmg": 1,
				"attack_every": 2.8, "warn": 1.2, "open_every": 2.2, "open_time": 1.5,
				"say": "대마왕을 톡톡!\n빛나는 곳은 더 세게!\n망토 공격은 ◀ ▶ 로 피해요", "word": "챙!"},
			[["beam", "그때 하늘에서 보라색 광선이 쏟아졌어요!"],
			["beam", "\"크아아아악!!\"\n드래곤의 광선에 똥 왕자가 휘말렸어요."],
			["beam", "똥 왕자는 겨우 빠져나왔어요.\n\"더 강해져서 다시 올 거야!\""]]]},
	6: {"scene": "training", "sky": [Color(0.95, 0.55, 0.35), Color(0.98, 0.85, 0.55)],
		"flow": [
			["똥 왕자는 일주일 동안 더 강해지기로 했어요.", "아령도 더 무겁게, 훈련도 더 열심히!"],
			{"kind": "timing", "fx": "lift", "goal": 5, "speed": 1.0, "speed_up": 0.15, "width": 0.26, "shrink": 0.03,
				"say": "노란 칸에 오면 톡!\n들수록 팔이 우람해져요"},
			[["fist", "드디어 다시 맞선 날!\n파란 가시 머리의 드래곤이 나타났어요."],
			["fist", "빨간 날개를 펄럭이며 대마왕도 덤벼들었어요.\n하늘에는 별 모양 마법진이 빛났어요."]],
			{"kind": "boss", "weak": "nose", "hp": 15, "weak_dmg": 3, "body_dmg": 1,
				"attack_every": 2.5, "warn": 1.1, "open_every": 2.2, "open_time": 1.4,
				"say": "주먹으로 드래곤을 톡톡!\n얼굴이 빛나면 더 세게!\n광선은 ◀ ▶ 로 피해요", "word": "쾅!"},
			[["fist", "똥 왕자의 우람해진 팔이\n드래곤을 향해 쾅! 주먹을 날렸어요."]]]},
	7: {"scene": "dragon", "sky": [Color(0.08, 0.02, 0.12), Color(0.6, 0.15, 0.2)],
		"flow": [
			[["fists", "드래곤과의 마지막 싸움이에요!"],
			["fists", "갈색 주먹이 하나, 둘, 셋!\n보라색 드래곤을 마구 때렸어요. 슉!"],
			"가슴의 빛나는 비늘이 약점이에요."],
			{"kind": "boss", "weak": "chest", "hp": 18, "weak_dmg": 3, "body_dmg": 1,
				"attack_every": 2.1, "warn": 1.0, "open_every": 2.0, "open_time": 1.4, "double": true,
				"say": "가슴 비늘이 빛날 때 톡!\n광선은 ◀ ▶ 로 피해요", "word": "콰앙!"},
			[["crown", "드래곤이 쓰러졌어요.\n바닥에는 똥 왕자의 왕관이 떨어져 있었어요."],
			["crown", "그 순간 빨간 초승달 뿔이 솟은\n커다란 모습이 하늘로 날아올랐어요."],
			["deity", "똥 왕자가 똥의 신으로 깨어난 거예요!"]],
			{"kind": "mash", "say": "화면을 마구마구 톡톡톡!\n똥의 신의 힘을 모아요"},
			[["deity", "똥의 신은 드래곤을 완전히 물리쳤어요."]]]},
	8: {"scene": "peace", "sky": [Color(0.45, 0.7, 1.0), Color(1.0, 0.85, 0.6)],
		"flow": [
			["드래곤이 사라지고 아침이 왔어요.", "부서진 집을 함께 고쳐요!"],
			{"kind": "whack", "look": "house", "goal": 8, "life": 0.0, "max_on": 2, "every": 0.5,
				"say": "덜렁거리는 널빤지를\n톡! 뚝딱 고쳐요", "word": "뚝딱!"},
			["백성들이 집으로 돌아갔어요.\n똥 제국은 다시 평화를 찾았어요!", ["cover", "끝\n\n\"똥제국의 위기\"를 끝까지 봐 줘서 고마워요!"]]]},
}

var chapter := 1
var view: Node3D
var prince: Node3D
var target: Node3D
var pieces: Array = []          # 성벽 벽돌처럼 놀이 중에 하나씩 사라지는 것
var dumbbell: Node3D
var panel: PanelContainer
var text_label: Label
var next_button: Button
var retry_button: Button
var left_button: Button
var right_button: Button
var progress_label: Label
var bar_root: Control
var bar_fill: ColorRect
var bar_zone: ColorRect
var bar_needle: ColorRect
var bar_name: Label
var pic_layer: Control
var title_label: Label
var tap_ring: Control           # 보스 약점 위의 "여기 톡!" 동그라미
var _lane_marks: Array = []     # 피하기 놀이 땅 위 세 줄 표시
var pic_rect: TextureRect
var _pages: Array = []
var _page := 0
var _after: Callable
var _flow_i := -1
var _t := 0.0

# ---- 놀이 상태
var game: Dictionary = {}       # 지금 하는 놀이 (없으면 비어 있어요)
var game_on := false
var g_t := 0.0
var score := 0
var items: Array = []           # 톡톡 잡기 표적·달리기 물건: {"node", "t", ...}
var spawn_t := 0.0
var hearts := 3
var lane := 1
var misses := 0                 # 장 전체 실수 (별 계산)
var hurts := 0                  # 장 전체 맞은 수
var retries := 0
var boss_hp := 0
var weak_open := false
var weak_t := 0.0
var weak_node: Node3D
var weak_offset := Vector3.ZERO
var attacks: Array = []         # {"lanes", "t", "warns"}
var attack_t := 0.0
var needle := 0.0
var needle_dir := 1.0
var needle_speed := 1.0
var zone_c := 0.5
var zone_w := 0.3
var power := 0.0                # 연타 놀이 힘
var _rings: Array = []
var _bot_t := 0.0
var _off := Vector2.ZERO        # 긴 폰·태블릿에서 가운데로 옮긴 만큼 (ScreenMode.fit)
var _view_h := 1280.0           # 실제 화면 높이 (캔버스 단위)
var _base_fs := 34              # 지금 글 상자의 기본 글자 크기 (_panel_mode가 정하고, 긴 글은 _fit_text가 줄여요)


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	_off = ScreenMode.extra(get_tree()) * 0.5
	_view_h = maxf(1280.0, ScreenMode.view_size(get_tree()).y)
	Sound.ensure()
	chapter = clampi(Chapters.story_chapter, 1, Chapters.COUNT)
	Save.set_last_chapter(chapter)
	var data: Dictionary = BOOK[chapter]
	_build_3d(data)
	_build_ui()
	_advance()


## 이야기 흐름의 다음 칸으로
func _advance() -> void:
	_flow_i += 1
	var flow: Array = BOOK[chapter].flow
	if _flow_i >= flow.size():
		_finish()
		return
	var step = flow[_flow_i]
	if step is Array:
		_show_pages(step, _advance)
	else:
		start_game(step)


# ------------------------------------------------------------------ 글

func _build_ui() -> void:
	var top := Label.new()
	title_label = top
	top.name = "ChapterTitle"
	top.text = "%d장  %s" % [chapter, Chapters.title(chapter)]
	top.position = Vector2(0, 30)
	top.size = Vector2(720, 70)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(top, 52, Color(1, 0.78, 0.25), Color(0.1, 0.05, 0.05), 12)
	_pin(top)
	add_child(top)
	progress_label = Label.new()
	progress_label.name = "Progress"
	progress_label.position = Vector2(0, 104)
	progress_label.size = Vector2(720, 56)
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(progress_label, 38, Color(1, 0.85, 0.3), Color(0.1, 0.05, 0.05), 10)
	_pin(progress_label)
	add_child(progress_label)
	_build_bar()
	# 동화책 그림: 3D 위에 액자처럼 크게
	pic_layer = Control.new()
	pic_layer.name = "BookPicture"
	pic_layer.position = Vector2.ZERO
	pic_layer.size = Vector2(720, 1280)
	pic_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic_layer.visible = false
	add_child(pic_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.12, 0.07, 0.05, 0.92)
	dim.size = Vector2(720, 1280)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic_layer.add_child(dim)
	var frame := Panel.new()
	frame.position = Vector2(40, 108)
	frame.size = Vector2(640, 780)
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(1, 0.97, 0.9)
	fs.set_corner_radius_all(18)
	fs.border_color = Color(0.55, 0.38, 0.22)
	fs.set_border_width_all(8)
	frame.add_theme_stylebox_override("panel", fs)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic_layer.add_child(frame)
	pic_rect = TextureRect.new()
	pic_rect.position = Vector2(54, 122)
	pic_rect.size = Vector2(612, 752)
	pic_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic_layer.add_child(pic_rect)
	move_child(pic_layer, top.get_index())    # 장 제목은 그림 위에 보여요
	panel = PanelContainer.new()
	panel.position = Vector2(30, 900)
	panel.size = Vector2(660, 256)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.9, 0.95)
	sb.set_corner_radius_all(26)
	sb.border_color = Color(0.45, 0.3, 0.2)
	sb.set_border_width_all(5)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)
	# 글 상자는 누르는 곳이 아니에요. 놀이 중에 글 상자를 톡 해도 놀이로 받아요 (2026-12-01 2장 버그)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 자리는 _panel_mode가 _off까지 넣어 정해요. fit이 한 번 더 내리면 '다음' 버튼에 가려요 (2026-12-01)
	_pin(panel)
	add_child(panel)
	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_label.custom_minimum_size = Vector2(600, 208)
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Cute.style_label(text_label, 34, Color(0.3, 0.18, 0.12))
	panel.add_child(text_label)
	next_button = Cute.button("다음 ▶", Vector2(300, 96), 36, Cute.PINK)
	next_button.name = "Btn_다음"
	next_button.position = Vector2(210, 1170)
	next_button.pressed.connect(_next_page)
	add_child(next_button)
	retry_button = Cute.button("다시 하기", Vector2(300, 96), 36, Cute.PINK)
	retry_button.name = "Btn_다시"
	retry_button.position = Vector2(210, 1170)
	retry_button.visible = false
	retry_button.pressed.connect(retry_game)
	add_child(retry_button)
	# 피하기 놀이: 왼쪽·오른쪽으로 한 칸씩 (글 상자 양옆)
	left_button = Cute.button("◀", Vector2(120, 150), 60, Cute.CARAMEL)
	left_button.name = "Btn_왼쪽"
	left_button.position = Vector2(20, 960)
	left_button.visible = false
	left_button.pressed.connect(func() -> void: move_lane(-1))
	_pin(left_button)
	add_child(left_button)
	right_button = Cute.button("▶", Vector2(120, 150), 60, Cute.CARAMEL)
	right_button.name = "Btn_오른쪽"
	right_button.position = Vector2(580, 960)
	right_button.visible = false
	right_button.pressed.connect(func() -> void: move_lane(1))
	_pin(right_button)
	add_child(right_button)
	# 2026-12-01: 큼직해서 놀이 중에 잘못 누르기 쉬웠어요 → 작게, 왼쪽 위 구석으로
	var home := Cute.button("처음으로", Vector2(124, 50), 20, Cute.CARAMEL)
	home.name = "Btn_처음으로"
	home.position = Vector2(12, 12)
	home.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	_pin(home)
	add_child(home)


## 긴 폰에서 가운데로 옮기지 않고 제자리(화면 위 끝 등)에 두는 것
func _pin(c: Control) -> void:
	c.set_meta("_fit_done", true)


## 화면 위쪽 막대: 타이밍(바늘과 노란 칸), 보스 체력, 연타 힘
func _build_bar() -> void:
	bar_root = Control.new()
	bar_root.name = "GameBar"
	bar_root.position = Vector2((720.0 - BAR_W) * 0.5, 124)
	bar_root.size = Vector2(BAR_W, BAR_H)
	bar_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_root.visible = false
	_pin(bar_root)    # 긴 폰에서도 맨 위에 (내려오면 드래곤 얼굴을 가려요)
	add_child(bar_root)
	var edge := ColorRect.new()
	edge.color = Kit.INK
	edge.position = Vector2(-5, -5)
	edge.size = Vector2(BAR_W + 10, BAR_H + 10)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_root.add_child(edge)
	var bg := ColorRect.new()
	bg.color = Color(0.3, 0.2, 0.16)
	bg.size = Vector2(BAR_W, BAR_H)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_root.add_child(bg)
	bar_fill = ColorRect.new()
	bar_fill.color = Color(0.85, 0.2, 0.25)
	bar_fill.size = Vector2(BAR_W, BAR_H)
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_root.add_child(bar_fill)
	bar_zone = ColorRect.new()
	bar_zone.color = Color(1, 0.82, 0.2)
	bar_zone.size = Vector2(100, BAR_H)
	bar_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_root.add_child(bar_zone)
	bar_needle = ColorRect.new()
	bar_needle.color = Color(1, 1, 1)
	bar_needle.size = Vector2(14, BAR_H + 20)
	bar_needle.position = Vector2(0, -10)
	bar_needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_root.add_child(bar_needle)
	bar_name = Label.new()
	bar_name.size = Vector2(BAR_W, BAR_H)
	bar_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(bar_name, 28, Color.WHITE, Kit.INK, 8)
	bar_root.add_child(bar_name)
	# 보스 약점이 열리면 그 자리에 노란 동그라미와 "톡!" (어디를 누를지 바로 보여요)
	tap_ring = Control.new()
	tap_ring.name = "TapRing"
	tap_ring.size = Vector2(150, 150)
	tap_ring.pivot_offset = Vector2(75, 75)
	tap_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tap_ring.visible = false
	add_child(tap_ring)
	var ring := Panel.new()
	ring.size = Vector2(150, 150)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.set_corner_radius_all(75)
	rs.border_color = Color(1, 0.9, 0.25)
	rs.set_border_width_all(9)
	rs.shadow_color = Color(0, 0, 0, 0.5)
	rs.shadow_size = 4
	ring.add_theme_stylebox_override("panel", rs)
	tap_ring.add_child(ring)
	var tl := Label.new()
	tl.text = "톡!"
	tl.position = Vector2(-25, 146)
	tl.size = Vector2(200, 64)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Cute.style_label(tl, 50, Color(1, 0.9, 0.25), Kit.INK, 10)
	tap_ring.add_child(tl)


func _show_pages(pages: Array, after: Callable) -> void:
	_pages = pages
	_page = 0
	_after = after
	_panel_mode(false)
	panel.visible = true
	next_button.visible = true
	progress_label.text = ""
	_show_page()


## 한 쪽 보여 주기: [그림, 글]이면 동화책 그림을 크게, 글만 있으면 3D 장면 위에 글
func _show_page() -> void:
	var pg = _pages[_page]
	if pg is Array:
		var tex := load("res://assets/book/%s.jpg" % String(pg[0])) as Texture2D
		pic_rect.texture = tex
		pic_layer.visible = tex != null
		text_label.text = String(pg[1])
	else:
		pic_layer.visible = false
		text_label.text = String(pg)
	_fit_text()


## 긴 글은 글자를 조금씩 줄여서 글 상자 안에 다 들어가게 해요 (상자가 커져 '다음' 버튼을 덮지 않게)
func _fit_text() -> void:
	var box := text_label.custom_minimum_size
	var font := text_label.get_theme_font("font")
	var fs := _base_fs
	while fs > 22:
		var h := font.get_multiline_string_size(text_label.text, HORIZONTAL_ALIGNMENT_CENTER, box.x, fs).y
		if h <= box.y:
			break
		fs -= 2
	text_label.add_theme_font_size_override("font_size", fs)


func _next_page() -> void:
	if not next_button.visible:
		return
	Sound.play("swing", 1.3, -8.0)
	_page += 1
	if _page < _pages.size():
		_show_page()
	else:
		pic_layer.visible = false
		next_button.visible = false
		_after.call()


## 놀이 중에는 글 상자를 작게 (양옆에 ◀ ▶ 버튼 자리)
func _panel_mode(playing: bool, dodge := false) -> void:
	# 놀이 중에는 위쪽 장 제목·하트를 작게 올려서 놀이 화면을 넓게 써요
	title_label.position = Vector2(0, 8) if playing else Vector2(0, 30)
	title_label.size.y = 56 if playing else 70
	title_label.add_theme_font_size_override("font_size", 40 if playing else 52)
	progress_label.position = Vector2(0, 62) if playing else Vector2(0, 104)
	progress_label.size.y = 52 if playing else 56
	# 글 칸 크기를 먼저 바꿔야 상자가 줄어들어요
	# 놀이 중에는 글 상자를 아래로 얇게 내려서 왕자·아령이 보이게 해요.
	# 긴 폰에서는 ScreenMode.fit이 옮긴 만큼(_off) 같이 옮겨요.
	if playing and dodge:
		text_label.custom_minimum_size = Vector2(380, PLAY_PANEL_H - 48)
		_base_fs = 28
		panel.position = Vector2(150, _view_h - PLAY_PANEL_FROM_BOTTOM)
		panel.size = Vector2(420, PLAY_PANEL_H)
	elif playing:
		# ◀ ▶ 가 없는 놀이는 글 상자를 넓게
		text_label.custom_minimum_size = Vector2(600, PLAY_PANEL_H - 48)
		_base_fs = 30
		panel.position = Vector2(30, _view_h - PLAY_PANEL_FROM_BOTTOM)
		panel.size = Vector2(660, PLAY_PANEL_H)
	else:
		text_label.custom_minimum_size = Vector2(600, 208)
		_base_fs = 34
		panel.position = Vector2(30, 900) + _off
		panel.size = Vector2(660, 256)
	left_button.position = Vector2(20, _view_h - ARROW_FROM_BOTTOM)
	right_button.position = Vector2(580, _view_h - ARROW_FROM_BOTTOM)
	_fit_text()


# ------------------------------------------------------------------ 놀이 시작·끝

func start_game(spec: Dictionary) -> void:
	game = spec
	game_on = true
	g_t = 0.0
	score = 0
	spawn_t = 0.3
	hearts = 3
	_clear_items()
	pic_layer.visible = false
	next_button.visible = false
	retry_button.visible = false
	var kind := String(spec.kind)
	var dodge := kind == "run" or kind == "boss"
	_panel_mode(true, dodge)
	text_label.text = String(spec.say)
	_fit_text()
	_lane_guides(dodge)
	left_button.visible = dodge
	right_button.visible = dodge
	bar_root.visible = kind in ["timing", "boss", "mash"]
	bar_zone.visible = kind == "timing"
	bar_needle.visible = kind == "timing"
	bar_name.text = ""
	if prince:
		prince.position = PRINCE_HOME
		prince.pose = Prince3D.Pose.IDLE
		prince.cheer = false
	lane = 1
	match kind:
		"whack":
			if prince:
				prince.position = Vector3(-2.0, 0.0, PRINCE_HOME.z)
		"timing":
			needle = 0.0
			needle_dir = 1.0
			needle_speed = float(spec.speed)
			zone_w = float(spec.width)
			_new_zone()
			bar_fill.size.x = 0
			if String(spec.fx) == "lift" and dumbbell:
				dumbbell.visible = true
				dumbbell.position.y = 0.4
		"boss":
			if not target or not is_instance_valid(target) or (String(spec.weak) != "spot" and not (target is Dragon3D)):
				target = _dragon(chapter >= 6)
				target.set_meta("base_scale", target.scale)
				if dumbbell:
					dumbbell.visible = false
			target.visible = true
			if target is Dragon3D:
				target.dizzy = false
				# 싸울 때는 조금 뒤로 물러나 얼굴이 화면 안에 보이게
				target.position = BOSS_SPOT
				target.rotation.y = -1.75
			boss_hp = int(spec.hp)
			weak_open = false
			weak_t = float(spec.open_every) * 0.6
			attack_t = float(spec.attack_every)
			if not weak_node:
				weak_node = Kit.sphere(view, 0.42, Color(1, 0.95, 0.4), Vector3.ZERO, Vector3.ONE, 3.0, false)
			weak_node.visible = false
			bar_fill.color = Color(0.85, 0.2, 0.25)
			_lane_to(1, true)
		"run":
			_lane_to(1, true)
			_build_rings()
		"mash":
			power = 0.0
			bar_fill.color = Color(1, 0.8, 0.2)
			bar_name.text = "똥의 신의 힘"
			if prince:
				prince.deity = true
				prince.pose = Prince3D.Pose.CHARGE
	_hud()
	Sound.play("warn", 1.2, -6.0)
	view.comic(Vector2(360, 520), "시작!", Color(1, 0.85, 0.3), 0.8)


func _game_won() -> void:
	game_on = false
	_clear_attacks()
	_lane_guides(false)
	left_button.visible = false
	right_button.visible = false
	if weak_node:
		weak_node.visible = false
	var kind := String(game.kind)
	match kind:
		"boss":
			if target is Dragon3D:
				target.dizzy = true
				target.chest_glow = false
				var tw := target.create_tween()
				tw.tween_property(target, "position", target.position + Vector3(4, 6 if chapter == 1 else -2, -6), 1.2)
			else:
				var tw := target.create_tween()
				tw.tween_property(target, "rotation:z", -1.4, 0.6)
			view.impact(Vector2(470, 420), "KO!", Color(1, 0.4, 0.3), 1.8)
		"mash":
			_god_beam()
		"run":
			for r in _rings:
				r.queue_free()
			_rings.clear()
	_clear_items()
	if prince:
		prince.position = PRINCE_HOME
		prince.cheer = true
		prince.pose = Prince3D.Pose.CHEER
	view.flash(Color(1, 0.95, 0.7), 0.4)
	Sound.jingle(true)
	progress_label.text = "잘했어요!"
	bar_root.visible = false
	text_label.text = _praise()
	_fit_text()
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		if is_instance_valid(prince):
			prince.cheer = false
			prince.pose = Prince3D.Pose.IDLE
		_advance())


func _praise() -> String:
	match String(game.kind):
		"boss":
			return "해냈어요! 하트 %d개 남기고 이겼어요!" % hearts
		"run":
			return "반짝이는 돌을 다 모았어요!"
		"mash":
			return "똥의 신의 힘이 터져 나와요!"
	return "잘했어요! 아주 멋져요!"


func _game_lost() -> void:
	game_on = false
	_clear_attacks()
	_clear_items()
	_lane_guides(false)
	if weak_node:
		weak_node.visible = false
	left_button.visible = false
	right_button.visible = false
	if prince:
		prince.pose = Prince3D.Pose.HURT
	Sound.play("fail", 1.0, -2.0)
	_panel_mode(false)    # 글 상자를 '다시 하기' 위 제자리로
	progress_label.text = "으앙!"
	text_label.text = "아야야! 하트가 다 떨어졌어요.\n한 번 더 해 볼까요?"
	_fit_text()
	retry_button.visible = true


func retry_game() -> void:
	if game_on or game.is_empty():
		return
	retries += 1
	retry_button.visible = false
	start_game(game)


func _clear_items() -> void:
	for it in items:
		if is_instance_valid(it.node):
			it.node.queue_free()
	items.clear()


func _clear_attacks() -> void:
	for a in attacks:
		for w in a.warns:
			if is_instance_valid(w):
				w.queue_free()
	attacks.clear()
	if tap_ring:
		tap_ring.visible = false


## 피하기 놀이(굴 달리기·보스): 땅 위에 세 줄을 그어 어느 줄로 피할지 보여요
func _lane_guides(on: bool) -> void:
	for m in _lane_marks:
		if is_instance_valid(m):
			m.queue_free()
	_lane_marks.clear()
	if not on or not view:
		return
	var col := Color(1, 0.95, 0.8, 0.45)
	for i in 4:
		var x := -3.3 + i * 2.2
		var b := Kit.box(view, Vector3(0.12, 0.02, 34.0), col, Vector3(x, 0.02, -12.0), 0.0, false)
		b.material_override = Kit.mat(col, 0.6, 0.5, true, false)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lane_marks.append(b)


func _hud() -> void:
	var kind := String(game.kind)
	var h := "♥".repeat(hearts) + "♡".repeat(3 - hearts)
	match kind:
		"whack", "timing":
			var goal := int(game.goal)
			progress_label.text = "●".repeat(score) + "○".repeat(maxi(0, goal - score))
		"run":
			progress_label.text = "%s     반짝 %d / %d" % [h, score, int(game.goal)]
		"boss":
			progress_label.text = h
			bar_fill.size.x = BAR_W * float(boss_hp) / float(game.hp)
			bar_name.text = "대마왕" if String(game.weak) == "spot" else "똥 드래곤"
		"mash":
			progress_label.text = "톡톡톡톡!"
			bar_fill.size.x = BAR_W * clampf(power, 0.0, 1.0)


# ------------------------------------------------------------------ 터치

## 2026-12-01 테스터 "스토리모드 2장 안 넘어가져":
##  - 폰에서 손가락 한 번이 터치와 (흉내 낸) 마우스 두 번으로 들어와서 한 번 톡이 두 번 셌어요.
##    아령 놀이는 맞힌 바로 뒤에 노란 칸이 옮겨져 두 번째가 늘 '뿡!' 실수가 됐어요. → 터치 한 번만 받아요.
##  - 글 상자와 그 아래(왕자·아령이 있는 곳)를 톡 하면 아무 일도 없었어요. → 화면 어디를 톡 해도 받아요.
##    (◀ ▶·다음·처음으로 버튼은 버튼이 먼저 받아서 놀이로 세지 않아요)
func _gui_input(event: InputEvent) -> void:
	if not game_on:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			tap(event.position)
	elif event is InputEventMouseButton:
		# 마우스는 터치로 바뀌어 들어오지 않을 때만 (PC 창·웹에서 마우스 흉내가 꺼진 경우)
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION \
				and not ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false):
			tap(event.position)


func _unhandled_input(event: InputEvent) -> void:
	if not game_on:
		return
	if event.is_action_pressed("ui_left"):
		move_lane(-1)
	elif event.is_action_pressed("ui_right"):
		move_lane(1)


## 놀이 화면을 한 번 톡 (테스트에서도 불러요)
func tap(pos := Vector2(360, 500)) -> void:
	if not game_on:
		return
	match String(game.kind):
		"whack":
			_tap_whack(pos)
		"timing":
			_tap_timing()
		"run":
			move_lane(-1 if pos.x < 360.0 else 1)
		"boss":
			_tap_boss(pos)
		"mash":
			power += 0.075
			view.comic(pos, ["톡!", "뿌직!", "끙!"][randi() % 3], Color(1, 0.85, 0.3), 0.4)
			Sound.play("power", 0.8 + power * 0.8, -10.0)
			if prince:
				prince.charge = clampf(power, 0.0, 1.0)
			if power >= 1.0:
				_game_won()
				return
			_hud()


func screen_of(p: Vector3) -> Vector2:
	if not view or not view.camera:
		return Vector2(-999, -999)
	return view.camera.unproject_position(p)


func _swing() -> void:
	if prince:
		prince.pose = Prince3D.Pose.SWING
		get_tree().create_timer(0.2).timeout.connect(func() -> void:
			if is_instance_valid(prince) and game_on:
				prince.pose = Prince3D.Pose.CHARGE if String(game.get("kind", "")) == "mash" else Prince3D.Pose.IDLE)


# ------------------------------------------------------------------ 톡톡 잡기 (불·드래곤 그림·벌레·무사·널빤지)

func _spawn_whack() -> void:
	var look := String(game.look)
	var spot := Vector3(randf_range(-0.4, 3.0), 0.0, randf_range(-4.5, -1.0))
	# 겹치지 않게 몇 번 다시 골라요
	for tries in 6:
		var ok := true
		for o in items:
			if (o.base as Vector3).distance_to(spot) < 1.6:
				ok = false
		if ok:
			break
		spot = Vector3(randf_range(-0.4, 3.0), 0.0, randf_range(-4.5, -1.0))
	var n := Node3D.new()
	view.add_child(n)
	var it := {"node": n, "t": 0.0, "life": float(game.life), "base": spot, "shield": false, "phase": randf() * 3.0}
	match look:
		"fire":
			var f := Kit.spike(n, 0.45, 1.3, Color(1, 0.45, 0.1), Vector3(0, 0.0, 0), Vector3.UP, false)
			f.material_override = Kit.mat(Color(1, 0.45, 0.1), 2.5)
			var c := Kit.spike(n, 0.25, 0.8, Color(1, 0.85, 0.3), Vector3(0, 0.0, 0.1), Vector3.UP, false)
			c.material_override = Kit.mat(Color(1, 0.85, 0.3), 3.0)
			Kit.light(n, Vector3(0, 0.8, 0.4), Color(1, 0.5, 0.2), 1.2, 3.0)
		"poster":
			Kit.cylinder(n, 0.06, 0.06, 1.0, Color(0.45, 0.3, 0.18), Vector3(0, 0.5, 0))
			Kit.box(n, Vector3(1.1, 1.0, 0.08), Color(1, 0.96, 0.85), Vector3(0, 1.4, 0))
			Kit.sphere(n, 0.3, Color(0.55, 0.2, 0.7), Vector3(0, 1.45, 0.06), Vector3(1.2, 1, 0.3))
			for s in [-1.0, 1.0]:
				var x := Kit.box(n, Vector3(0.9, 0.09, 0.04), Color(0.9, 0.1, 0.1), Vector3(0, 1.4, 0.1))
				x.rotation.z = s * 0.75
		"bug":
			spot.y = randf_range(2.2, 4.2)
			it.base = spot
			n.set_meta("big", 1.4)
			Kit.sphere(n, 0.38, Color(0.08, 0.06, 0.08), Vector3.ZERO)
			for s in [-1.0, 1.0]:
				Kit.sphere(n, 0.24, Color(0.9, 0.95, 1.0, 0.8), Vector3(s * 0.32, 0.3, -0.05), Vector3(1.2, 0.5, 0.6), 0.0, false)
				Kit.fierce_eye(n, Vector3(s * 0.13, 0.08, 0.33), 0.09, Color(1, 0.9, 0.2), Color(0.8, 0, 0))
		"soldier":
			spot.z = randf_range(-1.0, 0.8)
			spot.x = randf_range(-0.6, 1.4)
			it.base = spot
			for t in [[0.42, 0.3], [0.32, 0.68], [0.22, 0.98]]:
				Kit.sphere(n, t[0], POOP, Vector3(0, t[1], 0), Vector3(1, 0.7, 1))
			Kit.fierce_eye(n, Vector3(-0.1, 0.72, 0.28), 0.07, Color(1, 0.9, 0.2), Color(0.8, 0, 0))
			Kit.fierce_eye(n, Vector3(0.1, 0.72, 0.28), 0.07, Color(1, 0.9, 0.2), Color(0.8, 0, 0))
			var helm := Kit.sphere(n, 0.24, Color(0.55, 0.55, 0.62), Vector3(0, 1.1, 0), Vector3(1, 0.6, 1))
			helm.name = "Helm"
			var sh := Node3D.new()
			sh.name = "Shield"
			sh.position = Vector3(0, 0.55, 0.45)
			n.add_child(sh)
			Kit.cylinder(sh, 0.42, 0.42, 0.08, Color(0.35, 0.42, 0.7), Vector3.ZERO).rotation.x = PI / 2
			Kit.sphere(sh, 0.1, Color(1, 0.8, 0.25), Vector3(0, 0, 0.06))
			n.set_meta("big", 1.4)
			it.shield = true
			it.shield_t = randf_range(0.6, 1.4)
		"house":
			# 부서진 울타리 널빤지 (집 앞마당)
			for px in [-0.55, 0.55]:
				Kit.cylinder(n, 0.07, 0.07, 1.0, Color(0.45, 0.3, 0.18), Vector3(px, 0.5, 0))
			var plank := Kit.box(n, Vector3(1.3, 0.28, 0.1), Color(0.7, 0.48, 0.26), Vector3(0, 0.7, 0.06))
			plank.name = "Plank"
			plank.rotation.z = 0.6
			Kit.label(n, "!", Vector3(0, 1.5, 0.1), 110, Color(1, 0.85, 0.3))
	n.position = spot
	n.scale = Vector3.ONE * 0.01
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * float(n.get_meta("big", 1.0)), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	items.append(it)


func _step_whack(delta: float) -> void:
	spawn_t -= delta
	var live := 0
	for it in items:
		if not it.get("dead", false):
			live += 1
	if spawn_t <= 0.0 and live < int(game.max_on) and score + live < int(game.goal) + 2:
		_spawn_whack()
		spawn_t = float(game.every) * randf_range(0.8, 1.3)
	var look := String(game.look)
	for it in items.duplicate():
		var n: Node3D = it.node
		if it.get("dead", false):
			continue
		it.t += delta
		match look:
			"fire":
				n.scale = Vector3.ONE * (1.0 + sin(it.t * 14.0) * 0.08 + it.t * 0.12)
			"bug":
				n.position = it.base + Vector3(sin(it.t * 2.2 + it.phase) * 1.3, sin(it.t * 3.1 + it.phase) * 0.5, 0)
			"soldier":
				it.shield_t -= delta
				if it.shield_t <= 0.0:
					it.shield = not it.shield
					it.shield_t = randf_range(1.0, 1.7) if it.shield else randf_range(0.9, 1.3)
				var sh: Node3D = n.get_node("Shield")
				sh.position = Vector3(0, 0.55, 0.45) if it.shield else Vector3(0.55, 0.25, 0.1)
				sh.rotation.z = 0.0 if it.shield else 1.2
				n.position.y = 0.0 if it.shield else absf(sin(it.t * 9.0)) * 0.12
			"house":
				var pl: Node3D = n.get_node("Plank")
				pl.rotation.z = 0.6 + sin(it.t * 6.0) * 0.2
		var life := float(it.life)
		if life > 0.0 and it.t >= life:
			# 놓쳤어요: 불은 화르륵, 그림·벌레는 쏙 숨어요
			misses += 1
			it.dead = true
			var word := "화르륵!" if look == "fire" else "놓쳤다!"
			view.comic(screen_of(n.global_position + Vector3(0, 0.8, 0)), word, Color(1, 0.55, 0.3), 0.45)
			Sound.play("miss", 1.0, -8.0)
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.2)
			tw.tween_callback(func() -> void:
				items.erase(it)
				n.queue_free())


func _whack_point(it: Dictionary) -> Vector3:
	var n: Node3D = it.node
	match String(game.look):
		"fire":
			return n.global_position + Vector3(0, 0.6, 0)
		"poster":
			return n.global_position + Vector3(0, 1.3, 0)
		"soldier":
			return n.global_position + Vector3(0, 0.6, 0)
		"house":
			return n.global_position + Vector3(0, 0.8, 0)
	return n.global_position


func _tap_whack(pos: Vector2) -> void:
	var best: Dictionary = {}
	var best_d := 100.0
	for it in items:
		if it.get("dead", false):
			continue
		var d := screen_of(_whack_point(it)).distance_to(pos)
		if d < best_d:
			best_d = d
			best = it
	if best.is_empty():
		Sound.play("swing", 1.5, -10.0)
		return
	var n: Node3D = best.node
	var at := screen_of(_whack_point(best))
	_swing()
	if String(game.look) == "soldier" and best.shield:
		misses += 1
		view.comic(at, "팅!", Color(0.7, 0.85, 1.0), 0.6)
		Sound.play("clang", randf_range(1.1, 1.3), -4.0)
		var tw := n.create_tween()
		tw.tween_property(n, "position:z", n.position.z - 0.3, 0.06)
		tw.tween_property(n, "position:z", n.position.z, 0.12)
		return
	best.dead = true
	score += 1
	var col := Color(1, 0.85, 0.3)
	match String(game.look):
		"fire":
			col = Color(0.7, 0.9, 1.0)
			view.burst(n.global_position + Vector3(0, 0.5, 0), Color(0.85, 0.9, 1.0), 10, 0.8)
		"house":
			col = Color(0.6, 1.0, 0.5)
			Sound.play("build", 1.0, -4.0)
		_:
			view.burst(n.global_position + Vector3(0, 0.5, 0), Color(0.9, 0.5, 0.3), 8, 0.8)
	view.impact(at, String(game.word), col, 0.8)
	Sound.play("hit" if score < int(game.goal) else "boom", randf_range(0.9, 1.2), -4.0)
	if String(game.look) == "house":
		# 고친 널빤지는 반듯하게 붙어서 남아요
		var pl: Node3D = n.get_node("Plank")
		pl.rotation.z = 0.0
		for c in n.get_children():
			if c is Label3D:
				c.queue_free()
		items.erase(best)
	else:
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(1.4, 0.2, 1.4), 0.1)
		tw.tween_callback(func() -> void:
			items.erase(best)
			n.queue_free())
	_hud()
	if score >= int(game.goal):
		_game_won()


# ------------------------------------------------------------------ 타이밍 맞추기 (아령·초록 소용돌이)

func _new_zone() -> void:
	zone_c = randf_range(0.2 + zone_w * 0.5, 0.8 - zone_w * 0.5)
	bar_zone.position.x = (zone_c - zone_w * 0.5) * BAR_W
	bar_zone.size.x = zone_w * BAR_W


func _step_timing(delta: float) -> void:
	needle += needle_dir * needle_speed * delta
	if needle >= 1.0:
		needle = 1.0
		needle_dir = -1.0
	elif needle <= 0.0:
		needle = 0.0
		needle_dir = 1.0
	bar_needle.position.x = needle * BAR_W - 7.0


func _tap_timing() -> void:
	var fx := String(game.fx)
	if absf(needle - zone_c) <= zone_w * 0.5 + 0.015:
		score += 1
		needle_speed += float(game.speed_up)
		zone_w = maxf(0.14, zone_w - float(game.shrink))
		_new_zone()
		if fx == "lift":
			_swing()
			if prince:
				prince.pose = Prince3D.Pose.CHEER
			if dumbbell:
				var tw := dumbbell.create_tween()
				tw.tween_property(dumbbell, "position:y", 0.4 + float(score) / float(game.goal) * 1.8, 0.15).set_trans(Tween.TRANS_BACK)
			if chapter == 6 and prince:
				prince.arm_level = mini(3, ceili(float(score) * 3.0 / float(game.goal)))
			view.impact(Vector2(360, 560), ["영차!", "으랏차!", "번쩍!"][score % 3], Color(1, 0.85, 0.3), 0.9)
			Sound.play("power", 1.0 + score * 0.08, -4.0)
		else:
			_whirlwind()
	else:
		misses += 1
		if fx == "lift":
			# 힘주다가 그만... (개그)
			view.comic(Vector2(300, 600), "뿡!", Color(0.75, 0.95, 0.45), 0.9)
			view.comic(Vector2(420, 470), "으윽, 무거워!", Color(1, 0.7, 0.5), 0.4)
			Sound.play("fart", randf_range(0.9, 1.2), -2.0)
			if prince:
				prince.pose = Prince3D.Pose.HURT
		else:
			view.comic(Vector2(360, 520), "어라?", Color(0.7, 1.0, 0.6), 0.6)
			Sound.play("miss", 1.0, -4.0)
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			if is_instance_valid(prince) and game_on:
				prince.pose = Prince3D.Pose.IDLE)
	_hud()
	if score >= int(game.goal):
		_game_won()


func _whirlwind() -> void:
	var w := Kit.torus(view, 0.3, 0.6, Color(0.35, 1.0, 0.45), prince.global_position + Vector3(0.6, 1.0, 0), 2.5, false)
	w.rotation.x = PI / 2
	Sound.play("laser", 1.3, -4.0)
	var tw := w.create_tween()
	tw.tween_property(w, "position", Vector3(0.1, 1.6, -3.0), 0.3)
	tw.parallel().tween_property(w, "scale", Vector3.ONE * 2.2, 0.3)
	tw.parallel().tween_property(w, "rotation:z", 8.0, 0.3)
	tw.tween_callback(func() -> void:
		w.queue_free()
		var n := ceili(float(pieces.size()) / float(maxi(1, int(game.goal) - score + 1)))
		for i in n:
			if pieces.is_empty():
				break
			var p: Node3D = pieces.pop_back()
			view.burst(p.global_position, Color(0.85, 0.3, 0.2), 6, 0.9)
			p.visible = false
		view.impact(Vector2(360, 520), "콰지직!", Color(0.6, 1.0, 0.5), 1.2)
		Sound.play("boom", 1.0, -2.0))


# ------------------------------------------------------------------ 줄 바꾸기 (피하기)

func move_lane(dir: int) -> void:
	if not game_on or not (String(game.kind) in ["run", "boss"]):
		return
	var nl := clampi(lane + dir, 0, 2)
	if nl == lane:
		return
	_lane_to(nl, false)
	Sound.play("jump", 1.2, -8.0)


func _lane_to(nl: int, instant: bool) -> void:
	lane = nl
	if not prince:
		return
	var p := Vector3(LANES[lane], 0.0, PRINCE_HOME.z)
	if instant:
		prince.position = p
	else:
		var tw := prince.create_tween()
		tw.tween_property(prince, "position", p, 0.1)


func _hurt(word := "아야!") -> void:
	hearts -= 1
	hurts += 1
	view.shake(0.25, 0.3)
	view.flash(Color(1, 0.2, 0.2), 0.35)
	view.comic(screen_of(prince.global_position + Vector3(0, 1.5, 0)), word, Color(1, 0.45, 0.4), 0.8)
	Sound.play("hurt", 1.0, -2.0)
	prince.pose = Prince3D.Pose.HURT
	get_tree().create_timer(0.4).timeout.connect(func() -> void:
		if is_instance_valid(prince) and game_on:
			prince.pose = Prince3D.Pose.IDLE)
	_hud()
	if hearts <= 0:
		_game_lost()


# ------------------------------------------------------------------ 굴 달리기 (3장)

func _build_rings() -> void:
	for r in _rings:
		r.queue_free()
	_rings.clear()
	for i in 7:
		var r := Kit.torus(view, 4.6, 5.4, Color(0.3, 0.22, 0.17), Vector3(0, 2.2, -22.0 + i * 4.0), 0.0, true)
		r.rotation.x = PI / 2
		_rings.append(r)


func _spawn_run() -> void:
	var roll := randf()
	var kind := "gem" if roll < 0.45 else ("rock" if roll < 0.85 else "boing")
	var l := randi() % 3
	var n := Node3D.new()
	view.add_child(n)
	match kind:
		"gem":
			Kit.sphere(n, 0.32, Color(0.55, 0.95, 1.0), Vector3(0, 0.9, 0), Vector3(1, 1.3, 1), 2.5, false)
		"rock":
			Kit.sphere(n, 0.62, Color(0.42, 0.36, 0.32), Vector3(0, 0.5, 0), Vector3(1.1, 0.85, 1))
			Kit.sphere(n, 0.3, Color(0.5, 0.44, 0.4), Vector3(0.35, 0.85, 0.2))
		"boing":
			# 3장 그림의 보라색 둥근 것 ("뾰이잉!")
			Kit.sphere(n, 0.5, Color(0.6, 0.25, 0.8), Vector3(0, 0.5, 0))
			Kit.eye(n, Vector3(-0.15, 0.65, 0.42), 0.1)
			Kit.eye(n, Vector3(0.15, 0.65, 0.42), 0.1)
	n.position = Vector3(LANES[l], 0, -24.0)
	items.append({"node": n, "kind": kind, "lane": l, "t": 0.0, "done": false, "hop": kind == "boing"})


func _step_run(delta: float) -> void:
	var speed := float(game.speed) + g_t * 0.08
	spawn_t -= delta
	if spawn_t <= 0.0:
		_spawn_run()
		spawn_t = randf_range(0.65, 1.0)
	for r in _rings:
		r.position.z += speed * delta
		if r.position.z > 6.0:
			r.position.z -= 28.0
	if prince:
		prince.position.y = absf(sin(g_t * 10.0)) * 0.15
	for it in items.duplicate():
		var n: Node3D = it.node
		it.t += delta
		n.position.z += speed * delta
		if it.kind == "gem":
			n.rotation.y += delta * 4.0
		elif it.kind == "boing":
			n.position.y = absf(sin(it.t * 6.0)) * 1.0
			# 가까이 오면 옆 줄로 뾰이잉! 튀어요 (한 번)
			if it.hop and n.position.z > -9.0:
				it.hop = false
				var nl := clampi(int(it.lane) + (1 if randf() < 0.5 else -1), 0, 2)
				if nl == it.lane:
					nl = 1
				it.lane = nl
				var tw := n.create_tween()
				tw.tween_property(n, "position:x", LANES[nl], 0.25)
				view.comic(screen_of(n.global_position + Vector3(0, 1.0, 0)), "뾰이잉!", Color(0.85, 0.6, 1.0), 0.45)
				Sound.play("jump", 0.7, -6.0)
		if not it.done and n.position.z >= PRINCE_HOME.z - 0.4:
			it.done = true
			if int(it.lane) == lane:
				if it.kind == "gem":
					score += 1
					view.comic(screen_of(n.global_position + Vector3(0, 1.0, 0)), "반짝!", Color(0.6, 0.95, 1.0), 0.6)
					view.burst(n.global_position + Vector3(0, 0.9, 0), Color(0.6, 0.95, 1.0), 8, 0.7)
					Sound.play("coin", 1.0 + score * 0.05, -4.0)
					items.erase(it)
					n.queue_free()
					_hud()
					if score >= int(game.goal):
						_game_won()
						return
					continue
				else:
					items.erase(it)
					n.queue_free()
					_hurt("쿵!" if it.kind == "rock" else "뾰잉?!")
					if not game_on:
						return
					continue
		if n.position.z > 7.0:
			items.erase(it)
			n.queue_free()


# ------------------------------------------------------------------ 보스 싸움 (드래곤·대마왕)

func _weak_point() -> Vector3:
	if not target:
		return Vector3.ZERO
	match String(game.weak):
		"nose":
			return (target as Dragon3D).nose_global()
		"chest":
			return (target as Dragon3D)._chest.global_position + Vector3(0, 0, 0.3)
	return target.to_global(weak_offset)


func _beam_source() -> Vector3:
	if target is Dragon3D:
		return (target as Dragon3D).nose_global()
	return target.global_position + Vector3(0, 2.2, 0.6)


func _body_point() -> Vector3:
	if target is Dragon3D:
		return (target as Dragon3D)._chest.global_position
	return target.global_position + Vector3(0, 1.6, 0)


func _step_boss(delta: float) -> void:
	# 약점이 열렸다 닫혔다
	weak_t -= delta
	if weak_t <= 0.0:
		weak_open = not weak_open
		weak_t = float(game.open_time) if weak_open else float(game.open_every) * randf_range(0.8, 1.2)
		if weak_open:
			weak_offset = Vector3(randf_range(-0.5, 0.5), randf_range(0.5, 1.8), 0.7)
			Sound.play("flash", 1.4, -8.0)
		if target is Dragon3D:
			target.mouth_open = 1.0 if (weak_open and String(game.weak) == "nose") else 0.6
			if String(game.weak) == "chest":
				target.chest_glow = weak_open
	if weak_node:
		weak_node.visible = weak_open and String(game.weak) != "chest"
		if weak_open:
			weak_node.global_position = _weak_point()
			weak_node.scale = Vector3.ONE * (1.0 + sin(g_t * 16.0) * 0.25)
	if tap_ring:
		tap_ring.visible = weak_open
		if weak_open:
			tap_ring.position = screen_of(_weak_point()) - Vector2(75, 75)
			tap_ring.scale = Vector2.ONE * (1.0 + sin(g_t * 10.0) * 0.12)
	# 공격: 줄에 빨간 경고 → 보라 광선
	attack_t -= delta
	if attack_t <= 0.0:
		_start_attack()
		attack_t = float(game.attack_every) * randf_range(0.85, 1.15)
	for a in attacks.duplicate():
		a.t -= delta
		for w in a.warns:
			w.visible = fmod(a.t, 0.2) > 0.08
		if a.t <= 0.0:
			attacks.erase(a)
			for w in a.warns:
				w.queue_free()
			_fire_beam(a.lanes)
			if not game_on:
				return
	if target is Dragon3D:
		target.angry = 1.0 if not attacks.is_empty() else 0.2


func _start_attack() -> void:
	# 왕자가 있는 줄을 자주 노려요. 피할 줄은 늘 남겨요
	var ls: Array = [lane if randf() < 0.7 else randi() % 3]
	if game.get("double", false) and randf() < 0.45:
		var other := (int(ls[0]) + 1 + randi() % 2) % 3
		ls.append(other)
	var warns: Array = []
	for l in ls:
		# 맞을 자리에 빨간 동그라미와 "!"
		var w := Node3D.new()
		w.position = Vector3(LANES[l], 0.05, PRINCE_HOME.z)
		view.add_child(w)
		var disc := Kit.cylinder(w, 0.95, 0.95, 0.05, Color(1, 0.15, 0.1, 0.6), Vector3.ZERO, 0.0, false)
		disc.material_override = Kit.mat(Color(1, 0.15, 0.1, 0.6), 1.5, 0.5, true, false)
		Kit.label(w, "!", Vector3(0, 2.6, 0), 150, Color(1, 0.3, 0.2))
		warns.append(w)
	attacks.append({"lanes": ls, "t": float(game.warn), "warns": warns})
	Sound.play("warn", 1.0, -6.0)


func _fire_beam(ls: Array) -> void:
	var col := Color(0.75, 0.3, 1.0) if String(game.weak) != "spot" else Color(0.55, 0.15, 0.75)
	var from := _beam_source()
	for l in ls:
		var to := Vector3(LANES[l], 0.3, PRINCE_HOME.z)
		var b := Kit.cylinder(view, 0.45, 0.45, 1.0, col, Vector3.ZERO, 3.0, false)
		Kit.stretch_between(b, from, to)
		view.burst(to, col, 10, 1.0)
		var tw := b.create_tween()
		tw.tween_interval(0.12)
		tw.tween_property(b, "scale", Vector3(0.05, b.scale.y, 0.05), 0.25)
		tw.tween_callback(b.queue_free)
	view.shake(0.12, 0.2)
	Sound.play("laser", 0.9, -4.0)
	if lane in ls:
		_hurt("아야야!")
	else:
		view.comic(screen_of(prince.global_position + Vector3(0, 1.8, 0)), "휴~ 피했다!", Color(0.7, 1.0, 0.6), 0.4)


func _tap_boss(pos: Vector2) -> void:
	if not target:
		return
	var dmg := 0
	var at := pos
	var big := false
	if weak_open and screen_of(_weak_point()).distance_to(pos) < 110.0:
		dmg = int(game.weak_dmg)
		big = true
		at = screen_of(_weak_point())
	elif screen_of(_body_point()).distance_to(pos) < 190.0 and int(game.body_dmg) > 0:
		dmg = int(game.body_dmg)
	if dmg <= 0:
		if screen_of(_body_point()).distance_to(pos) < 190.0:
			view.comic(pos, "반짝일 때!", Color(1, 0.9, 0.6), 0.35)
		Sound.play("swing", 1.4, -10.0)
		return
	boss_hp = maxi(0, boss_hp - dmg)
	_swing()
	if big:
		view.impact(at, String(game.word), Color(1, 0.85, 0.3), 1.3)
		Sound.play("boom", randf_range(0.95, 1.1), -2.0)
		weak_open = false
		weak_t = float(game.open_every)
		tap_ring.visible = false
		if target is Dragon3D:
			target.chest_glow = false
			target.mouth_open = 0.6
	else:
		view.impact(at, ["퍽!", "탁!", "툭!"][randi() % 3], Color(1, 0.95, 0.8), 0.45)
		Sound.play("hit", randf_range(0.9, 1.2), -6.0)
	if target.get("flash") != null:
		target.flash = 0.15
	var bs: Vector3 = target.get_meta("base_scale", Vector3.ONE)
	var tw := target.create_tween()
	tw.tween_property(target, "scale", bs * 0.93, 0.05)
	tw.tween_property(target, "scale", bs, 0.1)
	_hud()
	if boss_hp <= 0:
		_game_won()


# ------------------------------------------------------------------ 똥의 신 (7장 연타)

func _step_mash(delta: float) -> void:
	power = maxf(0.0, power - delta * 0.16)
	if prince:
		prince.charge = clampf(power, 0.0, 1.0)
	_hud()


func _god_beam() -> void:
	if not prince or not target:
		return
	var from := prince.global_position + Vector3(0.3, 1.6, 0)
	var to := _body_point()
	var b := Kit.cylinder(view, 0.7, 0.7, 1.0, Color(1, 0.85, 0.3), Vector3.ZERO, 3.5, false)
	Kit.stretch_between(b, from, to)
	var tw := b.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(b, "scale", Vector3(0.05, b.scale.y, 0.05), 0.3)
	tw.tween_callback(b.queue_free)
	view.impact(screen_of(to), "콰콰콰쾅!", Color(1, 0.85, 0.3), 2.0)
	Sound.play("boom", 0.8, 0.0)
	if target is Dragon3D:
		target.dizzy = true
		var tw2 := target.create_tween()
		tw2.tween_property(target, "position", target.position + Vector3(6, 10, -10), 1.4)
		tw2.parallel().tween_property(target, "scale", Vector3.ONE * 0.3, 1.4)


# ------------------------------------------------------------------ 매 프레임

func _process(delta: float) -> void:
	_t += delta
	if not game_on:
		return
	g_t += delta
	match String(game.kind):
		"whack":
			_step_whack(delta)
		"timing":
			_step_timing(delta)
		"run":
			_step_run(delta)
		"boss":
			_step_boss(delta)
		"mash":
			_step_mash(delta)


## 자동 확인용: 놀이를 알맞게 한 번 해요 (잘하는 아이처럼)
func bot_step(delta: float) -> void:
	_bot_t -= delta
	if not game_on or _bot_t > 0.0:
		return
	_bot_t = 0.12
	match String(game.kind):
		"whack":
			for it in items:
				if not it.get("dead", false) and not (String(game.look) == "soldier" and it.shield) and it.t > 0.2:
					tap(screen_of(_whack_point(it)))
					return
		"timing":
			if absf(needle - zone_c) < zone_w * 0.3:
				tap()
			else:
				_bot_t = 0.0
		"run":
			var danger := [false, false, false]
			var gem := -1
			for it in items:
				var z: float = it.node.position.z
				if z > -12.0 and z < PRINCE_HOME.z:
					if it.kind == "gem":
						gem = int(it.lane)
					else:
						danger[int(it.lane)] = true
			if danger[lane]:
				for l in [lane - 1, lane + 1, lane - 2, lane + 2]:
					if l >= 0 and l <= 2 and not danger[l] and absi(l - lane) == 1:
						move_lane(l - lane)
						return
			elif gem >= 0 and gem != lane and not danger[lane + signi(gem - lane)]:
				move_lane(signi(gem - lane))
		"boss":
			for a in attacks:
				if lane in a.lanes:
					for d in [-1, 1]:
						var l: int = lane + d
						if l >= 0 and l <= 2 and not (l in a.lanes):
							move_lane(d)
							return
			if weak_open:
				tap(screen_of(_weak_point()))
			elif int(game.body_dmg) > 0:
				tap(screen_of(_body_point()))
		"mash":
			tap()


func _finish() -> void:
	var stars := 3
	if retries > 0:
		stars -= 1
	if misses + hurts >= 6:
		stars -= 1
	stars = clampi(stars, 1, 3)
	var unlocked: Dictionary = Save.record_chapter_win(chapter, stars)
	_panel_mode(false)
	progress_label.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	var lines := "%d장 '%s' 끝!" % [chapter, Chapters.title(chapter)]
	if stars < 3:
		lines += "\n실수를 줄이면 별 3개!"
	if unlocked.get("hero_new", false):
		lines += "\n\n스토리 완성 선물!\n서바이버에서 돌 똥을 쓸 수 있어요!"
	text_label.text = lines
	_fit_text()
	next_button.visible = false
	Sound.play("win", 1.0, -2.0)
	if unlocked.get("hero_new", false):
		_show_hero_unlock()
	var b: Button
	if chapter < Chapters.COUNT:
		Save.set_last_chapter(chapter + 1)
		b = Cute.button("%d장으로 ▶" % (chapter + 1), Vector2(360, 100), 36, Cute.PINK)
		b.name = "Btn_다음장"
		b.pressed.connect(func() -> void:
			get_tree().change_scene_to_file(Chapters.scene(chapter + 1)))
	else:
		b = Cute.button("처음 화면으로", Vector2(360, 100), 34, Cute.PINK)
		b.name = "Btn_끝"
		b.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	b.position = Vector2(180, 1170)
	add_child(b)


## 스토리 완료 선물: 새 캐릭터 해금 알림 (2026-12-18 오빠 "사람들이 알 수 있게")
func _show_hero_unlock() -> void:
	var hero_name := String(SurvivorRules.HEROES["rock"].name)
	var card := PanelContainer.new()
	card.name = "HeroUnlockBanner"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.93, 0.6)
	sb.border_color = Color(0.95, 0.6, 0.1)
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(36)
	card.add_theme_stylebox_override("panel", sb)
	card.size = Vector2(600, 330)
	card.position = Vector2(60, 760)
	card.pivot_offset = card.size / 2.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = "NEW! 새 친구 해금!\n%s\n서바이버에서 골라 보세요" % hero_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", Color(0.45, 0.2, 0.05))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(l)
	add_child(card)
	card.scale = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var pulse := create_tween().set_loops()
	pulse.tween_property(card, "scale", Vector2.ONE * 1.05, 0.6).set_delay(0.5)
	pulse.tween_property(card, "scale", Vector2.ONE, 0.6)


## 다 끝난 장의 별 (테스트에서 봐요)
func result_stars() -> int:
	return Save.best_stars(chapter)


# ------------------------------------------------------------------ 3D 그림

func _build_3d(data: Dictionary) -> void:
	view = StageView.new()
	view.name = "View3D"
	# 2026-11-30 주인님 "약간 3D 형태로 앞의 장애물도 보이게":
	# 위에서 비스듬히 내려다봐서 땅 위 세 줄과 앞에서 오는 것이 미리 보여요
	view.cam_height = CAM_HEIGHT
	view.cam_z = CAM_Z
	view.pitch_deg = CAM_PITCH
	view.fov_deg = CAM_FOV
	add_child(view)
	move_child(view, 0)
	var sky: Array = data.sky
	view.setup(sky[0], sky[1], Color(0.55, 0.5, 0.65), Color(1, 0.95, 0.85), 0.9)
	var ground_col := Color(0.25, 0.22, 0.2)
	match String(data.scene):
		"training", "peace":
			ground_col = Color(0.4, 0.6, 0.3)
		"cave":
			ground_col = Color(0.18, 0.14, 0.12)
	Kit.box(view, Vector3(80, 1, 60), ground_col, Vector3(0, -0.5, -20)).material_override = Kit.matte(ground_col)
	prince = Prince3D.new()
	prince.position = PRINCE_HOME
	prince.scale = Vector3.ONE * PRINCE_SCALE
	view.add_child(prince)
	prince.facing = 1.0
	if chapter == 7:
		prince.arm_level = 3
	match String(data.scene):
		"village":
			_houses(true)
			target = _dragon(false)
		"training":
			_dumbbell()
			if chapter == 6:
				prince.arm_level = 0
		"cave":
			for i in 5:
				var a := i * 0.6 - 1.2
				Kit.sphere(view, 2.2, Color(0.3, 0.24, 0.2), Vector3(sin(a) * 6.0, 2.0 + cos(a) * 3.0, -6.0), Vector3(1, 1.2, 1))
		"wall":
			for r in 4:
				for c in 6:
					var bk := Kit.box(view, Vector3(1.15, 0.6, 0.6), Color(0.75, 0.18, 0.15), Vector3(-2.9 + c * 1.2 + (r % 2) * 0.3, 0.35 + r * 0.65, -3.0))
					if c >= 2 and c <= 3:
						pieces.append(bk)
			for c in 6:
				var top := Kit.box(view, Vector3(1.15, 0.6, 0.6), Color(0.75, 0.18, 0.15), Vector3(-2.9 + c * 1.2, 3.0, -3.0))
				if c >= 2 and c <= 3:
					pieces.append(top)
		"demon":
			target = _demon()
		"dragon":
			target = _dragon(true)
		"peace":
			_houses(false)
			for i in 5:
				var cz := Node3D.new()
				cz.position = Vector3(-3.0 + i * 1.5, 0.0, 0.5)
				view.add_child(cz)
				for t in [[0.3, 0.2], [0.22, 0.45], [0.14, 0.65]]:
					Kit.sphere(cz, t[0], Color(0.7, 0.48, 0.25), Vector3(0, t[1], 0), Vector3(1, 0.7, 1))
				var tw := cz.create_tween().set_loops()
				tw.tween_property(cz, "position:y", 0.4, 0.3 + i * 0.05)
				tw.tween_property(cz, "position:y", 0.0, 0.3 + i * 0.05)
	if target:
		target.set_meta("base_scale", target.scale)


func _houses(burning: bool) -> void:
	for i in 5:
		var hx := -6.0 + i * 3.0
		var hz := -6.5 - (i % 2) * 1.2
		Kit.box(view, Vector3(1.6, 1.4, 1.3), Color(0.45, 0.38, 0.5), Vector3(hx, 0.7, hz))
		Kit.prism(view, Vector3(1.9, 1.0, 1.5), Color(0.6, 0.15, 0.18), Vector3(hx, 1.9, hz))
		if burning and i % 2 == 0:
			var f := Kit.spike(view, 0.4, 1.2, Color(1, 0.45, 0.1), Vector3(hx, 2.3, hz), Vector3.UP, false)
			f.material_override = Kit.mat(Color(1, 0.45, 0.1), 2.5)


func _dumbbell() -> void:
	var d := Node3D.new()
	d.position = Vector3(1.6, 0.4, 1.6)
	view.add_child(d)
	Kit.cylinder(d, 0.08, 0.08, 1.6, Color(0.7, 0.7, 0.75), Vector3.ZERO).rotation.z = PI / 2
	for sx in [-0.8, 0.8]:
		Kit.cylinder(d, 0.35, 0.35, 0.3, Color(0.25, 0.25, 0.3), Vector3(sx, 0, 0)).rotation.z = PI / 2
	dumbbell = d


func _dragon(final: bool) -> Node3D:
	var dragon := Dragon3D.new()
	dragon.position = Vector3(2.0, 0.0, -13.0)
	dragon.scale = Vector3.ONE * 2.6
	view.add_child(dragon)
	dragon.facing = 1.0
	dragon.rotation.y = -2.25
	dragon.mouth_open = 0.8
	dragon.angry = 0.3
	dragon.wings_up = true
	dragon.head_target = Vector3(1.9, 2.3, 0.3)
	if final:
		dragon.blue_spikes = true
		dragon.chest_glow = chapter != 7
	return dragon


func _demon() -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(1.5, 0, -3.8)
	n.scale = Vector3.ONE * 1.8
	view.add_child(n)
	Kit.prism(n, Vector3(2.0, 2.2, 0.15), Color(0.42, 0.12, 0.62), Vector3(0, 1.1, -0.55))
	for t in [[0.95, 0.5, 0.55], [0.75, 1.2, 0.6], [0.55, 1.75, 0.66]]:
		Kit.sphere(n, t[0], POOP, Vector3(0, t[1], 0), Vector3(1, t[2], 0.9))
	for sx in [-1.0, 1.0]:
		for i in 5:
			var t := i / 4.0
			var a := t * 1.6
			Kit.sphere(n, 0.17 * (1.0 - t * 0.75), Color(0.95, 0.12, 0.1), Vector3(sx * (0.35 + sin(a) * 0.45), 2.05 + (1.0 - cos(a)) * 0.15 + t * 0.55, 0))
		Kit.fierce_eye(n, Vector3(sx * 0.25, 1.35, 0.62), 0.16, Color(1, 0.9, 0.2), Color(0.8, 0.0, 0.0))
	n.rotation.y = -0.5
	return n
