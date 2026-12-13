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
const Daily := preload("res://scripts/daily_missions.gd")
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
	title.position = Vector2(0, 20)
	title.size = Vector2(720, 76)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 58, Cute.LILAC.darkened(0.25), Color.WHITE, 12)
	add_child(title)
	_kind = Rules.raid_pick if ORDER.has(Rules.raid_pick) else "mutant"
	var art := BossArt.new()
	art.kind = _kind
	art.position = Vector2(30, 100)
	art.size = Vector2(660, 280)
	add_child(art)
	_pick_buttons()
	_info_card()
	_buttons()


static func boss_name(kind: String) -> String:
	return Remote.raid_name(kind, String(Rules.BOSS_NAMES[kind]))


## 보스 고르기: 그림 양옆 둥근 < > 단추와 그림 아래 알약 이름표 (이름표가 그림을 가리지 않아요)
func _pick_buttons() -> void:
	var idx := ORDER.find(_kind)
	for side in [-1, 1]:
		var b := Cute.button("", Vector2(92, 100), 40, Color(0.62, 0.4, 0.9))
		b.name = "Btn_이전보스" if side < 0 else "Btn_다음보스"
		b.position = Vector2(34, 200) if side < 0 else Vector2(594, 200)
		b.size = Vector2(92, 100)
		b.pressed.connect(func() -> void:
			Rules.raid_pick = ORDER[(idx + side + ORDER.size()) % ORDER.size()]
			get_tree().reload_current_scene())
		b.add_child(_icon("arrow_l" if side < 0 else "arrow_r", Vector2(26, 22), 44))
		add_child(b)
	var pill := Panel.new()
	pill.add_theme_stylebox_override("panel", Cute.round_box(Color(0.42, 0.3, 0.7), 24))
	pill.position = Vector2(110, 386)
	pill.size = Vector2(500, 50)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)
	var dots := Label.new()
	dots.name = "BossPill"
	dots.text = "%d / %d   %s" % [idx + 1, ORDER.size(), boss_name(_kind)]
	dots.size = pill.size
	dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dots.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(dots, 28, Color.WHITE)
	dots.add_theme_font_size_override("font_size", Cute.fit_size(dots.get_theme_font("font"), dots.text, Cute.fs(28), 470))
	pill.add_child(dots)


func _icon(kind: String, pos: Vector2, px: float) -> RaidIcon:
	var ic := RaidIcon.new()
	ic.kind = kind
	ic.position = pos
	ic.size = Vector2(px, px)
	return ic


func _left_today() -> int:
	return maxi(int(Remote.num("raid_daily_limit")) - Save.raid_tries_today(_kind), 0)


## 왼쪽 칸(보스 정보)과 오른쪽 칸(도전·보상·기록) 두 칸 카드
func _info_card() -> void:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", Cute.round_box(Cute.CREAM, 34, Color(0.8, 0.62, 0.45), 4))
	card.position = Vector2(30, 446)
	card.size = Vector2(660, 396)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var secs := int(Remote.num("raid_time"))
	var best := Save.raid_best(_kind)
	var left := _left_today()
	var free := int(Remote.num("raid_free"))
	var used := Save.raid_tries_today(_kind)
	var best_txt := "아직 없어요"
	if best >= 1.0:
		best_txt = "클리어했어요!"
	elif best > 0.0:
		best_txt = "체력 %d%% 깎음" % int(best * 100.0)
	var lcol := _col(card, 14)
	var rcol := _col(card, 336)
	var rows_l := [
		["heart", "보스 체력", big_num(Remote.num(_spec().hp)), Color(0.8, 0.2, 0.25)],
		["warn", "큰 공격", String(HINT[_kind]), Cute.COCOA],
		["skull", "%d초마다" % int(Remote.num(_spec().interval)), "피해 %d" % int(Remote.num(_spec().dmg)), Color(0.8, 0.2, 0.25)],
		["clock", "제한 시간", "%d분 %02d초" % [secs / 60, secs % 60], Cute.COCOA],
	]
	var rows_r := [
		["ticket", "도전 횟수", "오늘 %d / %d 남음" % [left, int(Remote.num("raid_daily_limit"))], Color(0.5, 0.3, 0.8) if left > 0 else Color(0.8, 0.2, 0.25)],
		["gift", "무료 기회", ("하루 %d번" % free) if used < free else "오늘 무료는 썼어요", Cute.COCOA],
		["chest", "클리어 보상", "랜덤 %s 룬 1개" % Runes.GRADES[int(Remote.num(_spec().grade))].name, Cute.COCOA],
		["crown", "내 최고 기록", best_txt, Color(0.75, 0.5, 0.05) if best >= 1.0 else Cute.COCOA],
	]
	var y := 12.0
	for i in 4:
		_row(lcol, y, rows_l[i])
		_row(rcol, y, rows_r[i])
		y += 86.0


