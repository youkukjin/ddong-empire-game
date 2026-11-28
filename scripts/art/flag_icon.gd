extends Control
## 나라 국기를 그림으로 그려요 (글꼴에 국기 그림 글자가 없어서 직접 그려요, 2026-11-28 사용자: "순위에 닉네임과 나라 국기").

const COUNTRIES := {
	"KR": "한국", "US": "미국", "JP": "일본", "CN": "중국",
	"VN": "베트남", "FR": "프랑스", "DE": "독일", "GB": "영국",
}

var code := "KR":
	set(v):
		code = v
		queue_redraw()


func _init(c := "KR") -> void:
	code = c
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var h := size.y
	var r := Rect2(Vector2.ZERO, size)
	match code:
		"KR":
			draw_rect(r, Color(1, 1, 1))
			var c := Vector2(w * 0.5, h * 0.5)
			var rad := h * 0.24
			draw_circle(c, rad, Color(0.0, 0.2, 0.6))
			# 위쪽 반은 빨강 (태극 무늬를 쉽게)
			var pts := PackedVector2Array()
			for i in 17:
				var a := PI + PI * i / 16.0
				pts.append(c + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(pts, Color(0.8, 0.05, 0.15))
			draw_circle(c + Vector2(-rad * 0.5, 0), rad * 0.5, Color(0.8, 0.05, 0.15))
			draw_circle(c + Vector2(rad * 0.5, 0), rad * 0.5, Color(0.0, 0.2, 0.6))
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var bc: Vector2 = c + Vector2(corner.x * w * 0.33, corner.y * h * 0.3)
				for k in 3:
					var off := Vector2(0, (k - 1) * h * 0.06)
					draw_line(bc + off - Vector2(w * 0.06, 0), bc + off + Vector2(w * 0.06, 0), Color(0, 0, 0), maxf(h * 0.035, 1.0))
		"US":
			for i in 7:
				draw_rect(Rect2(0, h * i / 6.5, w, h / 13.0), Color(0.75, 0.1, 0.15))
				draw_rect(Rect2(0, h * i / 6.5 + h / 13.0, w, h / 13.0), Color(1, 1, 1))
			draw_rect(Rect2(0, 0, w * 0.42, h * 0.54), Color(0.1, 0.15, 0.4))
			for y in 4:
				for x in 5:
					draw_circle(Vector2(w * (0.05 + x * 0.08), h * (0.08 + y * 0.13)), maxf(h * 0.025, 0.8), Color(1, 1, 1))
		"JP":
			draw_rect(r, Color(1, 1, 1))
			draw_circle(size * 0.5, h * 0.3, Color(0.75, 0.0, 0.15))
		"CN":
			draw_rect(r, Color(0.85, 0.1, 0.1))
			_star(Vector2(w * 0.17, h * 0.27), h * 0.17, Color(1, 0.85, 0.0))
			for p in [Vector2(0.33, 0.1), Vector2(0.4, 0.2), Vector2(0.4, 0.35), Vector2(0.33, 0.45)]:
				_star(Vector2(w * p.x, h * p.y), h * 0.055, Color(1, 0.85, 0.0))
		"VN":
			draw_rect(r, Color(0.85, 0.1, 0.1))
			_star(size * 0.5, h * 0.32, Color(1, 0.85, 0.0))
		"FR":
			draw_rect(Rect2(0, 0, w / 3.0, h), Color(0.0, 0.15, 0.55))
			draw_rect(Rect2(w / 3.0, 0, w / 3.0, h), Color(1, 1, 1))
			draw_rect(Rect2(w * 2.0 / 3.0, 0, w / 3.0, h), Color(0.9, 0.1, 0.2))
		"DE":
			draw_rect(Rect2(0, 0, w, h / 3.0), Color(0.05, 0.05, 0.05))
			draw_rect(Rect2(0, h / 3.0, w, h / 3.0), Color(0.85, 0.0, 0.0))
			draw_rect(Rect2(0, h * 2.0 / 3.0, w, h / 3.0), Color(1, 0.8, 0.0))
		"GB":
			draw_rect(r, Color(0.0, 0.15, 0.45))
			draw_line(Vector2.ZERO, size, Color(1, 1, 1), h * 0.2)
			draw_line(Vector2(0, h), Vector2(w, 0), Color(1, 1, 1), h * 0.2)
			draw_line(Vector2.ZERO, size, Color(0.8, 0.1, 0.15), h * 0.07)
			draw_line(Vector2(0, h), Vector2(w, 0), Color(0.8, 0.1, 0.15), h * 0.07)
			draw_rect(Rect2(w * 0.42, 0, w * 0.16, h), Color(1, 1, 1))
			draw_rect(Rect2(0, h * 0.36, w, h * 0.28), Color(1, 1, 1))
			draw_rect(Rect2(w * 0.455, 0, w * 0.09, h), Color(0.8, 0.1, 0.15))
			draw_rect(Rect2(0, h * 0.41, w, h * 0.18), Color(0.8, 0.1, 0.15))
	draw_rect(r, Color(0.1, 0.06, 0.05), false, maxf(h * 0.05, 1.5))


func _star(c: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + PI * i / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (rad if i % 2 == 0 else rad * 0.4))
	draw_colored_polygon(pts, col)
