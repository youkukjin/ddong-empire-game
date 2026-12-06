extends Node
## PC(구글 Play 게임즈 on PC·윈도우) 지원 (2026-12-06).
## - 창이 가로로 넓으면 세로 화면을 가운데에 통째로 보여줘요 (양옆은 어두운 갈색 바탕).
## - 키보드: Esc/P = 멈춤·계속, Space/E = 각성. (이동 WASD·방향키, 카드 1~3·W/S·Enter·R은 서바이버 화면에 있어요)
## - 마우스 클릭은 emulate_touch_from_mouse + 플레이 게임즈의 입력 호환 모드로 터치처럼 들어와요.

const SIDE_COLOR := Color(0.13, 0.08, 0.05)
const WIDE_RATIO := 0.85    # 창 가로/세로가 이보다 크면 양옆을 비워 두고 가운데에 맞춰요


## 한 번만 달아요 (ScreenMode가 부름)
static func install(tree: SceneTree) -> void:
	var root := tree.root
	if root.has_node("PcSupport"):
		return
	var n: Node = load("res://scripts/pc_support.gd").new()
	n.name = "PcSupport"
	root.add_child.call_deferred(n)


## 창 비율에 따라 세로 화면을 늘릴지(expand) 가운데에 맞출지(keep) 정해요
static func wide_window(tree: SceneTree) -> bool:
	var s := Vector2(tree.root.size)
	return s.y > 0.0 and s.x / s.y > WIDE_RATIO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(SIDE_COLOR)
	get_tree().root.size_changed.connect(_on_resized)
	_on_resized()


func _on_resized() -> void:
	var root := get_tree().root
	if root.content_scale_size.y > root.content_scale_size.x:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP if wide_window(get_tree()) else Window.CONTENT_SCALE_ASPECT_EXPAND


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	match event.keycode:
		KEY_ESCAPE, KEY_P:
			if scene.has_method("toggle_pause") and scene.get("phase") == 1 and scene.get("rules") != null:
				scene.toggle_pause()
				get_viewport().set_input_as_handled()
		KEY_SPACE, KEY_E:
			var b = scene.get("god_button")
			if b is Button and is_instance_valid(b) and b.visible and not b.disabled and not get_tree().paused:
				b.pressed.emit()
				get_viewport().set_input_as_handled()
