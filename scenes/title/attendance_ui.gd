extends Control
## 30일 출석 똥통 창 (2026-11-30 사용자: "출석체크 하루에 한번 똥통열면 똥전, 30일 출석").
## 위에는 30칸 출석판, 아래에는 3D 똥통. 오늘 똥통을 톡 누르면 덜컹덜컹 흔들리다 뚜껑이 뻥 날아가고
## 금빛 똥전이 솟아올라요. 7·14·21·30일째는 금색 큰 똥통이에요.
##   AttendanceUI.open(parent, on_close)  # 처음 화면에서 열어요

const Attendance := preload("res://scripts/attendance.gd")
const Cute := preload("res://scripts/art/cute.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const PANEL := Rect2(24, 80, 672, 1120)
const CELL := Vector2(116, 80)
const GAP := 10.0

var on_close := Callable()
var grid: DayGrid
var stage: BucketStage
var open_btn: Button
var sub_label: Label
var gain_label: Label
var result := {}    # 이번에 연 결과 {day, coins}


static func open(parent: Node, close_cb := Callable()) -> Control:
	var ui := new()
	ui.name = "Attendance"
	ui.on_close = close_cb
	parent.add_child(ui)
	return ui


func _ready() -> void:
	size = Vector2(720, 1280)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.05, 0.08, 0.6)
	shade.size = size
	add_child(shade)
	var panel := Panel.new()
	panel.position = PANEL.position
	panel.size = PANEL.size
	panel.add_theme_stylebox_override("panel", Cute.round_box(Cute.CREAM, 34, Cute.COCOA, 6))
	add_child(panel)
	var dots := Cute.Dots.new()
	dots.position = Vector2(8, 8)
	dots.size = PANEL.size - Vector2(16, 16)
	dots.clip_contents = true
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(dots)

	var head := Label.new()
	head.text = "30일 출석 똥통"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.position = Vector2(0, 18)
	head.size = Vector2(PANEL.size.x, 60)
	Cute.style_label(head, 46, Cute.COCOA, Color.WHITE, 10)
	panel.add_child(head)

	sub_label = Label.new()
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.position = Vector2(0, 84)
	sub_label.size = Vector2(PANEL.size.x, 40)
	Cute.style_label(sub_label, 27, Cute.COCOA.lightened(0.15))
	panel.add_child(sub_label)

	var hint := Label.new()
	hint.text = "빠진 날이 있어도 괜찮아요. 오는 날마다 한 칸씩!"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 122)
	hint.size = Vector2(PANEL.size.x, 30)
	Cute.style_label(hint, 20, Color(0.6, 0.45, 0.35))
	panel.add_child(hint)

	grid = DayGrid.new()
	grid.position = Vector2((PANEL.size.x - (CELL.x * 5 + GAP * 4)) * 0.5, 162)
	grid.size = Vector2(CELL.x * 5 + GAP * 4, CELL.y * 6 + GAP * 5)
	panel.add_child(grid)

	# 3D 똥통
	var view_size := Vector2(PANEL.size.x - 40, 300)
	var box := SubViewportContainer.new()
	box.name = "BucketView"
	box.stretch = true
	box.position = Vector2(20, 712)
	box.size = view_size
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	stage = BucketStage.new()
	vp.add_child(stage)
	box.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			_on_open())

	gain_label = Label.new()
	gain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gain_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gain_label.size = Vector2(PANEL.size.x, 90)
	gain_label.position = Vector2(0, 700)
	gain_label.pivot_offset = gain_label.size * 0.5
	gain_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Cute.style_label(gain_label, 64, Color(1, 0.82, 0.2), Cute.COCOA, 16)
	gain_label.visible = false
	panel.add_child(gain_label)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.position = Vector2(0, 1022)
	row.size = Vector2(PANEL.size.x, 80)
	panel.add_child(row)
	open_btn = Cute.button("똥통 열기!", Vector2(380, 80), 34, Color(1, 0.62, 0.25))
	open_btn.name = "Btn_똥통열기"
	open_btn.pressed.connect(_on_open)
	row.add_child(open_btn)
	var close := Cute.button("닫기", Vector2(180, 80), 30, Color(0.72, 0.66, 0.62))
	close.name = "Btn_닫기"
	close.pressed.connect(close_ui)
	row.add_child(close)
	_refresh()


