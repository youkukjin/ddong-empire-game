extends Control
## 무한의 탑 창 (2026-12-13 주인님 "무한의 탑 같은 장르도 만들어 둬", 층수는 무한, 모두 [제안]).
## 층을 하나씩 올라가는 모드. 하루 3번(1번 무료, 나머지는 광고), 10층마다 체크포인트.
## 숫자는 원격 설정 tower_* 이고, 이 창이 그 숫자를 그대로 보여 줘요. 레이드 창과 같은 모양(그림·아이콘)을 빌려 써요.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Ads := preload("res://scripts/ads.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const RaidSelect := preload("res://scenes/survivor/raid_select.gd")
const Tower3D := preload("res://scripts/view3d/tower_3d.gd")
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const RANK_SCENE := "res://scenes/title/ranking.tscn"
const HERO_SCENE := "res://scenes/survivor/hero_select.tscn"

var _go: Button
var _note: Label
var _busy := false
var _go_icon: Control


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)
	Sound.ensure()
	add_child(RaidSelect.RaidSky.new())
	var title := Label.new()
	title.text = "무한의 탑"
	title.position = Vector2(0, 20)
	title.size = Vector2(720, 76)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 58, Cute.LILAC.darkened(0.25), Color.WHITE, 12)
	add_child(title)
	var art := TowerArt.new()
	art.position = Vector2(30, 100)
	art.size = Vector2(660, 330)
	add_child(art)
	_info_card()
	_buttons()


func _icon(kind: String, pos: Vector2, px: float) -> Control:
	var ic := RaidSelect.RaidIcon.new()
	ic.kind = kind
	ic.position = pos
	ic.size = Vector2(px, px)
	return ic


func left_today() -> int:
	return maxi(int(Remote.num("tower_daily_limit")) - Save.tower_tries_today(), 0)


## 도전할 수 있는지 (안 되면 이유 글)
func block_reason() -> String:
	if not Remote.on("tower") or int(Remote.num("tower_daily_limit")) <= 0:
		return "지금은 탑을 쉬어요"
	if left_today() <= 0:
		return "오늘 도전은 다 했어요. 내일 또 와요!"
	if needs_ad() and not Ads.available():
		return "지금은 광고를 볼 수 없어요"
	return ""


## 이번 도전은 광고를 봐야 하는지 (오늘 무료 횟수를 다 썼으면)
func needs_ad() -> bool:
	return Save.tower_tries_today() >= int(Remote.num("tower_free"))


## 이 영웅으로 저장해 둔 스킬 세트가 있는지
func _snap_ok(start: int) -> bool:
	var s := Save.tower_snapshot()
	return start > 1 and String(s.get("hero", "")) == Save.survivor_hero() and int(s.get("floor", 0)) == start


func _info_card() -> void:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", Cute.round_box(Cute.CREAM, 34, Color(0.8, 0.62, 0.45), 4))
	card.position = Vector2(30, 442)
	card.size = Vector2(660, 396)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var best := Save.tower_best()
	var start := Save.tower_start_floor()
	var rows_l := [
		["crown", "최고 기록", ("%d층" % best) if best > 0 else "아직 없어요", Color(0.75, 0.5, 0.05) if best > 0 else Cute.COCOA],
		["sword", "시작 층", ("%d층 · 스킬 저장" % start) if _snap_ok(start) else ("%d층%s" % [start, " (체크포인트)" if start > 1 else ""]), Cute.COCOA],
		["clock", "층마다", "%d초 버티기" % int(Remote.num("tower_floor_sec")), Cute.COCOA],
		["skull", "보스 층", "5층마다 중간 보스\n10층마다 대마왕", Color(0.8, 0.2, 0.25)],
	]
	var left := left_today()
	var free := int(Remote.num("tower_free"))
	var every := int(Remote.num("tower_rune_every"))
	var rows_r := [
		["ticket", "도전 횟수", "오늘 %d / %d 남음" % [left, int(Remote.num("tower_daily_limit"))], Color(0.5, 0.3, 0.8) if left > 0 else Color(0.8, 0.2, 0.25)],
		["gift", "무료 기회", ("하루 %d번" % free) if Save.tower_tries_today() < free else "오늘 무료는 썼어요", Cute.COCOA],
		["chest", "층 보상", "똥전 %d부터 점점 늘고\n5층마다 %d배" % [int(Remote.num("tower_coin_floor")), int(Remote.num("tower_coin_boss"))], Cute.COCOA],
		["heart", "새 기록 보상", "%s 룬 · %d층마다" % [Runes.GRADES[int(Remote.num("tower_rune_grade"))].name, every], Cute.COCOA],
	]
	var lcol := _col(card, 14)
	var rcol := _col(card, 336)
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
	var lines := v.text.count("\n") + 1
	v.add_theme_font_size_override("font_size", Cute.fit_size(v.get_theme_font("font"), v.text.split("\n")[0], Cute.fs(30 if lines == 1 else 22), 226, 18))
	col.add_child(v)