func _col(card: Control, x: float) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Cute.round_box(Color(0.99, 0.93, 0.84), 26))
	p.position = Vector2(x, 14)
	p.size = Vector2(310, 368)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(p)
	return p


func _row(col: Control, y: float, r: Array) -> void:
	col.add_child(_icon(String(r[0]), Vector2(12, y + 14), 54))
	var k := Label.new()
	k.text = String(r[1])
	k.position = Vector2(74, y + 4)
	k.size = Vector2(228, 30)
	Cute.style_label(k, 24, Cute.COCOA.lightened(0.25))
	col.add_child(k)
	var v := Label.new()
	v.text = String(r[2])
	v.position = Vector2(74, y + 32)
	v.size = Vector2(228, 44)
	Cute.style_label(v, 34, r[3])
	v.add_theme_font_size_override("font_size", Cute.fit_size(v.get_theme_font("font"), v.text, Cute.fs(34), 226, 20))
	col.add_child(v)


func _buttons() -> void:
	var tip := Panel.new()
	tip.add_theme_stylebox_override("panel", Cute.round_box(Color(1.0, 0.8, 0.58), 28, Color(0.9, 0.6, 0.35), 3))
	tip.position = Vector2(34, 858)
	tip.size = Vector2(652, 84)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tip)
	var tt := Label.new()
	tt.text = "팁: 룬 등급은 일정하지만, 종류는 무작위예요!\n지면 도전 기회는 소모되니 신중하게 도전하세요!"
	tt.size = tip.size
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(tt, 26, Color(0.45, 0.22, 0.1))
	tt.add_theme_font_size_override("font_size", Cute.fit_size(tt.get_theme_font("font"), "지면 도전 기회는 소모되니 신중하게 도전하세요!", Cute.fs(26), 620, 20))
	tip.add_child(tt)
	tip.add_child(Tail.new())
	_go = Cute.button("무료로 도전하기", Vector2(660, 116), 46, Color(0.62, 0.4, 0.9))
	_go.name = "Btn_도전"
	_go.position = Vector2(30, 954)
	_go.size = Vector2(660, 116)
	_go.pressed.connect(_ask)
	add_child(_go)
	_go_icon = _icon("video", Vector2(52, 32), 60)
	_go.add_child(_go_icon)
	_go.add_child(_sparkle(Vector2(30, 20), 14))
	_go.add_child(_sparkle(Vector2(622, 86), 12))
	_note = Label.new()
	_note.position = Vector2(30, 1076)
	_note.size = Vector2(660, 40)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	var heroes := Cute.button("캐릭터 고르기", Vector2(320, 92), 36, Cute.MINT)
	heroes.name = "Btn_캐릭터"
	heroes.position = Vector2(30, 1128)
	heroes.size = Vector2(320, 92)
	heroes.pressed.connect(func() -> void:
		Rules.from_raid = true
		get_tree().change_scene_to_file(HERO_SCENE))
	heroes.add_child(_icon("sword", Vector2(14, 16), 58))
	add_child(heroes)
	var back := Cute.button("뒤로", Vector2(320, 92), 36, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(370, 1128)
	back.size = Vector2(320, 92)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(SELECT_SCENE))
	add_child(back)
	_refresh()


func _sparkle(pos: Vector2, r: float) -> RaidIcon:
	var ic := _icon("sparkle", pos, r * 2.0)
	return ic


var _go_icon: Control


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
	_go_icon.visible = _needs_ad()
	_go_icon.position.x = 52.0
	if why != "":
		_note.text = why
		Cute.style_label(_note, 28, Color(0.85, 0.25, 0.3), Color.WHITE, 6)
	else:
		var hid := Save.survivor_hero()
		_note.text = "나갈 똥: %s" % String(Rules.HEROES.get(hid, Rules.HEROES["kid"]).name)
		Cute.style_label(_note, 28, Cute.LILAC.darkened(0.35), Color.WHITE, 6)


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
	sub.text = "이기면 %s 룬을 받아요" % Runes.GRADES[int(Remote.num(_spec().grade))].name
	sub.position = Vector2(20, 180)
	sub.size = Vector2(560, 50)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 30, Cute.COCOA.lightened(0.2))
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
	Daily.bump("raids")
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
			cam.look_at_from_position(Vector3(0, 3.7, 5.3), Vector3(0, 1.15, 0), Vector3.UP)
		var boss: Node3D = Octo3D.new() if kind == "octo" else Mutant3D.new()
		boss.rotation.y = 0.5
		vp.add_child(boss)