func _refresh() -> void:
	var can := Attendance.can_claim()
	var n := Attendance.next_day()
	grid.claimed = Attendance.board_claimed()
	grid.today = n if can else 0
	grid.queue_redraw()
	stage.build(Attendance.is_milestone(n if can else maxi(1, grid.claimed)), not can)
	if can:
		var big := "  큰 똥통이에요!" if Attendance.is_milestone(n) else ""
		sub_label.text = "오늘은 %d일째 똥통%s" % [n, big]
		open_btn.text = "똥통 열기!"
		open_btn.disabled = false
	else:
		sub_label.text = "오늘 똥통은 열었어요. 내일 또 만나요!"
		open_btn.text = "내일 또 열어요"
		open_btn.disabled = true


func _on_open() -> void:
	if stage.busy or not Attendance.can_claim():
		return
	result = Attendance.claim()
	if result.is_empty():
		return
	open_btn.disabled = true
	open_btn.text = "열리는 중..."
	stage.play_open(func() -> void: _burst())


## 뚜껑이 날아간 순간: 똥전 글자가 뿅, 칸에 도장 쾅
func _burst() -> void:
	var n := int(result.day)
	Sound.play("coin", 1.0)
	if Attendance.is_milestone(n):
		Sound.play("win")
	gain_label.text = "+%d 똥전!" % int(result.coins)
	gain_label.visible = true
	gain_label.scale = Vector2(0.2, 0.2)
	gain_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(gain_label, "scale", Vector2(1.15, 1.15), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(gain_label, "scale", Vector2.ONE, 0.12)
	tw.tween_property(gain_label, "position:y", gain_label.position.y - 30.0, 1.2)
	for i in 4:
		get_tree().create_timer(0.12 * (i + 1)).timeout.connect(func() -> void: Sound.play("coin", 1.0 + 0.12 * (i + 1), -4.0))
	grid.claimed = n
	grid.today = 0
	grid.stamp_day = n
	grid.stamp_t = 0.0
	sub_label.text = "%d일째 출석 완료! 내일 또 만나요" % n
	open_btn.text = "내일 또 열어요"
	open_btn.disabled = true


## 처음 화면 오른쪽 위 출석 단추: 작은 3D 똥통 + "출석" + 오늘 안 열었으면 빨간 점
static func make_button(on_press: Callable) -> Control:
	var btn := Button.new()
	btn.name = "Btn_출석"
	btn.focus_mode = Control.FOCUS_NONE
	btn.size = Vector2(140, 170)
	btn.custom_minimum_size = btn.size
	var bg := Cute.round_box(Color(1, 0.97, 0.9, 0.92), 30, Cute.COCOA, 5)
	for st in ["normal", "hover", "focus"]:
		btn.add_theme_stylebox_override(st, bg)
	btn.add_theme_stylebox_override("pressed", Cute.round_box(Color(1, 0.9, 0.75, 0.95), 30, Cute.COCOA, 5))
	btn.pressed.connect(on_press)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.position = Vector2(5, 4)
	box.size = Vector2(130, 120)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var st3 := BucketStage.new()
	st3.name = "Mini"
	vp.add_child(st3)
	var lab := Label.new()
	lab.text = "출석"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.position = Vector2(0, 118)
	lab.size = Vector2(140, 44)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Cute.style_label(lab, 32, Cute.COCOA, Color.WHITE, 8)
	btn.add_child(lab)
	var dot := Badge.new()
	dot.name = "Badge"
	dot.position = Vector2(104, -10)
	dot.size = Vector2(46, 46)
	btn.add_child(dot)
	refresh_button(btn)
	return btn


static func refresh_button(btn: Control) -> void:
	var can := Attendance.can_claim()
	var n := Attendance.next_day()
	(btn.get_node("Badge") as Control).visible = can
	var mini: BucketStage = btn.find_child("Mini", true, false)
	mini.build(Attendance.is_milestone(n) and can, not can)


class Badge extends Control:
	var t := 0.0
	var font: Font

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font = load(Cute.FONT_PATH)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := 19.0 + 2.5 * absf(sin(t * 4.0))
		draw_circle(c + Vector2(0, 2), r, Color(0.5, 0.05, 0.1, 0.5))
		draw_circle(c, r, Color(0.95, 0.2, 0.25))
		draw_arc(c, r, 0, TAU, 32, Color.WHITE, 3.5, true)
		draw_string(font, c + Vector2(-20, 11), Cute.t("!"), HORIZONTAL_ALIGNMENT_CENTER, 40, 30, Color.WHITE)


func close_ui() -> void:
	queue_free()
	if on_close.is_valid():
		on_close.call()


# ================================================================ 30칸 출석판

class DayGrid extends Control:
	var claimed := 0     # 받은 칸 수
	var today := 0       # 오늘 열 칸 (0이면 없음)
	var stamp_day := 0   # 방금 찍은 도장 (커졌다 작아져요)
	var stamp_t := 1.0
	var t := 0.0
	var font: Font

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font = load(Cute.FONT_PATH)

	func _process(delta: float) -> void:
		t += delta
		stamp_t = minf(stamp_t + delta * 2.5, 1.0)
		queue_redraw()

	func _draw() -> void:
		for i in Attendance.DAYS:
			var n := i + 1
			var col := i % 5
			var row := i / 5
			var r := Rect2(Vector2(col * (CELL.x + GAP), row * (CELL.y + GAP)), CELL)
			_cell(r, n)

	func _cell(r: Rect2, n: int) -> void:
		var big := Attendance.is_milestone(n)
		var got := n <= claimed
		var now := n == today
		var bg := Color(1, 1, 1)
		if big:
			bg = Color(1, 0.9, 0.55)
		if got:
			bg = bg.lerp(Color(0.86, 0.94, 0.86), 0.6)
		var rr := r
		if now:
			var p := 1.0 + 0.04 * sin(t * 6.0)
			rr = Rect2(r.get_center() - r.size * p * 0.5, r.size * p)
		var sb := Cute.round_box(bg, 18, Color(1, 0.55, 0.2) if now else Cute.COCOA.lightened(0.45 if not big else 0.2), 5 if now else 3)
		sb.shadow_color = Color(0.4, 0.25, 0.15, 0.25)
		sb.shadow_size = 3
		sb.shadow_offset = Vector2(0, 3)
		draw_style_box(sb, rr)
		var ink := Cute.COCOA
		# 날짜
		draw_string(font, r.position + Vector2(10, 26), Cute.t("%d일" % n), HORIZONTAL_ALIGNMENT_LEFT, -1, Cute.fit_size(font, "%d일" % n, 23, r.size.x - 64.0, 15), ink.lightened(0.15))
		# 작은 그림: 큰 날은 금 똥통, 다른 날은 똥전 하나
		if got:
			pass
		elif big:
			_mini_bucket(r.position + Vector2(r.size.x - 28, 26), 15.0)
		else:
			_coin(r.position + Vector2(r.size.x - 24, 22), 11.0)
		# 똥전 수
		draw_string(font, r.position + Vector2(0, r.size.y - 14), Cute.t(str(Attendance.reward(n))), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28 if big else 26, Color(0.75, 0.45, 0.05) if big else ink)
		if got:
			var s := 1.0
			if n == stamp_day:
				s = 1.0 + 1.5 * (1.0 - stamp_t) * (1.0 - stamp_t)
			_stamp(r.position + Vector2(r.size.x - 22, 22), 18.0 * s, 1.0 if n != stamp_day else clampf(stamp_t * 3.0, 0.0, 1.0))
		if now:
			var a := 0.5 + 0.5 * sin(t * 5.0)
			Cute.sparkle(self, r.position + Vector2(8, 8), 9.0, Color(1, 0.9, 0.4, a))

	func _coin(c: Vector2, rad: float) -> void:
		draw_circle(c + Vector2(0, 2), rad, Color(0.7, 0.45, 0.05))
		draw_circle(c, rad, Color(1, 0.8, 0.2))
		draw_circle(c, rad * 0.62, Color(1, 0.88, 0.4))
		draw_circle(c + Vector2(-rad * 0.35, -rad * 0.35), rad * 0.22, Color(1, 1, 0.9))

	func _mini_bucket(c: Vector2, s: float) -> void:
		var pts := PackedVector2Array([c + Vector2(-s, -s * 0.6), c + Vector2(s, -s * 0.6), c + Vector2(s * 0.75, s * 0.8), c + Vector2(-s * 0.75, s * 0.8)])
		draw_colored_polygon(pts, Color(1, 0.75, 0.15))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Cute.COCOA, 2.5)
		draw_line(c + Vector2(-s * 0.9, -s * 0.1), c + Vector2(s * 0.9, -s * 0.1), Color(0.75, 0.45, 0.05), 3)
		draw_line(c + Vector2(-s * 0.8, s * 0.4), c + Vector2(s * 0.8, s * 0.4), Color(0.75, 0.45, 0.05), 3)
		# 뚜껑 위 작은 똥
		draw_circle(c + Vector2(0, -s * 0.8), s * 0.35, Color(0.56, 0.33, 0.15))
		draw_circle(c + Vector2(0, -s * 1.05), s * 0.22, Color(0.56, 0.33, 0.15))

	## 받은 칸: 오른쪽 아래 둥근 초록 도장 + 흰 체크 (칸 글자는 가리지 않아요)
	func _stamp(c: Vector2, rad: float, alpha: float) -> void:
		draw_circle(c + Vector2(0, 3), rad, Color(0.1, 0.35, 0.2, 0.35 * alpha))
		draw_circle(c, rad, Color(0.35, 0.78, 0.45, alpha))
		draw_arc(c, rad, 0, TAU, 32, Color(1, 1, 1, alpha), 3.0, true)
		var k := rad / 20.0
		draw_polyline(PackedVector2Array([c + Vector2(-9, 0) * k, c + Vector2(-2, 7) * k, c + Vector2(10, -7) * k]), Color(1, 1, 1, alpha), 5.0 * k, true)


