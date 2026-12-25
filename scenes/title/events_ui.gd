extends Control
## 이벤트 창 (2026-12-25 둘째 의견). 위에는 3D 선물 상자, 아래에는 열린 이벤트 목록.
## 이벤트마다 감사 글과 똥전 수, '보상 받기' 단추 (한 번만). 받으면 상자가 뻥 열려요.
##   EventsUI.open(parent, on_close)  # 처음 화면에서 열어요

const Events := preload("res://scripts/events.gd")
const Cute := preload("res://scripts/art/cute.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const PANEL := Rect2(24, 80, 672, 1120)

var on_close := Callable()
var stage: GiftStage
var list_box: VBoxContainer
var gain_label: Label
var _buttons := {}    # 이벤트 번호 -> 단추


static func open(parent: Node, close_cb := Callable()) -> Control:
	var ui := new()
	ui.name = "Events"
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

	var head := Label.new()
	head.text = "이벤트"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.position = Vector2(0, 18)
	head.size = Vector2(PANEL.size.x, 60)
	Cute.style_label(head, 46, Cute.COCOA, Color.WHITE, 10)
	panel.add_child(head)

	var box := SubViewportContainer.new()
	box.name = "GiftView"
	box.stretch = true
	box.position = Vector2(186, 84)
	box.size = Vector2(300, 220)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	stage = GiftStage.new()
	vp.add_child(stage)

	var scroll := ScrollContainer.new()
	scroll.name = "List"
	scroll.position = Vector2(24, 316)
	scroll.size = Vector2(PANEL.size.x - 48, 690)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	list_box = VBoxContainer.new()
	list_box.custom_minimum_size.x = scroll.size.x
	list_box.add_theme_constant_override("separation", 14)
	scroll.add_child(list_box)

	gain_label = Label.new()
	gain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gain_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gain_label.size = Vector2(PANEL.size.x, 90)
	gain_label.position = Vector2(0, 200)
	gain_label.pivot_offset = gain_label.size * 0.5
	gain_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Cute.style_label(gain_label, 60, Color(1, 0.82, 0.2), Cute.COCOA, 16)
	gain_label.visible = false
	panel.add_child(gain_label)

	var close := Cute.close_button(240, 72)
	close.name = "Btn_닫기"
	close.position = Vector2((PANEL.size.x - 240) * 0.5, 1026)
	close.pressed.connect(close_ui)
	panel.add_child(close)
	_fill()
	Cute.touch_scroll(scroll)


func _fill() -> void:
	for c in list_box.get_children():
		c.queue_free()
	_buttons.clear()
	var open := Events.open_list()
	if open.is_empty():
		var l := Label.new()
		l.text = "지금은 열린 이벤트가 없어요.\n새 이벤트를 기다려 주세요!"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(list_box.custom_minimum_size.x, 200)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Cute.style_label(l, 30, Cute.COCOA.lightened(0.15))
		list_box.add_child(l)
	for e in open:
		list_box.add_child(_card(e))
	stage.build(Events.has_news())


func _card(e: Dictionary) -> Control:
	var id: String = e.id
	var got := Events.is_claimed(id)
	var card := PanelContainer.new()
	card.name = "Event_" + id
	card.custom_minimum_size = Vector2(list_box.custom_minimum_size.x, 190)
	var sb := Cute.round_box(Color(0.86, 0.94, 0.86) if got else Color(1, 1, 1), 26, Cute.COCOA.lightened(0.3), 3)
	sb.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	var t := Label.new()
	t.text = e.title
	Cute.style_label(t, 32, Cute.COCOA)
	col.add_child(t)
	var d := Label.new()
	d.text = e.text
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 340
	Cute.style_label(d, 24, Color(0.5, 0.35, 0.25))
	col.add_child(d)
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	var coin := Label.new()
	coin.text = "똥전 %d" % Events.coins(id)
	coin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(coin, 28, Color(0.75, 0.45, 0.05))
	side.add_child(coin)
	var b := Cute.button("받았어요" if got else "보상 받기", Vector2(190, 64), 28, Color(0.6, 0.7, 0.6) if got else Color(1, 0.62, 0.25))
	b.name = "Btn_보상받기_" + id
	b.disabled = got
	b.pressed.connect(func() -> void: _on_claim(id))
	side.add_child(b)
	_buttons[id] = b
	return card


func _on_claim(id: String) -> void:
	if stage.busy:
		return
	var n := Events.claim(id)
	if n <= 0:
		return
	var b: Button = _buttons.get(id)
	if b:
		b.text = "받았어요"
		b.disabled = true
	stage.play_open(func() -> void: _burst(n))


func _burst(n: int) -> void:
	Sound.play("coin", 1.0)
	gain_label.text = "+%d 똥전!" % n
	gain_label.visible = true
	gain_label.scale = Vector2(0.2, 0.2)
	gain_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(gain_label, "scale", Vector2(1.15, 1.15), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(gain_label, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(0.9)
	tw.tween_property(gain_label, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		gain_label.visible = false
		_fill())


## 처음 화면 단추 (작은 단추 줄)
static func make_button(on_press: Callable) -> Button:
	var b := Cute.button("이벤트", Vector2(148, 60), 24, Color(0.95, 0.45, 0.55))
	b.name = "Btn_이벤트"
	b.pressed.connect(on_press)
	return b


func close_ui() -> void:
	queue_free()
	if on_close.is_valid():
		on_close.call()


# ================================================================ 3D 선물 상자

class GiftStage extends Node3D:
	var gift: Node3D
	var lid: Node3D
	var busy := false
	var shaking := false
	var t := 0.0
	var _lid_vel := Vector3.ZERO
	var _lid_spin := 0.0
	var coins: Array = []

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
		cam.look_at_from_position(Vector3(0, 2.0, 4.8), Vector3(0, 0.95, 0), Vector3.UP)

	## wiggle: 받을 보상이 있으면 들썩들썩
	func build(wiggle: bool) -> void:
		if gift:
			gift.queue_free()
		for c in coins:
			c[0].queue_free()
		coins.clear()
		shaking = wiggle
		gift = Node3D.new()
		gift.rotation.y = -0.3
		add_child(gift)
		var body := Color(0.95, 0.4, 0.5)
		var ribbon := Color(1, 0.85, 0.3)
		Kit.shadow(gift, 1.0)
		Kit.box(gift, Vector3(1.3, 0.9, 1.3), body, Vector3(0, 0.45, 0))
		Kit.box(gift, Vector3(0.28, 0.92, 1.34), ribbon, Vector3(0, 0.45, 0))
		Kit.box(gift, Vector3(1.34, 0.92, 0.28), ribbon, Vector3(0, 0.45, 0))
		Kit.eye(gift, Vector3(-0.3, 0.55, 0.66), 0.1)
		Kit.eye(gift, Vector3(0.3, 0.55, 0.66), 0.1)
		Kit.blush(gift, Vector3(-0.48, 0.4, 0.62), 0.07)
		Kit.blush(gift, Vector3(0.48, 0.4, 0.62), 0.07)
		lid = Node3D.new()
		lid.position = Vector3(0, 0.95, 0)
		gift.add_child(lid)
		Kit.box(lid, Vector3(1.45, 0.24, 1.45), body.lightened(0.1), Vector3.ZERO)
		Kit.box(lid, Vector3(0.3, 0.26, 1.49), ribbon, Vector3.ZERO)
		Kit.box(lid, Vector3(1.49, 0.26, 0.3), ribbon, Vector3.ZERO)
		for s in [-1.0, 1.0]:    # 리본 매듭 두 고리
			var loop := Kit.torus(lid, 0.14, 0.3, ribbon, Vector3(s * 0.3, 0.32, 0), 0.15)
			loop.rotation.x = PI / 2
			loop.rotation.z = s * 0.5
		Kit.sphere(lid, 0.14, ribbon, Vector3(0, 0.26, 0))

	func play_open(done: Callable) -> void:
		busy = true
		Sound.play("gurgle")
		var tw := create_tween()
		for i in 3:
			tw.tween_property(gift, "rotation:z", 0.1 * (1.0 + i * 0.4), 0.07)
			tw.tween_property(gift, "rotation:z", -0.1 * (1.0 + i * 0.4), 0.1)
			tw.tween_property(gift, "rotation:z", 0.0, 0.07)
		tw.tween_callback(func() -> void:
			_pop()
			done.call())
		tw.tween_property(gift, "scale", Vector3(1.12, 0.85, 1.12), 0.1)
		tw.tween_property(gift, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	func _pop() -> void:
		Sound.play("power")
		_lid_vel = Vector3(1.4, 5.0, 0.5)
		_lid_spin = 8.0
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 18:
			var c := Node3D.new()
			c.position = Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.2, 0.2))
			gift.add_child(c)
			Kit.cylinder(c, 0.14, 0.14, 0.05, Color(1, 0.78, 0.15), Vector3.ZERO, 0.45).rotation.x = PI / 2
			var a := rng.randf_range(0, TAU)
			coins.append([c, Vector3(cos(a) * rng.randf_range(0.6, 1.8), rng.randf_range(3.0, 4.6), sin(a) * 0.3), rng.randf_range(4.0, 10.0)])
		shaking = false

	func _process(delta: float) -> void:
		t += delta
		if gift == null:
			return
		if shaking and not busy:
			gift.position.y = absf(sin(t * 3.0)) * 0.07
			lid.rotation.z = sin(t * 6.0) * 0.04
		if _lid_spin != 0.0:
			_lid_vel.y -= 12.0 * delta
			lid.position += _lid_vel * delta
			lid.rotation.z -= _lid_spin * delta
			if lid.position.y < -3.0:
				_lid_spin = 0.0
				lid.visible = false
				busy = false
		for c in coins:
			var node: Node3D = c[0]
			if not is_instance_valid(node):
				continue
			c[1].y -= 9.0 * delta
			node.position += c[1] * delta
			node.rotation.y += c[2] * delta
