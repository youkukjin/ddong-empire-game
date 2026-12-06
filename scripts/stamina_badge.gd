extends Control
## 스테미나 표시: 번개 그림 + "25/30" + 다음 회복까지 시간. 처음 화면·무대 고르기에 붙여요.
## 번개는 글자가 아니라 직접 그려요 (글꼴에 없는 기호 문제 없음).

const Cute := preload("res://scripts/art/cute.gd")
## stamina.gd 도 이 파일을 불러 와서 서로 preload 하면 순환이라, 이 쪽은 실행 중에 불러요.
var Stamina = load("res://scripts/stamina.gd")

var _count: Label
var _next: Label


static func mmss(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]


## 번개 그림 (노란 면 + 갈색 테두리)
class Bolt extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array([
			Vector2(0.60 * w, 0.0), Vector2(0.08 * w, 0.56 * h), Vector2(0.44 * w, 0.56 * h),
			Vector2(0.30 * w, h), Vector2(0.95 * w, 0.38 * h), Vector2(0.56 * w, 0.38 * h)])
		draw_colored_polygon(pts, Color(1, 0.85, 0.15))
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, Cute.COCOA, 4.0, true)
		draw_line(Vector2(0.52 * w, 0.08 * h), Vector2(0.24 * w, 0.5 * h), Color(1, 1, 0.8), 3.0)


static func make(pos: Vector2) -> Control:
	var b: Control = load("res://scripts/stamina_badge.gd").new()
	b.name = "StaminaBadge"
	b.position = pos
	return b


func _ready() -> void:
	size = Vector2(230, 74)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Panel.new()
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.97, 0.88, 0.95), 30, Cute.COCOA, 4))
	add_child(bg)
	var bolt := Bolt.new()
	bolt.position = Vector2(10, 11)
	bolt.size = Vector2(36, 52)
	bolt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bolt)
	_count = Label.new()
	_count.position = Vector2(54, 3)
	_count.size = Vector2(170, 38)
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Cute.style_label(_count, Cute.fs(30), Cute.COCOA)
	add_child(_count)
	_next = Label.new()
	_next.position = Vector2(54, 40)
	_next.size = Vector2(170, 24)
	_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Cute.style_label(_next, Cute.fs(20), Color(0.5, 0.35, 0.25))
	add_child(_next)
	visible = Stamina.enabled()
	_update()
	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.timeout.connect(_update)
	add_child(t)


func _update() -> void:
	visible = Stamina.enabled()
	var cur: int = Stamina.current()
	_count.text = "%d/%d" % [cur, Stamina.max_amount()]
	var s: int = Stamina.seconds_to_next()
	_next.text = "가득 찼어요" if s == 0 else "+1까지 " + mmss(s)
	_count.add_theme_color_override("font_color", Color(0.85, 0.15, 0.12) if cur < Stamina.cost() else Cute.COCOA)
