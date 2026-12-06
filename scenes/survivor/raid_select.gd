extends Control
## 혼자 하는 레이드 창 (2026-12-01 아드님 제안, 모두 [제안]).
## 돌연변이 똥드래곤과 혼자 한판. 비용을 내고 도전해서 제한 시간 안에 이기면 보상.
## 숫자는 전부 원격 설정 raid_* 이고, 이 창이 그 숫자를 그대로 보여 줘요 (확률은 없고 보상은 늘 같아요).

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Ads := preload("res://scripts/ads.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const Mutant3D := preload("res://scripts/view3d/mutant_3d.gd")
const Octo3D := preload("res://scripts/view3d/octo_3d.gd")
const ORDER := ["mutant", "octo"]    # 보스 고르기 순서 (새 보스는 Rules.RAID_BOSSES 와 여기에 더해요)
const HINT := {"mutant": "큰 동그라미 1개", "octo": "먹물 동그라미 5개"}
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const HERO_SCENE := "res://scenes/survivor/hero_select.tscn"

var _go: Button
var _note: Label
var _go_icon: Control
var _kind := "mutant"


func _spec() -> Dictionary:
	return Rules.RAID_BOSSES[_kind]


static func big_num(v: float) -> String:
	var t := str(roundi(v))
	var out := ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return t + out


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)
	Sound.ensure()
	add_child(RaidSky.new())
	var title := Label.new()
	title.text = "혼자 하는 레이드"
	title.position = Vector2(0, 22)
	title.size = Vector2(720, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 58, Color(0.45, 0.25, 0.75), Color.WHITE, 14)
	add_child(title)
	_kind = Rules.raid_pick if ORDER.has(Rules.raid_pick) else "mutant"
	var art := BossArt.new()
	art.kind = _kind
	art.position = Vector2(30, 100)
	art.size = Vector2(660, 290)
	add_child(art)
	_pick_buttons()
	_info_cards()
	_tip()
	_buttons()


static func boss_name(kind: String) -> String:
	return Remote.raid_name(kind, String(Rules.BOSS_NAMES[kind]))


## 보스 고르기: 그림 양옆 둥근 화살표 단추, 그림 아래 알약 라벨 (그림을 가리지 않게 틀 바깥쪽)
func _pick_buttons() -> void:
	var idx := ORDER.find(_kind)
	for side in [-1, 1]:
		var b := Cute.button("", Vector2(76, 96), 48, Color(0.62, 0.4, 0.9))
		b.name = "Btn_이전보스" if side < 0 else "Btn_다음보스"
		b.position = Vector2(40, 197) if side < 0 else Vector2(604, 197)
		b.pressed.connect(func() -> void:
			Rules.raid_pick = ORDER[(idx + side + ORDER.size()) % ORDER.size()]
			get_tree().reload_current_scene())
		add_child(b)
		var ic := Icon.new()
		ic.kind = "arrow_l" if side < 0 else "arrow_r"
		ic.position = Vector2(14, 20)
		ic.size = Vector2(48, 56)
		b.add_child(ic)
	var pill := Panel.new()
	pill.name = "BossPill"
	pill.add_theme_stylebox_override("panel", Cute.round_box(Color(0.58, 0.36, 0.88), 24, Color.WHITE, 4))
	pill.position = Vector2(150, 382)
	pill.size = Vector2(420, 52)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)
	var t := Label.new()
	t.text = "%d/%d  %s" % [idx + 1, ORDER.size(), boss_name(_kind)]
	t.size = pill.size
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(t, 30, Color.WHITE, Color(0.35, 0.2, 0.6), 6)
	var f: Font = t.get_theme_default_font()
	t.add_theme_font_size_override("font_size", Cute.fit_size(f, t.text, Cute.fs(30), 390))
	pill.add_child(t)


## 카드 한 줄: [아이콘, 작은 제목, 큰 값]
func _left_rows() -> Array:
	var spec := _spec()
	return [
		["heart", "보스 체력", big_num(Remote.num(spec.hp))],
		["warn", "큰 공격", String(HINT[_kind])],
		["skull", "%d초마다" % int(Remote.num(spec.interval)), "피해 %d" % int(Remote.num(spec.dmg))],
		["clock", "제한 시간", "%d분 %02d초" % [int(Remote.num("raid_time")) / 60, int(Remote.num("raid_time")) % 60]],
	]