func _buttons() -> void:
	var tip := Panel.new()
	tip.add_theme_stylebox_override("panel", Cute.round_box(Color(1.0, 0.8, 0.58), 28, Color(0.9, 0.6, 0.35), 3))
	tip.position = Vector2(34, 854)
	tip.size = Vector2(652, 84)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tip)
	var tt := Label.new()
	tt.text = "쓰러질 때까지 계속 올라가요!\n10층을 깨면 스킬까지 저장돼서 다음엔 거기서 시작해요"
	tt.size = tip.size
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(tt, 26, Color(0.45, 0.22, 0.1))
	tt.add_theme_font_size_override("font_size", Cute.fit_size(tt.get_theme_font("font"), "10층을 깨면 스킬까지 저장돼서 다음엔 거기서 시작해요", Cute.fs(26), 620, 20))
	tip.add_child(tt)
	_go = Cute.button("무료로 도전하기", Vector2(660, 116), 46, Color(0.62, 0.4, 0.9))
	_go.name = "Btn_도전"
	_go.position = Vector2(30, 954)
	_go.size = Vector2(660, 116)
	_go.pressed.connect(_start)
	add_child(_go)
	_go_icon = _icon("video", Vector2(52, 32), 60)
	_go.add_child(_go_icon)
	_note = Label.new()
	_note.position = Vector2(30, 1076)
	_note.size = Vector2(660, 40)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	var heroes := Cute.button("캐릭터", Vector2(206, 92), 34, Cute.MINT)
	heroes.name = "Btn_캐릭터"
	heroes.position = Vector2(30, 1128)
	heroes.size = Vector2(206, 92)
	heroes.pressed.connect(func() -> void:
		Rules.from_tower = true
		get_tree().change_scene_to_file(HERO_SCENE))
	add_child(heroes)
	var rank := Cute.button("순위표", Vector2(206, 92), 34, Color(0.95, 0.7, 0.2))
	rank.name = "Btn_순위표"
	rank.position = Vector2(257, 1128)
	rank.size = Vector2(206, 92)
	rank.pressed.connect(func() -> void:
		Rules.rank_from_tower = true
		get_tree().change_scene_to_file(RANK_SCENE))
	add_child(rank)
	var back := Cute.button("뒤로", Vector2(206, 92), 34, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(484, 1128)
	back.size = Vector2(206, 92)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(SELECT_SCENE))
	add_child(back)
	_refresh()


func _refresh() -> void:
	var why := block_reason()
	_go.disabled = why != ""
	_go.text = "광고 보고 도전하기" if needs_ad() else "무료로 도전하기"
	_go_icon.visible = needs_ad()
	if why != "":
		_note.text = why
		Cute.style_label(_note, 28, Color(0.85, 0.25, 0.3), Color.WHITE, 6)
	else:
		var hid := Save.survivor_hero()
		_note.text = "나갈 똥: %s" % String(Rules.HEROES.get(hid, Rules.HEROES["kid"]).name)
		Cute.style_label(_note, 28, Cute.LILAC.darkened(0.35), Color.WHITE, 6)


func _start() -> void:
	if block_reason() != "" or _busy:
		return
	if needs_ad():
		_busy = true
		Ads.show_rewarded(self, "tower", func(ok: bool) -> void:
			_busy = false
			if ok:
				_go_fight())
		return
	_go_fight()


func _go_fight() -> void:
	Save.tower_begin()
	Rules.tower_mode = true
	get_tree().change_scene_to_file(SURVIVOR_SCENE)


## 탑 그림: 3D 돌탑이 천천히 돌아요. 최고 층이 높을수록 탑이 높아져요
class TowerArt extends Control:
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
		cam.look_at_from_position(Vector3(0, 3.6, 10.5), Vector3(0, 2.6, 0), Vector3.UP)
		vp.add_child(Tower3D.new())