## 하늘색 바탕 + 구름
class RaidSky extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.74, 0.88, 1.0))
		draw_rect(Rect2(0, size.y * 0.5, size.x, size.y * 0.5), Color(0.8, 0.91, 1.0))
		Cute.cloud(self, Vector2(90, 120), 70.0)
		Cute.cloud(self, Vector2(size.x - 80, 60), 60.0)
		Cute.cloud(self, Vector2(size.x - 120, size.y - 80), 80.0)
		Cute.cloud(self, Vector2(80, size.y - 40), 60.0)


## 말풍선 꼬리 (팁 아래 가운데)
class Tail extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(300, 78)
		size = Vector2(52, 24)

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(52, 0), Vector2(26, 22)]), Color(1.0, 0.8, 0.58))


## 줄글 대신 쓰는 작은 그림 (글꼴에 없는 기호를 안 쓰려고 직접 그려요)
class RaidIcon extends Control:
	var kind := "heart"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _box(col: Color, r: Rect2, rad: int) -> void:
		draw_style_box(Cute.round_box(col, rad), r)

	func _draw() -> void:
		var s := size.x
		var c := size / 2.0
		var ink := Color(0.35, 0.2, 0.14)
		match kind:
			"heart":
				Cute.heart(self, c + Vector2(0, -s * 0.1), s * 0.44, Color(0.92, 0.2, 0.27))
			"warn":
				var tri := PackedVector2Array([Vector2(c.x, s * 0.06), Vector2(s * 0.97, s * 0.9), Vector2(s * 0.03, s * 0.9)])
				draw_colored_polygon(tri, Color(0.95, 0.28, 0.25))
				draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(1.0, 0.75, 0.7), s * 0.07)
				draw_rect(Rect2(c.x - s * 0.05, s * 0.34, s * 0.1, s * 0.27), Color.WHITE)
				draw_circle(Vector2(c.x, s * 0.73), s * 0.06, Color.WHITE)
			"skull":
				draw_circle(Vector2(c.x, s * 0.42), s * 0.4, Color(0.4, 0.4, 0.45))
				_box(Color(0.4, 0.4, 0.45), Rect2(s * 0.26, s * 0.6, s * 0.48, s * 0.34), 8)
				draw_circle(Vector2(c.x, s * 0.42), s * 0.36, Color(0.97, 0.97, 0.98))
				_box(Color(0.97, 0.97, 0.98), Rect2(s * 0.3, s * 0.62, s * 0.4, s * 0.28), 6)
				draw_circle(Vector2(s * 0.37, s * 0.45), s * 0.09, ink)
				draw_circle(Vector2(s * 0.63, s * 0.45), s * 0.09, ink)
				draw_colored_polygon(PackedVector2Array([Vector2(c.x, s * 0.55), Vector2(c.x - s * 0.04, s * 0.63), Vector2(c.x + s * 0.04, s * 0.63)]), ink)
				for i in 3:
					draw_line(Vector2(s * (0.4 + i * 0.1), s * 0.74), Vector2(s * (0.4 + i * 0.1), s * 0.88), Color(0.6, 0.6, 0.65), 2.0)
			"clock":
				draw_circle(c, s * 0.46, Color(0.95, 0.7, 0.2))
				draw_circle(c, s * 0.36, Color(1.0, 0.98, 0.92))
				draw_line(c, c + Vector2(0, -s * 0.24), ink, s * 0.07, true)
				draw_line(c, c + Vector2(s * 0.17, s * 0.06), ink, s * 0.07, true)
				draw_circle(c, s * 0.05, ink)
			"chest":
				_box(Color(0.62, 0.38, 0.2), Rect2(s * 0.08, s * 0.4, s * 0.84, s * 0.48), 8)
				_box(Color(0.78, 0.5, 0.25), Rect2(s * 0.08, s * 0.14, s * 0.84, s * 0.34), 14)
				draw_rect(Rect2(s * 0.08, s * 0.4, s * 0.84, s * 0.07), Color(0.95, 0.75, 0.25))
				draw_rect(Rect2(s * 0.44, s * 0.14, s * 0.12, s * 0.74), Color(0.95, 0.75, 0.25))
				draw_circle(Vector2(c.x, s * 0.52), s * 0.07, Color(1.0, 0.9, 0.5))
			"crown":
				var pts := PackedVector2Array([Vector2(s * 0.1, s * 0.78), Vector2(s * 0.06, s * 0.28), Vector2(s * 0.3, s * 0.5), Vector2(c.x, s * 0.16), Vector2(s * 0.7, s * 0.5), Vector2(s * 0.94, s * 0.28), Vector2(s * 0.9, s * 0.78)])
				draw_colored_polygon(pts, Color(1.0, 0.8, 0.25))
				_box(Color(0.95, 0.65, 0.15), Rect2(s * 0.1, s * 0.74, s * 0.8, s * 0.14), 5)
				draw_circle(Vector2(c.x, s * 0.6), s * 0.06, Color(0.9, 0.25, 0.3))
				draw_circle(Vector2(s * 0.27, s * 0.64), s * 0.045, Color(0.3, 0.6, 0.95))
				draw_circle(Vector2(s * 0.73, s * 0.64), s * 0.045, Color(0.3, 0.6, 0.95))
			"ticket":
				_box(Color(0.98, 0.6, 0.3), Rect2(s * 0.04, s * 0.22, s * 0.92, s * 0.56), 12)
				draw_circle(Vector2(s * 0.04, c.y), s * 0.09, Color(0.99, 0.93, 0.84))
				draw_circle(Vector2(s * 0.96, c.y), s * 0.09, Color(0.99, 0.93, 0.84))
				Cute.star(self, c, s * 0.2, true)
			"gift":
				_box(Color(0.95, 0.45, 0.6), Rect2(s * 0.12, s * 0.4, s * 0.76, s * 0.5), 8)
				_box(Color(1.0, 0.55, 0.68), Rect2(s * 0.06, s * 0.27, s * 0.88, s * 0.2), 7)
				draw_rect(Rect2(s * 0.44, s * 0.27, s * 0.12, s * 0.63), Color(1.0, 0.9, 0.5))
				draw_circle(Vector2(s * 0.38, s * 0.2), s * 0.1, Color(1.0, 0.9, 0.5))
				draw_circle(Vector2(s * 0.62, s * 0.2), s * 0.1, Color(1.0, 0.9, 0.5))
			"video":
				_box(Color(0.3, 0.15, 0.5), Rect2(s * 0.04, s * 0.3, s * 0.92, s * 0.62), 10)
				_box(Color(0.2, 0.1, 0.35), Rect2(s * 0.04, s * 0.12, s * 0.92, s * 0.2), 6)
				for i in 4:
					draw_colored_polygon(PackedVector2Array([Vector2(s * (0.12 + i * 0.22), s * 0.12), Vector2(s * (0.24 + i * 0.22), s * 0.12), Vector2(s * (0.18 + i * 0.22), s * 0.32), Vector2(s * (0.06 + i * 0.22), s * 0.32)]), Color(0.95, 0.9, 1.0))
				draw_colored_polygon(PackedVector2Array([Vector2(s * 0.4, s * 0.45), Vector2(s * 0.4, s * 0.8), Vector2(s * 0.68, s * 0.625)]), Color.WHITE)
			"sword":
				draw_line(Vector2(s * 0.85, s * 0.12), Vector2(s * 0.3, s * 0.67), Color(0.85, 0.9, 0.95), s * 0.14, true)
				draw_line(Vector2(s * 0.28, s * 0.5), Vector2(s * 0.5, s * 0.72), Color(0.95, 0.75, 0.25), s * 0.1, true)
				draw_line(Vector2(s * 0.3, s * 0.67), Vector2(s * 0.14, s * 0.83), Color(0.6, 0.35, 0.2), s * 0.12, true)
			"arrow_l", "arrow_r":
				var d := -1.0 if kind == "arrow_l" else 1.0
				var tri := PackedVector2Array([Vector2(c.x + d * s * 0.3, c.y), Vector2(c.x - d * s * 0.22, c.y - s * 0.34), Vector2(c.x - d * s * 0.22, c.y + s * 0.34)])
				draw_colored_polygon(tri, Color.WHITE)
			"sparkle":
				Cute.sparkle(self, c, s * 0.5, Color(1, 1, 1, 0.9))