func _right_rows() -> Array:
	var best := Save.raid_best(_kind)
	return [
		["ticket", "오늘 도전 횟수", "%d/%d 남음" % [_left_today(), int(Remote.num("raid_daily_limit"))]],
		["gift", "무료 기회", "하루 %d번, 그다음은 광고" % int(Remote.num("raid_free"))],
		["chest", "클리어 보상", "랜덤 %s 룬" % Runes.GRADES[int(Remote.num(_spec().grade))].name],
		["crown", "내 최고 기록", ("체력 %d%% 깎음" % int(best * 100.0)) if best > 0.0 else "아직 없어요"],
	]


func _info_cards() -> void:
	_card(Vector2(30, 450), "보스", _left_rows(), "Card_보스")
	_card(Vector2(368, 450), "도전", _right_rows(), "Card_도전")


func _card(pos: Vector2, head: String, rows: Array, nm: String) -> void:
	var card := Panel.new()
	card.name = nm
	var st := Cute.panel_style()
	st.set_corner_radius_all(34)
	st.shadow_size = 16
	st.shadow_offset = Vector2(0, 8)
	card.add_theme_stylebox_override("panel", st)
	card.position = pos
	card.size = Vector2(322, 470)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var h := Label.new()
	h.text = head
	h.position = Vector2(0, 8)
	h.size = Vector2(322, 44)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(h, 32, Color(0.5, 0.3, 0.8))
	card.add_child(h)
	var f: Font = h.get_theme_default_font()
	var y := 62.0
	for i in rows.size():
		var r: Array = rows[i]
		var ic := Icon.new()
		ic.kind = String(r[0])
		ic.position = Vector2(14, y + 12)
		ic.size = Vector2(58, 58)
		card.add_child(ic)
		var k := Label.new()
		k.text = String(r[1])
		k.position = Vector2(82, y + 2)
		k.size = Vector2(228, 32)
		Cute.style_label(k, 25, Cute.COCOA.lightened(0.25))
		card.add_child(k)
		var v := Label.new()
		v.text = String(r[2])
		v.position = Vector2(82, y + 32)
		v.size = Vector2(230, 44)
		v.clip_text = true
		Cute.style_label(v, 33, Cute.COCOA)
		v.add_theme_font_size_override("font_size", Cute.fit_size(f, v.text, Cute.fs(33), 226, 21))
		card.add_child(v)
		if i < rows.size() - 1:
			var line := ColorRect.new()
			line.color = Color(0.93, 0.85, 0.8)
			line.position = Vector2(20, y + 94)
			line.size = Vector2(282, 3)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(line)
		y += 100.0


func _left_today() -> int:
	return maxi(int(Remote.num("raid_daily_limit")) - Save.raid_tries_today(_kind), 0)


## 주황 팁 말풍선: 나갈 똥 + 피하는 법
func _tip() -> void:
	var hero_id := Save.survivor_hero()
	var hero_name := String(Rules.HEROES.get(hero_id, Rules.HEROES["kid"]).name)
	var bub := Panel.new()
	bub.name = "Tip"
	bub.add_theme_stylebox_override("panel", Cute.round_box(Color(1.0, 0.86, 0.6), 30, Color(0.95, 0.6, 0.3), 4))
	bub.position = Vector2(30, 936)
	bub.size = Vector2(660, 84)
	bub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bub)
	var tag := Panel.new()
	tag.add_theme_stylebox_override("panel", Cute.round_box(Color(0.95, 0.55, 0.25), 22, Color.WHITE, 3))
	tag.position = Vector2(16, 16)
	tag.size = Vector2(76, 52)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bub.add_child(tag)
	var tt := Label.new()
	tt.text = "팁"
	tt.size = tag.size
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(tt, 32, Color.WHITE, Color(0.7, 0.35, 0.1), 5)
	tag.add_child(tt)
	var msg := Label.new()
	msg.text = "동그라미가 뜨면 밖으로 피해요!\n나갈 똥: %s" % hero_name
	msg.position = Vector2(104, 4)
	msg.size = Vector2(540, 76)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(msg, 26, Color(0.5, 0.27, 0.1))
	bub.add_child(msg)


func _buttons() -> void:
	_go = Cute.button("무료로 도전하기", Vector2(660, 104), 44, Color(0.62, 0.4, 0.9))
	_go.name = "Btn_도전"
	_go.position = Vector2(30, 1034)
	_go.pressed.connect(_ask)
	add_child(_go)
	_go_icon = Icon.new()
	_go_icon.position = Vector2(34, 22)
	_go_icon.size = Vector2(70, 60)
	_go.add_child(_go_icon)
	var sp := Sparkles.new()
	sp.size = _go.custom_minimum_size
	_go.add_child(sp)
	_note = Label.new()
	_note.position = Vector2(30, 1140)
	_note.size = Vector2(660, 34)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(_note, 26, Color(0.85, 0.2, 0.3), Color.WHITE, 8)
	add_child(_note)
	var heroes := Cute.button("캐릭터 고르기", Vector2(320, 84), 32, Cute.MINT)
	heroes.name = "Btn_캐릭터"
	heroes.position = Vector2(30, 1180)
	heroes.pressed.connect(func() -> void: get_tree().change_scene_to_file(HERO_SCENE))
	add_child(heroes)
	var sw := Icon.new()
	sw.kind = "sword"
	sw.position = Vector2(18, 16)
	sw.size = Vector2(52, 52)
	heroes.add_child(sw)
	var back := Cute.button("뒤로", Vector2(320, 84), 32, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(370, 1180)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(SELECT_SCENE))
	add_child(back)
	_refresh()


