extends Control
## 수집 화면 (2026-12-13 오빠 "죄다 넣어줘") [제안]: 도감·옷·부적·배지·스티커·모양을 한 곳에서 보고 진행률을 한눈에.
## 맨 위 탭으로 오가요. 새 수집 종류는 _sections()에 한 줄 + _build_xxx 함수만 더하면 돼요.
const Sound := preload("res://scripts/audio/sound.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Codex := preload("res://scripts/codex.gd")
const CodexModels := preload("res://scripts/view3d/codex_models.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const TITLE_SCENE := "res://scenes/title/title_screen.tscn"

static var last_tab := "codex"
var _tab := ""
var _body: Control
var _tab_buttons := {}


func _sections() -> Array:
	var out: Array = []
	if Codex.on():
		out.append({"id": "codex", "label": "도감", "got": Codex.found(), "total": Codex.total(), "build": _build_codex})
	return out


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)
	Sound.ensure()
	Cute.paper(self)
	var title := Label.new()
	title.text = "수집"
	title.position = Vector2(0, 14)
	title.size = Vector2(720, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 46, Color(0.85, 0.4, 0.15), Color.WHITE, 8)
	add_child(title)
	_body = Control.new()
	_body.name = "Body"
	add_child(_body)
	var back := Cute.button("뒤로", Vector2(300, 90), 32, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(210, 1170)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	add_child(back)
	var secs := _sections()
	var ids: Array = []
	for s in secs:
		ids.append(s.id)
	_open(last_tab if ids.has(last_tab) else (String(ids[0]) if not ids.is_empty() else ""))


func _open(id: String) -> void:
	_tab = id
	last_tab = id
	for c in _body.get_children():
		c.queue_free()
	var secs := _sections()
	var x := 14.0
	var w := (720.0 - 28.0 - 8.0 * (secs.size() - 1)) / maxf(secs.size(), 1.0)
	for s in secs:
		var on: bool = s.id == id
		var b := Cute.button("%s %d/%d" % [s.label, s.got, s.total], Vector2(w, 64), 24, Color(1, 0.62, 0.3) if on else Color(0.75, 0.68, 0.62))
		b.name = "Tab_" + String(s.id)
		b.position = Vector2(x, 84)
		b.size = Vector2(w, 64)
		if not on:
			var sid: String = s.id
			b.pressed.connect(func() -> void: Sound.play("click", 1.0, 0.0); _open(sid))
		_body.add_child(b)
		x += w + 8.0
	for s in secs:
		if s.id == id:
			s.build.call(_body)


# ------------------------------------------------------------------ 도감
func _build_codex(host: Control) -> void:
	var sub := Label.new()
	sub.name = "Sub"
	sub.text = "처음 만난 똥을 적어요. 새 칸마다 똥전을 조금 받아요!"
	sub.position = Vector2(0, 156)
	sub.size = Vector2(720, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 26, Color(0.45, 0.4, 0.55), Color.WHITE, 5)
	Cute.fit_width(sub, 690.0, 0.6)
	host.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.name = "RowScroll"
	scroll.position = Vector2(0, 204)
	scroll.size = Vector2(720, 950)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)
	var rows := Control.new()
	scroll.add_child(rows)
	var y := 4.0
	var group := ""
	for e in Codex.entries():
		if String(e.group) != group:
			group = String(e.group)
			var gl := Label.new()
			gl.text = group
			gl.position = Vector2(24, y)
			gl.size = Vector2(672, 40)
			Cute.style_label(gl, 30, Color(0.85, 0.4, 0.15), Color.WHITE, 6)
			rows.add_child(gl)
			y += 46.0
		var r := CodexRow.new()
		r.e = e
		r.position = Vector2(20, y)
		r.size = Vector2(680, 92)
		rows.add_child(r)
		y += 100.0
	rows.custom_minimum_size = Vector2(720, y + 8.0)
	Cute.touch_scroll(scroll)


class CodexRow extends Control:
	var e := {}

	func _ready() -> void:
		var st := Codex.state(String(e.id))
		var kind := String(e.kind)
		if String(e.type) == "final" and int(e.stage) >= 5:
			kind = "dragon"
		var v := CodexModels.make_view(kind, _color(), Vector2(88, 88), st > 0)
		v.position = Vector2(4, 2)
		add_child(v)

	func _color() -> Color:
		if String(e.type) == "minion":
			return {"warrior": Color(0.6, 0.4, 0.22), "runner": Color(0.75, 0.55, 0.25), "brute": Color(0.45, 0.3, 0.2),
				"archer": Color(0.5, 0.65, 0.3), "mortar": Color(0.7, 0.4, 0.35)}.get(String(e.kind), Color(0.6, 0.4, 0.22))
		if String(e.type) == "raid":
			return Color(0.5, 0.25, 0.6)
		var sb: Dictionary = Rules.STAGE_BOSSES[int(e.stage)]
		var c: Color = sb[String(e.kind)][2] if sb.has(String(e.kind)) else Color(0.42, 0.22, 0.5)
		return Color(0.4, 0.2, 0.5) if c.a < 0.5 else c

	func _draw() -> void:
		var st := Codex.state(String(e.id))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1) if st > 0 else Color(0.93, 0.91, 0.9)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.45, 0.85, 0.6) if st == 2 else Color(0.93, 0.85, 0.8)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := String(e.name) if st > 0 else "???"
		draw_string(FONT, Vector2(100, 38), Cute.t(nm), HORIZONTAL_ALIGNMENT_LEFT, 380, Cute.fit_size(FONT, nm, 32, 380, 20), Color(0.35, 0.22, 0.15) if st > 0 else Color(0.55, 0.52, 0.55))
		var hint := String(e.hint) if st > 0 else "아직 못 만났어요. 만나면 똥전 %d개!" % Codex.reward_of(String(e.type))
		draw_string(FONT, Vector2(100, 74), Cute.t(hint), HORIZONTAL_ALIGNMENT_LEFT, 560, Cute.fit_size(FONT, hint, 24, 560, 15), Color(0.5, 0.42, 0.38))
		var tag := "물리침" if st == 2 else ("만남" if st == 1 else "")
		if tag != "":
			draw_string(FONT, Vector2(500, 38), Cute.t(tag), HORIZONTAL_ALIGNMENT_RIGHT, 160, 26, Color(0.2, 0.55, 0.5) if st == 2 else Color(0.85, 0.55, 0.15))
