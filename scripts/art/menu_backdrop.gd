extends Control
## 메뉴 화면 공통 배경 (2026-12-06 주인님 "배경 그래픽도 좀 신경쓰고"):
## 맑은 하늘 그라데이션, 해 번짐, 천천히 흐르는 구름 두 겹, 멀리·가까이 언덕 세 겹, 반짝이.
## 한 장짜리 _draw 라서 가볍고, 초당 30번만 다시 그려서 폰이 뜨거워지지 않아요.
## 장 고르기·캐릭터 고르기가 같이 써요: add_child(MenuBackdrop.new()) 한 줄이면 돼요.

const SKY_TOP := Color(0.55, 0.78, 0.98)
const SKY_MID := Color(0.82, 0.91, 1.0)
const SKY_LOW := Color(1.0, 0.93, 0.86)

var _t := 0.0
var _acc := 0.0
var _clouds: Array = []    # [x 0~1, y 0~1, 크기, 속도, 겹(0 멀리·1 가까이)]
var _sparks: Array = []    # [x, y, 위상, 크기]


func _init() -> void:
	name = "MenuBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 7:
		var near := i % 2
		_clouds.append([r.randf(), r.randf_range(0.04, 0.42), r.randf_range(0.7, 1.2) * (1.25 if near else 0.85), r.randf_range(0.004, 0.009) * (1.8 if near else 1.0), near])
	for i in 16:
		_sparks.append([r.randf(), r.randf_range(0.05, 0.6), r.randf() * TAU, r.randf_range(5.0, 11.0)])


func _process(delta: float) -> void:
	_t += delta
	_acc += delta
	if _acc >= 1.0 / 30.0:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var s := size
	# 하늘: 위는 파랑, 가운데 연한 하늘, 아래는 복숭아빛 (세 줄 그라데이션)
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.5), Vector2(0, s.y * 0.5)])
	draw_polygon(pts, PackedColorArray([SKY_TOP, SKY_TOP, SKY_MID, SKY_MID]))
	pts = PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(s.x, s.y * 0.5), Vector2(s.x, s.y), Vector2(0, s.y)])
	draw_polygon(pts, PackedColorArray([SKY_MID, SKY_MID, SKY_LOW, SKY_LOW]))
	# 해 번짐: 겹친 동그라미를 점점 흐리게
	var sun := Vector2(s.x * 0.82, s.y * 0.14)
	for i in 6:
		draw_circle(sun, 190.0 - i * 28.0, Color(1, 0.97, 0.8, 0.07 + i * 0.03))
	draw_circle(sun, 40.0, Color(1, 0.98, 0.85, 0.95))
	# 구름 (멀리 것은 흐리고 작게, 가까운 것은 또렷하고 크게)
	for c in _clouds:
		var x: float = fposmod(float(c[0]) + _t * float(c[3]), 1.25) - 0.15
		var col := Color(1, 1, 1, 0.55 if int(c[4]) == 0 else 0.9)
		_cloud(Vector2(x * s.x, float(c[1]) * s.y), 70.0 * float(c[2]), col)
	# 언덕 세 겹: 멀리(푸른 연두) → 가까이(진한 초록), 살짝 일렁여요
	_hill(s, 0.68, 0.045, 0.9, Color(0.66, 0.84, 0.74), 0.0)
	_hill(s, 0.76, 0.05, 1.3, Color(0.52, 0.78, 0.56), 1.7)
	_hill(s, 0.86, 0.055, 1.7, Color(0.42, 0.7, 0.46), 3.1)
	# 반짝이
	for p in _sparks:
		var a := 0.5 + 0.5 * sin(_t * 1.6 + float(p[2]))
		var c2 := Vector2(float(p[0]) * s.x, float(p[1]) * s.y + sin(_t * 0.6 + float(p[2])) * 8.0)
		var r := float(p[3]) * (0.6 + 0.5 * a)
		var col2 := Color(1, 1, 0.9, 0.25 + 0.55 * a)
		draw_line(c2 - Vector2(r, 0), c2 + Vector2(r, 0), col2, 2.0)
		draw_line(c2 - Vector2(0, r), c2 + Vector2(0, r), col2, 2.0)
		draw_circle(c2, r * 0.3, col2)


func _cloud(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r * 0.6, col)
	draw_circle(c + Vector2(-r * 0.7, r * 0.15), r * 0.45, col)
	draw_circle(c + Vector2(r * 0.75, r * 0.12), r * 0.5, col)
	draw_circle(c + Vector2(r * 0.2, -r * 0.3), r * 0.5, col)
	draw_rect(Rect2(c.x - r * 0.75, c.y + r * 0.1, r * 1.5, r * 0.45), col)


func _hill(s: Vector2, base: float, amp: float, freq: float, col: Color, ph: float) -> void:
	var pts := PackedVector2Array()
	var n := 24
	for i in n + 1:
		var u := float(i) / n
		var y := s.y * (base + amp * sin(u * TAU * 0.5 * freq + ph + _t * 0.15))
		pts.append(Vector2(u * s.x, y))
	pts.append(Vector2(s.x, s.y))
	pts.append(Vector2(0, s.y))
	draw_colored_polygon(pts, col)