## 도전할 수 있는지 (안 되면 이유 글)
func block_reason() -> String:
	if not Remote.on("raid"):
		return "지금은 레이드를 쉬어요"
	if int(Remote.num("raid_daily_limit")) <= 0:
		return "지금은 레이드를 쉬어요"
	if _left_today() <= 0:
		return "오늘 도전은 다 했어요. 내일 또 와요!"
	if _needs_ad() and not Ads.available():
		return "지금은 광고를 볼 수 없어요"
	return ""


## 이번 도전은 광고를 봐야 하는지 (오늘 무료 횟수를 다 썼으면)
func _needs_ad() -> bool:
	return Save.raid_tries_today(_kind) >= int(Remote.num("raid_free"))


func _refresh() -> void:
	var why := block_reason()
	_go.disabled = why != ""
	_go.text = "광고 보고 도전하기" if _needs_ad() else "무료로 도전하기"
	_go_icon.kind = "video" if _needs_ad() else "play"
	_go_icon.queue_redraw()
	_note.text = why


func _ask() -> void:
	if block_reason() != "":
		return
	var dim := ColorRect.new()
	dim.name = "Confirm"
	dim.color = Cute.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	Cute.input_shield.call_deferred(dim)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Cute.panel_style())
	box.position = Vector2(60, 400)
	box.size = Vector2(600, 440)
	dim.add_child(box)
	var t := Label.new()
	t.text = "광고를 보고\n도전할까요?" if _needs_ad() else "무료로\n도전할까요?"
	t.position = Vector2(20, 40)
	t.size = Vector2(560, 130)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(t, 42, Cute.COCOA)
	box.add_child(t)
	var sub := Label.new()
	sub.text = "이기면 %s 룬을 받아요\n지면 이 기회는 돌아오지 않아요" % Runes.GRADES[int(Remote.num(_spec().grade))].name
	sub.position = Vector2(20, 170)
	sub.size = Vector2(560, 100)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 28, Cute.COCOA.lightened(0.2))
	box.add_child(sub)
	var yes := Cute.button("도전!", Vector2(260, 90), 38, Color(0.62, 0.4, 0.9))
	yes.name = "Btn_확인"
	yes.position = Vector2(30, 300)
	yes.pressed.connect(_start)
	box.add_child(yes)
	var no := Cute.button("아니요", Vector2(260, 90), 38, Cute.CARAMEL)
	no.name = "Btn_아니요"
	no.position = Vector2(310, 300)
	no.pressed.connect(func() -> void: dim.queue_free())
	box.add_child(no)


func _start() -> void:
	if block_reason() != "":
		return
	if _needs_ad():
		if _busy:
			return
		_busy = true
		Ads.show_rewarded(self, "raid", func(ok: bool) -> void:
			_busy = false
			if ok:
				_go_fight()
			elif has_node("Confirm"):
				get_node("Confirm").queue_free())
		return
	_go_fight()


var _busy := false


func _go_fight() -> void:
	Rules.raid_pick = _kind
	Save.raid_begin(_kind)
	Rules.raid_mode = true
	get_tree().change_scene_to_file(SURVIVOR_SCENE)


## 보스 그림: 전투에 나오는 것과 같은 3D 모델 (scripts/view3d/mutant_3d.gd)
class BossArt extends Control:
	var kind := "mutant"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var back := Panel.new()
		back.add_theme_stylebox_override("panel", Cute.round_box(Color(0.93, 0.88, 1.0), 40, Color(0.7, 0.58, 0.95), 5))
		back.set_anchors_preset(Control.PRESET_FULL_RECT)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(back)
		var box := SubViewportContainer.new()
		box.stretch = true
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_4X
		box.add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.85, 0.8, 0.8)
		env.environment.ambient_light_energy = 0.6
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, -30, 0)
		vp.add_child(sun)
		var cam := Camera3D.new()
		cam.fov = 30.0
		vp.add_child(cam)
		if kind == "octo":
			cam.look_at_from_position(Vector3(0, 4.4, 7.0), Vector3(0, 1.3, 0), Vector3.UP)
		else:
			cam.look_at_from_position(Vector3(0, 3.8, 5.9), Vector3(0, 1.2, 0), Vector3.UP)
		var boss: Node3D = Octo3D.new() if kind == "octo" else Mutant3D.new()
		boss.rotation.y = 0.5
		vp.add_child(boss)


