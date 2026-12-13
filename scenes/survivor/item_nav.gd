extends Control
## 떨어진 아이템 길잡이: 화면 밖 아이템 쪽 가장자리에 귀여운 말풍선 핀이 떠요.
## (2026-11-29 사용자: "떨어진 아이템 네비게이션 보여줘", "네비 ui도 바꿔 귀엽게")

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const LOOK := {
	"heal": Color(1.0, 0.55, 0.62),
	"magnet": Color(0.5, 0.75, 1.0),
	"bread": Color(1.0, 0.78, 0.45),
	"rocket": Color(0.62, 0.88, 0.5),
	"atkbean": Color(1.0, 0.5, 0.4),
	"defbean": Color(0.45, 0.7, 1.0),
	"boss": Color(0.72, 0.35, 0.9),
}
const EDGE := Rect2(80, 175, 560, 790)    # 핀이 놓이는 테두리 (위 체력·시간, 아래 피해 글자 피해서)
const SCREEN := Rect2(0, 0, 720, 1280)
const R := 34.0
const OUT := Color(0.43, 0.26, 0.17)

var stage: Node = null
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ScreenMode.view_size(get_tree())


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if stage == null or stage.rules == null:
		return
	# 긴 폰·태블릿: 늘어난 화면만큼 테두리도 넓혀요 (위는 체력·시간 카드 아래 그대로)
	var ex := ScreenMode.extra(get_tree())
	var edge := Rect2(EDGE.position + Vector2(0, ScreenMode.safe_insets(get_tree()).x), EDGE.size + ex)
	var screen := Rect2(Vector2.ZERO, ScreenMode.view_size(get_tree()))
	var center := edge.get_center()
	var i := 0
	# 화면 밖 보스도 핀으로 알려줘요 (2026-11-30 테스터: "바위 똥 골렘이 안보여")
	var targets: Array = []
	for e in stage.rules.enemies:
		if e.boss:
			targets.append({"pos": e.pos, "kind": "boss"})
	targets.append_array(stage.rules.items)
	for it in targets:
		i += 1
		var p: Vector2 = stage.world_to_screen(it.pos)
		if screen.grow(-20).has_point(p):
			continue    # 화면 안에 보이면 핀은 필요 없어요
		# 방향은 캐릭터 기준 3D 방향을 화면에 그대로 옮겨요 (카메라 뒤·가까운 곳에서 화면 좌표가 뒤집히는 버그 방지)
		var hero_p: Vector2 = stage.world_to_screen(stage.rules.hero)
		var dir := (p - hero_p).normalized() if (p - hero_p).length() > 0.5 else Vector2.UP
		if stage.view3d != null and stage.view3d.camera != null:
			var dw: Vector2 = (it.pos - stage.rules.hero).normalized()
			var a0: Vector2 = stage.world_to_screen(stage.rules.hero)
			var a1: Vector2 = stage.world_to_screen(stage.rules.hero + dw * 80.0)
			if (a1 - a0).length() > 0.5:
				dir = (a1 - a0).normalized()
		var k := minf(absf((edge.size.x * 0.5) / dir.x) if dir.x != 0.0 else INF, absf((edge.size.y * 0.5) / dir.y) if dir.y != 0.0 else INF)
		var bob := absf(sin(_t * 5.0 + i)) * 7.0
		var at := center + dir * (k - bob)
		var col: Color = LOOK.get(String(it.kind), Color.WHITE)
		if it.has("rid"):
			col = Runes.color_of(String(it.rid))    # 룬은 등급 색 핀
		elif it.has("oid"):
			col = Rules.OUTFIT_GRADES[Rules.outfit_grade(String(it.oid))].color    # 옷도 등급 색 핀
		_pin(at, dir, col)
		_icon(String(it.kind), at, col)


