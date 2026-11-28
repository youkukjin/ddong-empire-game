extends Control
## 스토리 모드 그림 이야기책 (2026-11-28 사용자: "스토리 모드 세로 전용으로 쉽게, 대충 스토리만 알 수 있게").
## 장마다: 그림 위 이야기 몇 쪽 → 화면을 톡톡 하는 쉬운 한 가지 → 마무리 이야기 → 다음 장.
## 3D 그림은 처음 화면과 같은 크레용 3D예요. 지는 일은 없어요.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Chapters := preload("res://scripts/chapters.gd")
const StageView := preload("res://scripts/view3d/stage_view.gd")
const Prince3D := preload("res://scripts/view3d/prince_3d.gd")
const Dragon3D := preload("res://scripts/view3d/dragon_3d.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const TITLE_SCENE := "res://scenes/title/title_screen.tscn"

const POOP := Color(0.56, 0.33, 0.15)

## 장마다 이야기. task: 톡톡 할 일 (prompt, 몇 번, 톡 할 때 글자)
const BOOK := {
	1: {"scene": "village", "sky": [Color(0.04, 0.02, 0.1), Color(0.45, 0.08, 0.15)],
		"intro": ["똥 제국의 마을은 평화로웠어요.", "그런데 어느 밤, 가시 머리의 보라색 똥 드래곤이 나타나 마을에 불을 뿜었어요!"],
		"task": ["드래곤의 빛나는 코를 톡톡! 쫓아내요", 6, "톡!"],
		"outro": ["드래곤이 깜짝 놀라 날아갔어요.\n똥 왕자는 다짐했어요. \"꼭 물리칠 거야!\""]},
	2: {"scene": "training", "sky": [Color(0.35, 0.6, 0.95), Color(0.95, 0.85, 0.6)],
		"intro": ["드래곤을 이기려면 먼저 준비해야 해요.", "힘도 기르고, 검과 사슬 무기도 익혀요."],
		"task": ["톡톡 눌러 아령을 들어요!", 8, "영차!"],
		"outro": ["일주일 동안 열심히 준비했어요.\n이제 드래곤을 찾으러 가요!"]},
	3: {"scene": "cave", "sky": [Color(0.05, 0.04, 0.06), Color(0.2, 0.14, 0.12)],
		"intro": ["마을 근처에 수상한 구멍이 있었어요.", "구불구불 어두운 굴 어딘가에 드래곤의 본거지가 있을 거예요."],
		"task": ["반짝이는 돌을 톡톡! 길을 밝혀요", 6, "반짝!"],
		"outro": ["굴 끝에서 드래곤의 본거지가 보였어요.\n그런데 단단한 성벽이 막고 있었어요."]},
	4: {"scene": "wall", "sky": [Color(0.12, 0.05, 0.1), Color(0.5, 0.15, 0.12)],
		"intro": ["본거지 아래를 벽돌 성벽이 막고 있었어요.", "사슬 무기의 초록 소용돌이로 부숴요!"],
		"task": ["성벽을 톡톡! 벽돌을 부숴요", 8, "콰지직!"],
		"outro": ["성벽에 구멍이 뚫렸어요!\n그런데 그 뒤에 똥 무사들과 똥 대마왕이 있었어요."]},
	5: {"scene": "demon", "sky": [Color(0.1, 0.03, 0.12), Color(0.45, 0.1, 0.25)],
		"intro": ["뿔 달린 똥 대마왕이 앞을 막았어요.", "\"여기는 못 지나간다!\""],
		"task": ["대마왕을 톡톡! 검으로 쳐요", 8, "챙!"],
		"outro": ["대마왕이 쓰러졌어요!\n그때 보라색 광선이 콰앙! 드래곤이었어요.", "지친 왕자는 물러났어요.\n\"더 강해져서 다시 올 거야!\""]},
	6: {"scene": "training", "sky": [Color(0.95, 0.55, 0.35), Color(0.98, 0.85, 0.55)],
		"intro": ["똥 왕자는 일주일 동안 더 강해지기로 했어요.", "백성도 돕고, 무기도 강화하고, 아령도 더 무겁게!"],
		"task": ["톡톡 눌러 더 강해져요!", 10, "힘!"],
		"outro": ["팔이 우람해졌어요!\n이제 드래곤과 다시 싸울 시간이에요."]},
	7: {"scene": "dragon", "sky": [Color(0.08, 0.02, 0.12), Color(0.6, 0.15, 0.2)],
		"intro": ["똥 드래곤과 마지막 싸움이에요!", "가슴의 빛나는 비늘이 약점이에요."],
		"task": ["드래곤 가슴을 톡톡! 힘껏 쳐요", 12, "콰앙!"],
		"outro": ["드래곤이 쓰러졌어요!", "하늘에서 금빛 기둥이 내려왔어요.\n똥 왕자는 똥의 신이 되었어요!"]},
	8: {"scene": "peace", "sky": [Color(0.45, 0.7, 1.0), Color(1.0, 0.85, 0.6)],
		"intro": ["드래곤이 사라지고 아침이 왔어요.", "부서진 집을 함께 고쳐요!"],
		"task": ["집을 톡톡! 뚝딱 고쳐요", 8, "뚝딱!"],
		"outro": ["백성들이 집으로 돌아갔어요.\n똥 제국은 다시 평화를 찾았어요!", "끝\n\n\"똥제국의 위기\"를 끝까지 봐 줘서 고마워요!"]},
}

var chapter := 1
var view: Node3D
var prince: Node3D
var target: Node3D
var pieces: Array = []          # 톡 할 때마다 하나씩 사라지는 것 (벽돌·불)
var panel: PanelContainer
var text_label: Label
var next_button: Button
var progress_label: Label
var _pages: Array = []
var _page := 0
var _after: Callable
var _tapping := false
var _taps := 0
var _need := 1
var _t := 0.0


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	Sound.ensure()
	chapter = clampi(Chapters.story_chapter, 1, Chapters.COUNT)
	Save.set_last_chapter(chapter)
	var data: Dictionary = BOOK[chapter]
	_build_3d(data)
	_build_ui()
	_show_pages(data.intro, _start_task)


# ------------------------------------------------------------------ 글

func _build_ui() -> void:
	var top := Label.new()
	top.name = "ChapterTitle"
	top.text = "%d장  %s" % [chapter, Chapters.title(chapter)]
	top.position = Vector2(0, 30)
	top.size = Vector2(720, 70)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(top, 52, Color(1, 0.78, 0.25), Color(0.1, 0.05, 0.05), 12)
	add_child(top)
	progress_label = Label.new()
	progress_label.position = Vector2(0, 110)
	progress_label.size = Vector2(720, 50)
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(progress_label, 36, Color(1, 0.85, 0.3), Color(0.1, 0.05, 0.05), 10)
	add_child(progress_label)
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
	add_child(panel)
	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_label.custom_minimum_size = Vector2(600, 208)
	Cute.style_label(text_label, 34, Color(0.3, 0.18, 0.12))
	panel.add_child(text_label)
	next_button = Cute.button("다음 ▶", Vector2(300, 96), 36, Cute.PINK)
	next_button.name = "Btn_다음"
	next_button.position = Vector2(210, 1170)
	next_button.pressed.connect(_next_page)
	add_child(next_button)
	var home := Cute.button("처음으로", Vector2(170, 64), 24, Cute.CARAMEL)
	home.name = "Btn_처음으로"
	home.position = Vector2(530, 1196)
	home.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	add_child(home)


func _show_pages(pages: Array, after: Callable) -> void:
	_pages = pages
	_page = 0
	_after = after
	panel.visible = true
	next_button.visible = true
	progress_label.text = ""
	text_label.text = String(_pages[0])


func _next_page() -> void:
	Sound.play("swing", 1.3, -8.0)
	_page += 1
	if _page < _pages.size():
		text_label.text = String(_pages[_page])
	else:
		_after.call()


# ------------------------------------------------------------------ 톡톡

func _start_task() -> void:
	var task: Array = BOOK[chapter].task
	_need = int(task[1])
	_taps = 0
	_tapping = true
	next_button.visible = false
	text_label.text = String(task[0])
	_update_progress()


func _update_progress() -> void:
	progress_label.text = "●".repeat(_taps) + "○".repeat(_need - _taps)


func _gui_input(event: InputEvent) -> void:
	if not _tapping:
		return
	var pressed: bool = (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if not pressed:
		return
	var pos: Vector2 = event.position
	if pos.y > 880.0:
		return
	tap(pos)


## 화면 위쪽을 한 번 톡 (테스트에서도 불러요)
func tap(pos := Vector2(360, 500)) -> void:
	if not _tapping:
		return
	_taps += 1
	var word := String(BOOK[chapter].task[2])
	view.impact(pos, word, Color(1, 0.85, 0.3), 0.8)
	Sound.play("hit" if _taps < _need else "boom", randf_range(0.9, 1.2), -4.0)
	if prince and prince.get("pose") != null:
		prince.pose = Prince3D.Pose.SWING if chapter != 2 and chapter != 6 else Prince3D.Pose.CHEER
		get_tree().create_timer(0.2).timeout.connect(func() -> void:
			if is_instance_valid(prince):
				prince.pose = Prince3D.Pose.IDLE)
	_react()
	_update_progress()
	if _taps >= _need:
		_tapping = false
		_task_done()


func _react() -> void:
	if not pieces.is_empty():
		var p: Node3D = pieces.pop_back()
		view.burst(p.global_position, Color(0.9, 0.5, 0.3), 6, 0.8)
		p.visible = false
	if target:
		var tw := target.create_tween()
		tw.tween_property(target, "scale", target.get_meta("base_scale", Vector3.ONE) * 0.9, 0.06)
		tw.tween_property(target, "scale", target.get_meta("base_scale", Vector3.ONE), 0.12)
		if target.get("flash") != null:
			target.flash = 0.15
	if chapter == 6 and prince:
		prince.arm_level = mini(3, _taps * 4 / _need)


func _task_done() -> void:
	match BOOK[chapter].scene:
		"village", "dragon":
			if target:
				target.dizzy = true
				var tw := target.create_tween()
				tw.tween_property(target, "position", target.position + Vector3(4, 6 if chapter == 1 else -2, -6), 1.2)
		"demon":
			if target:
				var tw := target.create_tween()
				tw.tween_property(target, "rotation:z", -1.4, 0.6)
	if prince:
		prince.cheer = true
		if chapter == 7:
			prince.deity = true
	view.flash(Color(1, 0.95, 0.7), 0.4)
	Sound.jingle(true)
	progress_label.text = "잘했어요!"
	get_tree().create_timer(0.9).timeout.connect(func() -> void: _show_pages(BOOK[chapter].outro, _finish))


func _finish() -> void:
	var unlocked: Dictionary = Save.record_chapter_win(chapter, 3)
	var lines := "%d장 '%s' 끝!" % [chapter, Chapters.title(chapter)]
	if unlocked.get("hero_new", false):
		lines += "\n\n스토리 완성 선물!\n서바이버에서 돌 똥을 쓸 수 있어요!"
	text_label.text = lines
	next_button.visible = false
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


# ------------------------------------------------------------------ 3D 그림

func _build_3d(data: Dictionary) -> void:
	view = StageView.new()
	view.name = "View3D"
	view.cam_height = 3.0
	view.cam_z = 12.0
	view.pitch_deg = 4.0
	view.fov_deg = 62.0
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
	prince.position = Vector3(-1.6, 0.0, 2.0)
	prince.scale = Vector3.ONE * 1.3
	view.add_child(prince)
	prince.facing = 1.0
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
			for i in 6:
				var s := Kit.sphere(view, 0.25, Color(0.6, 0.95, 1.0), Vector3(-2.5 + i * 1.1, 0.4 + (i % 2) * 1.2, -2.5), Vector3.ONE, 2.5, false)
				pieces.append(s)
			pieces.reverse()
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
		elif not burning:
			var broken := Kit.box(view, Vector3(0.8, 0.5, 0.1), Color(0.5, 0.35, 0.2), Vector3(hx, 1.2, hz + 0.7))
			pieces.append(broken)


func _dumbbell() -> void:
	var d := Node3D.new()
	d.position = Vector3(1.6, 0.4, 1.6)
	view.add_child(d)
	Kit.cylinder(d, 0.08, 0.08, 1.6, Color(0.7, 0.7, 0.75), Vector3.ZERO).rotation.z = PI / 2
	for sx in [-0.8, 0.8]:
		Kit.cylinder(d, 0.35, 0.35, 0.3, Color(0.25, 0.25, 0.3), Vector3(sx, 0, 0)).rotation.z = PI / 2
	target = d


func _dragon(final: bool) -> Node3D:
	var dragon := Dragon3D.new()
	dragon.position = Vector3(1.8, 1.3, -8.0)
	dragon.scale = Vector3.ONE * 2.6
	view.add_child(dragon)
	dragon.facing = 1.0
	dragon.rotation.y = -2.25
	dragon.mouth_open = 0.8
	dragon.angry = 0.3
	dragon.wings_up = true
	dragon.head_target = Vector3(1.9, 3.0, 0.3)
	if final:
		dragon.blue_spikes = true
		dragon.chest_glow = true
	return dragon


func _demon() -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(1.8, 0, -1.5)
	n.scale = Vector3.ONE * 1.6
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


func _process(delta: float) -> void:
	_t += delta
	if _tapping and target and BOOK[chapter].scene == "training":
		target.position.y = 0.4 + float(_taps) / float(_need) * 1.6