## 파란 하늘 바탕 + 구름 (레이드 창 전용)
class RaidSky extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var top := Color(0.55, 0.8, 1.0)
		var mid := Color(0.8, 0.92, 1.0)
		var bot := Color(0.93, 0.97, 1.0)
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.6), Vector2(0, h * 0.6)]), PackedColorArray([top, top, mid, mid]))
		draw_polygon(PackedVector2Array([Vector2(0, h * 0.6), Vector2(w, h * 0.6), Vector2(w, h), Vector2(0, h)]), PackedColorArray([mid, mid, bot, bot]))
		Cute.cloud(self, Vector2(w * 0.12, 70), 60, Color(1, 1, 1, 0.8))
		Cute.cloud(self, Vector2(w * 0.9, 120), 48, Color(1, 1, 1, 0.75))
		Cute.cloud(self, Vector2(w * 0.08, h - 270), 54, Color(1, 1, 1, 0.7))
		Cute.cloud(self, Vector2(w * 0.95, h - 180), 62, Color(1, 1, 1, 0.7))


## 큰 도전 단추 위의 반짝이 (껌뻑)
class Sparkles extends Control:
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		for i in 3:
			var ph := fmod(_t * 0.9 + i * 0.33, 1.0)
			var a := sin(ph * PI)
			var c := Vector2(size.x * [0.07, 0.93, 0.8][i], [26.0, 30.0, 78.0][i])
			Cute.sparkle(self, c, 8.0 + 14.0 * a, Color(1, 1, 0.9, a))