## 말풍선 핀: 흰 테두리 동그라미 + 아이템 쪽으로 뾰족한 꼬리
func _pin(at: Vector2, dir: Vector2, col: Color) -> void:
	var side := dir.orthogonal()
	var tail := PackedVector2Array([at + dir * (R + 22.0), at + dir * (R * 0.4) + side * (R * 0.62), at + dir * (R * 0.4) - side * (R * 0.62)])
	draw_circle(at + Vector2(0, 5), R + 5.0, Color(0.3, 0.12, 0.18, 0.25))    # 그림자
	var tail_o := PackedVector2Array([at + dir * (R + 30.0), at + dir * (R * 0.3) + side * (R * 0.8), at + dir * (R * 0.3) - side * (R * 0.8)])
	draw_colored_polygon(tail_o, OUT)
	draw_circle(at, R + 5.0, OUT)
	draw_colored_polygon(tail, Color.WHITE)
	draw_circle(at, R + 2.0, Color.WHITE)
	draw_circle(at, R - 3.0, col)
	draw_circle(at + Vector2(-R * 0.35, -R * 0.4), R * 0.18, Color(1, 1, 1, 0.7))    # 반짝


## 아이템마다 작은 그림
func _icon(kind: String, c: Vector2, col: Color) -> void:
	match kind:
		"heal":
			Cute.heart(self, c + Vector2(0, -2), 15.0, Color(0.92, 0.2, 0.3))
		"magnet":
			draw_arc(c + Vector2(0, 2), 12.0, PI * 0.0, PI, 16, Color(0.9, 0.2, 0.25), 8.0, true)
			draw_rect(Rect2(c + Vector2(-16, -10), Vector2(8, 12)), Color(0.9, 0.2, 0.25))
			draw_rect(Rect2(c + Vector2(8, -10), Vector2(8, 12)), Color(0.9, 0.2, 0.25))
			draw_rect(Rect2(c + Vector2(-16, -16), Vector2(8, 7)), Color(0.95, 0.95, 0.95))
			draw_rect(Rect2(c + Vector2(8, -16), Vector2(8, 7)), Color(0.95, 0.95, 0.95))
		"bread":
			draw_circle(c + Vector2(0, -3), 15.0, Color(0.8, 0.5, 0.22))
			draw_rect(Rect2(c + Vector2(-15, -3), Vector2(30, 14)), Color(0.8, 0.5, 0.22))
			draw_circle(c + Vector2(-5, -6), 3.5, Color(0.45, 0.6, 0.25))    # 곰팡이 점
			draw_circle(c + Vector2(6, 2), 3.0, Color(0.45, 0.6, 0.25))
		"atkbean", "defbean":
			draw_set_transform(c, -0.4, Vector2(1.0, 0.72))
			draw_circle(Vector2.ZERO, 16.0, Color(0.95, 0.3, 0.25) if kind == "atkbean" else Color(0.3, 0.6, 1.0))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			Cute.eye(self, c + Vector2(-5, -2), 3.5)
			Cute.eye(self, c + Vector2(5, -2), 3.5)
		"rocket":
			Cute.cloud(self, c + Vector2(0, 0), 15.0, Color(0.45, 0.72, 0.3))
			Cute.eye(self, c + Vector2(-5, 1), 3.2)
			Cute.eye(self, c + Vector2(5, 1), 3.2)
		"boss":    # 화난 똥 얼굴
			Cute.eye(self, c + Vector2(-7, 2), 4.5)
			Cute.eye(self, c + Vector2(7, 2), 4.5)
			draw_line(c + Vector2(-13, -9), c + Vector2(-3, -4), Color(0.25, 0.08, 0.2), 4.0, true)
			draw_line(c + Vector2(13, -9), c + Vector2(3, -4), Color(0.25, 0.08, 0.2), 4.0, true)
		"rune", "outfit":    # 반짝 수정 마름모 (옷 상자도 같은 표시)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -17), c + Vector2(12, 0), c + Vector2(0, 17), c + Vector2(-12, 0)]), Color(1, 1, 1))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(8, 0), c + Vector2(0, 12), c + Vector2(-8, 0)]), col.darkened(0.15))
		_:
			draw_circle(c, 8.0, Color.WHITE)
