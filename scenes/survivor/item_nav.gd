extends Control
## 떨어진 아이템 길잡이: 화면 밖 아이템 쪽 가장자리에 화살표를 보여 줘요.
## (2026-11-29 사용자: "떨어진 아이템 네비게이션 보여줘")

const LOOK := {
	"heal": ["생명", Color(1.0, 0.4, 0.45)],
	"magnet": ["자석", Color(0.45, 0.7, 1.0)],
	"bread": ["빵", Color(0.85, 0.6, 0.3)],
	"rocket": ["로켓", Color(0.65, 0.9, 0.35)],
	"bean": ["콩", Color(0.55, 0.85, 0.3)],
}
const EDGE := Rect2(80, 170, 560, 800)    # 화살표가 놓이는 테두리 (위 체력·시간, 아래 피해 글자 피해서)
const SCREEN := Rect2(0, 0, 720, 1280)

var stage: Node = null
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SCREEN.size


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if stage == null or stage.rules == null:
		return
	var center := EDGE.get_center()
	var font := get_theme_default_font()
	var bob := sin(_t * 6.0) * 5.0
	for it in stage.rules.items:
		var look: Array = LOOK.get(String(it.kind), ["?", Color.WHITE])
		var p: Vector2 = stage.world_to_screen(it.pos)
		if SCREEN.grow(-20).has_point(p):
			continue    # 화면 안에 보이면 화살표는 필요 없어요
		var d := (p - center)
		if d.length() < 1.0:
			continue
		var dir := d.normalized()
		var k := minf(absf((EDGE.size.x * 0.5) / dir.x) if dir.x != 0.0 else INF, absf((EDGE.size.y * 0.5) / dir.y) if dir.y != 0.0 else INF)
		var at := center + dir * k - dir * absf(bob)    # 콩콩 뛰며 눈에 띄게
		var col: Color = look[1]
		# 화살표 끝 (아이템 쪽)
		var tip := at + dir * 62.0
		var side := dir.orthogonal() * 22.0
		var tri := PackedVector2Array([tip, at + dir * 26.0 + side, at + dir * 26.0 - side])
		draw_colored_polygon(tri, Color(0.3, 0.13, 0.2))
		var tri2 := PackedVector2Array([tip - dir * 7.0, at + dir * 29.0 + side * 0.7, at + dir * 29.0 - side * 0.7])
		draw_colored_polygon(tri2, col)
		# 동그란 이름표
		draw_circle(at, 38.0, Color(0.3, 0.13, 0.2))
		draw_circle(at, 33.0, col)
		var word: String = look[0]
		var fs := 28 if word.length() <= 1 else 22
		var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(font, at + Vector2(-w * 0.5, fs * 0.35), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.3, 0.13, 0.2))
		draw_string(font, at + Vector2(-w * 0.5, fs * 0.35), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 0.95))