## 도형으로 직접 그린 아이콘 (글꼴에 없는 기호·이모지 대신)
class Icon extends Control:
	var kind := "heart"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var c := size * 0.5
		var u := s / 100.0    # 100 칸 안에 그려요
		var o := c - Vector2(50, 50) * u
		match kind:
			"heart":
				_badge(c, s, Color(1.0, 0.85, 0.88))
				Cute.heart(self, o + Vector2(50, 40) * u, 27 * u, Color(0.95, 0.25, 0.38))
			"warn":
				_badge(c, s, Color(1.0, 0.93, 0.7))
				var tri := PackedVector2Array([o + Vector2(50, 18) * u, o + Vector2(84, 76) * u, o + Vector2(16, 76) * u])
				draw_colored_polygon(tri, Color(1.0, 0.78, 0.15))
				var ol := tri.duplicate()
				ol.append(tri[0])
				draw_polyline(ol, Color(0.75, 0.4, 0.1), 6 * u, true)
				draw_rect(Rect2(o + Vector2(46, 38) * u, Vector2(8, 22) * u), Cute.COCOA)
				draw_circle(o + Vector2(50, 67) * u, 5 * u, Cute.COCOA)
			"skull":
				_badge(c, s, Color(0.9, 0.88, 0.95))
				draw_circle(o + Vector2(50, 43) * u, 26 * u, Color.WHITE)
				draw_rect(Rect2(o + Vector2(36, 55) * u, Vector2(28, 26) * u), Color.WHITE)
				draw_circle(o + Vector2(39, 45) * u, 8 * u, Color(0.3, 0.2, 0.4))
				draw_circle(o + Vector2(61, 45) * u, 8 * u, Color(0.3, 0.2, 0.4))
				draw_colored_polygon(PackedVector2Array([o + Vector2(50, 54) * u, o + Vector2(45, 63) * u, o + Vector2(55, 63) * u]), Color(0.3, 0.2, 0.4))
				for i in 3:
					draw_rect(Rect2(o + Vector2(41 + i * 8, 70) * u, Vector2(2.5, 11) * u), Color(0.3, 0.2, 0.4))
			"clock":
				_badge(c, s, Color(0.78, 0.92, 1.0))
				draw_circle(o + Vector2(50, 50) * u, 30 * u, Color(0.3, 0.55, 0.9))
				draw_circle(o + Vector2(50, 50) * u, 24 * u, Color.WHITE)
				draw_line(o + Vector2(50, 50) * u, o + Vector2(50, 33) * u, Cute.COCOA, 5 * u, true)
				draw_line(o + Vector2(50, 50) * u, o + Vector2(63, 58) * u, Cute.COCOA, 5 * u, true)
				draw_circle(o + Vector2(50, 50) * u, 4 * u, Color(0.9, 0.3, 0.3))
			"ticket":
				_badge(c, s, Color(0.86, 0.9, 1.0))
				draw_rect(Rect2(o + Vector2(18, 33) * u, Vector2(64, 34) * u), Color(0.62, 0.4, 0.9))
				draw_circle(o + Vector2(18, 50) * u, 7 * u, Color(0.86, 0.9, 1.0))
				draw_circle(o + Vector2(82, 50) * u, 7 * u, Color(0.86, 0.9, 1.0))
				Cute.star(self, o + Vector2(50, 50) * u, 11 * u, true)
			"gift":
				_badge(c, s, Color(0.85, 0.97, 0.9))
				draw_rect(Rect2(o + Vector2(24, 44) * u, Vector2(52, 34) * u), Cute.MINT)
				draw_rect(Rect2(o + Vector2(20, 34) * u, Vector2(60, 14) * u), Cute.MINT.darkened(0.12))
				draw_rect(Rect2(o + Vector2(46, 34) * u, Vector2(8, 44) * u), Color(1.0, 0.85, 0.35))
				draw_circle(o + Vector2(42, 29) * u, 8 * u, Color(1.0, 0.85, 0.35))
				draw_circle(o + Vector2(58, 29) * u, 8 * u, Color(1.0, 0.85, 0.35))
			"chest":
				_badge(c, s, Color(1.0, 0.93, 0.75))
				draw_rect(Rect2(o + Vector2(20, 48) * u, Vector2(60, 32) * u), Color(0.75, 0.45, 0.2))
				draw_circle(o + Vector2(50, 48) * u, 30 * u, Color(0.85, 0.55, 0.25))
				draw_rect(Rect2(o + Vector2(20, 48) * u, Vector2(60, 5) * u), Color(1.0, 0.82, 0.3))
				draw_rect(Rect2(o + Vector2(44, 46) * u, Vector2(12, 16) * u), Color(1.0, 0.82, 0.3))
				Cute.sparkle(self, o + Vector2(80, 24) * u, 11 * u)
			"crown":
				_badge(c, s, Color(1.0, 0.95, 0.7))
				var pts := PackedVector2Array([o + Vector2(20, 72) * u, o + Vector2(16, 34) * u, o + Vector2(36, 52) * u,
					o + Vector2(50, 26) * u, o + Vector2(64, 52) * u, o + Vector2(84, 34) * u, o + Vector2(80, 72) * u])
				draw_colored_polygon(pts, Color(1.0, 0.8, 0.2))
				draw_rect(Rect2(o + Vector2(20, 66) * u, Vector2(60, 10) * u), Color(0.95, 0.65, 0.15))
				draw_circle(o + Vector2(50, 54) * u, 5 * u, Color(0.95, 0.3, 0.4))
			"sword":
				draw_colored_polygon(PackedVector2Array([o + Vector2(80, 12) * u, o + Vector2(88, 20) * u, o + Vector2(36, 72) * u, o + Vector2(28, 64) * u]), Color.WHITE)
				draw_line(o + Vector2(24, 52) * u, o + Vector2(48, 76) * u, Color(1.0, 0.85, 0.3), 9 * u, true)
				draw_line(o + Vector2(32, 68) * u, o + Vector2(14, 86) * u, Cute.COCOA, 9 * u, true)
			"video":
				draw_rect(Rect2(o + Vector2(8, 28) * u, Vector2(54, 44) * u), Color.WHITE)
				draw_colored_polygon(PackedVector2Array([o + Vector2(64, 50) * u, o + Vector2(92, 30) * u, o + Vector2(92, 70) * u]), Color.WHITE)
				draw_colored_polygon(PackedVector2Array([o + Vector2(28, 38) * u, o + Vector2(28, 62) * u, o + Vector2(46, 50) * u]), Color(0.62, 0.4, 0.9))
			"arrow_l", "arrow_r":
				var d := -1.0 if kind == "arrow_l" else 1.0
				draw_colored_polygon(PackedVector2Array([o + Vector2(50 + d * 22, 50) * u, o + Vector2(50 - d * 14, 18) * u, o + Vector2(50 - d * 14, 82) * u]), Color.WHITE)
			"play":
				Cute.sparkle(self, c, s * 0.45, Color.WHITE)

	func _badge(c: Vector2, s: float, col: Color) -> void:
		draw_circle(c, s * 0.5, col)
		draw_arc(c, s * 0.5 - 1.5, 0, TAU, 40, col.darkened(0.15), 3.0, true)