# ================================================================ 3D 똥통

class BucketStage extends Node3D:
	var bucket: Node3D
	var lid: Node3D
	var buddy: Node3D       # 똥통 안에서 뿅 나오는 꼬마 똥
	var coins: Array = []   # [노드, 속도]
	var busy := false
	var opened := false
	var t := 0.0
	var _lid_vel := Vector3.ZERO
	var _lid_spin := 0.0
	var _glow: OmniLight3D

	func _ready() -> void:
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.85, 0.8, 0.75)
		env.environment.ambient_light_energy = 0.55
		add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, -25, 0)
		sun.light_energy = 1.1
		add_child(sun)
		var cam := Camera3D.new()
		cam.fov = 34.0
		add_child(cam)
		cam.look_at_from_position(Vector3(0, 2.0, 4.6), Vector3(0, 1.25, 0), Vector3.UP)

	## gold: 큰 날 금색 똥통, done: 오늘은 이미 열었어요 (뚜껑은 옆에, 꼬마 똥이 쿨쿨)
	func build(gold: bool, done: bool) -> void:
		if bucket:
			bucket.queue_free()
		for c in coins:
			c[0].queue_free()
		coins.clear()
		opened = done
		bucket = Node3D.new()
		add_child(bucket)
		var wood := Color(1, 0.76, 0.2) if gold else Color(0.66, 0.42, 0.22)
		var band := Color(0.95, 0.4, 0.35) if gold else Color(0.55, 0.58, 0.66)
		var glow := 0.25 if gold else 0.0
		Kit.shadow(bucket, 0.95)
		Kit.cylinder(bucket, 0.78, 0.62, 1.1, wood, Vector3(0, 0.55, 0), glow)
		# 나무 결: 가로 줄 두 개 (얇게)
		if not gold:
			Kit.torus(bucket, 0.66, 0.7, wood.darkened(0.3), Vector3(0, 0.56, 0), 0.0, false)
		Kit.torus(bucket, 0.62, 0.72, band, Vector3(0, 0.2, 0), 0.0).scale = Vector3(1, 1.4, 1)
		Kit.torus(bucket, 0.74, 0.84, band, Vector3(0, 0.92, 0), 0.0).scale = Vector3(1, 1.4, 1)
		# 귀여운 얼굴 (앞쪽)
		Kit.eye(bucket, Vector3(-0.24, 0.6, 0.7), 0.12)
		Kit.eye(bucket, Vector3(0.24, 0.6, 0.7), 0.12)
		Kit.blush(bucket, Vector3(-0.42, 0.45, 0.62), 0.08)
		Kit.blush(bucket, Vector3(0.42, 0.45, 0.62), 0.08)
		var mouth := Kit.torus(bucket, 0.06, 0.1, Kit.INK, Vector3(0, 0.38, 0.7), 0.0, false)
		mouth.rotation.x = PI / 2
		mouth.scale = Vector3(1, 1, 0.6)
		# 손잡이
		var handle := Kit.torus(bucket, 0.78, 0.86, band.darkened(0.2), Vector3(0, 1.0, 0), 0.0)
		handle.rotation.x = PI / 2
		handle.scale = Vector3(1, 0.6, 1)
		# 안쪽 (열렸을 때 보이는 어두운 바닥) + 빛
		Kit.cylinder(bucket, 0.7, 0.7, 0.02, Color(0.25, 0.14, 0.08), Vector3(0, 1.09, 0), 0.0, false)
		# 뚜껑: 위에 똥 손잡이
		lid = Node3D.new()
		lid.position = Vector3(0, 1.12, 0)
		bucket.add_child(lid)
		Kit.cylinder(lid, 0.78, 0.84, 0.16, wood.lightened(0.1), Vector3.ZERO, glow)
		Kit.torus(lid, 0.74, 0.86, band, Vector3(0, -0.02, 0), 0.0).scale = Vector3(1, 1.2, 1)
		var pc := Color(0.56, 0.33, 0.15)
		for p in [[0.12, 0.3, 0.55], [0.3, 0.22, 0.6], [0.45, 0.13, 0.7]]:
			Kit.sphere(lid, p[1], pc, Vector3(0, p[0], 0), Vector3(1, p[2] * 1.4, 1))
		Kit.spike(lid, 0.06, 0.16, pc, Vector3(0, 0.52, 0), Vector3(0.4, 1, 0))
		if gold:
			for i in 5:
				var a := TAU * i / 5.0
				Kit.spike(lid, 0.07, 0.22, Color(1, 0.85, 0.3), Vector3(sin(a) * 0.62, 0.06, cos(a) * 0.62), Vector3(sin(a) * 0.3, 1, cos(a) * 0.3)).material_override = Kit.mat(Color(1, 0.85, 0.3), 0.4)
		# 안에서 나오는 꼬마 똥 (처음엔 숨어 있어요)
		buddy = Node3D.new()
		buddy.position = Vector3(0, 0.6, 0)
		buddy.scale = Vector3.ONE * 0.9
		bucket.add_child(buddy)
		for p in [[0.0, 0.42, 0.62], [0.3, 0.32, 0.66], [0.53, 0.2, 0.72]]:
			Kit.sphere(buddy, p[1], pc, Vector3(0, p[0], 0), Vector3(1, p[2], 1))
		Kit.spike(buddy, 0.07, 0.18, pc, Vector3(0, 0.64, 0), Vector3(0.4, 1, 0))
		Kit.eye(buddy, Vector3(-0.13, 0.12, 0.36), 0.09)
		Kit.eye(buddy, Vector3(0.13, 0.12, 0.36), 0.09)
		Kit.blush(buddy, Vector3(-0.27, 0.02, 0.32), 0.06)
		Kit.blush(buddy, Vector3(0.27, 0.02, 0.32), 0.06)
		buddy.visible = false
		_glow = Kit.light(bucket, Vector3(0, 1.6, 0.6), Color(1, 0.85, 0.4), 0.0, 4.0)
		if done:
			# 이미 연 날: 뚜껑은 통 옆에 기대어 있고, 꼬마 똥이 통 위로 빼꼼
			lid.position = Vector3(1.15, 0.42, 0.2)
			lid.rotation = Vector3(0, 0, -1.2)
			buddy.visible = true
			buddy.position = Vector3(0, 1.05, 0)
		bucket.rotation.y = -0.25

	## 덜컹덜컹 → 뻥! 뚜껑이 날아가고 똥전이 솟아요. done 은 뻥 하는 순간 불려요.
	func play_open(done: Callable) -> void:
		busy = true
		Sound.play("gurgle")
		var tw := create_tween()
		for i in 3:
			var k := 1.0 + i * 0.5
			tw.tween_property(bucket, "rotation:z", 0.12 * k, 0.07)
			tw.parallel().tween_property(bucket, "scale", Vector3(1.05, 0.92, 1.05), 0.07)
			tw.tween_property(bucket, "rotation:z", -0.12 * k, 0.1)
			tw.tween_property(bucket, "rotation:z", 0.0, 0.07)
			tw.parallel().tween_property(bucket, "scale", Vector3.ONE, 0.07)
			tw.tween_interval(0.08)
		tw.tween_property(bucket, "scale", Vector3(1.15, 0.78, 1.15), 0.12)
		tw.tween_callback(func() -> void:
			_pop()
			done.call())
		tw.tween_property(bucket, "scale", Vector3(0.92, 1.12, 0.92), 0.08)
		tw.tween_property(bucket, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: busy = false)

	func _pop() -> void:
		opened = true
		Sound.play("toot", 1.3)
		Sound.play("power")
		_lid_vel = Vector3(1.6, 5.2, 0.6)
		_lid_spin = 9.0
		_glow.light_energy = 3.0
		create_tween().tween_property(_glow, "light_energy", 0.8, 1.2)
		# 꼬마 똥이 뿅
		buddy.visible = true
		buddy.position = Vector3(0, 0.6, 0)
		var tw := create_tween()
		tw.tween_property(buddy, "position:y", 1.45, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(buddy, "position:y", 1.05, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		# 똥전 분수
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 22:
			var c := Node3D.new()
			c.position = Vector3(rng.randf_range(-0.3, 0.3), 1.1, rng.randf_range(-0.2, 0.2))
			bucket.add_child(c)
			var disc := Kit.cylinder(c, 0.15, 0.15, 0.05, Color(1, 0.78, 0.15), Vector3.ZERO, 0.45)
			disc.rotation.x = PI / 2
			Kit.cylinder(c, 0.09, 0.09, 0.06, Color(1, 0.9, 0.45), Vector3.ZERO, 0.6, false).rotation.x = PI / 2
			var a := rng.randf_range(0, TAU)
			var v := Vector3(cos(a) * rng.randf_range(0.7, 2.0), rng.randf_range(3.2, 5.0), sin(a) * 0.3 + 0.15)
			coins.append([c, v, rng.randf_range(4.0, 10.0)])
		# 반짝이 별
		for i in 8:
			var s := Kit.sphere(bucket, 0.06, Color(1, 1, 0.8), Vector3(0, 1.2, 0), Vector3.ONE, 2.0, false)
			var a := TAU * i / 8.0
			var tw2 := create_tween()
			tw2.tween_property(s, "position", Vector3(cos(a) * 1.3, 1.4 + sin(a) * 0.9, 0.4), 0.45).set_ease(Tween.EASE_OUT)
			tw2.parallel().tween_property(s, "scale", Vector3.ONE * 0.1, 0.45)
			tw2.tween_callback(s.queue_free)

	func _process(delta: float) -> void:
		t += delta
		if bucket == null:
			return
		if not busy and not opened:
			# 열어 달라고 들썩들썩
			bucket.position.y = absf(sin(t * 3.0)) * 0.08
			lid.rotation.z = sin(t * 6.0) * 0.04
		if opened and buddy and buddy.visible and not busy:
			buddy.rotation.y = sin(t * 2.0) * 0.4
		if _lid_spin != 0.0:
			_lid_vel.y -= 12.0 * delta
			lid.position += _lid_vel * delta
			lid.rotation.z -= _lid_spin * delta
			lid.rotation.x += _lid_spin * 0.4 * delta
			if lid.position.y < -3.0:
				_lid_spin = 0.0
				lid.visible = false
		for c in coins:
			var node: Node3D = c[0]
			if not is_instance_valid(node):
				continue
			c[1].y -= 9.0 * delta
			node.position += c[1] * delta
			node.rotation.y += c[2] * delta
			if node.position.y < 0.1 and c[1].y < 0.0:
				c[1] = Vector3(c[1].x * 0.4, -c[1].y * 0.35, c[1].z * 0.4)
				node.position.y = 0.1
				if absf(c[1].y) < 0.6:
					c[1] = Vector3.ZERO
