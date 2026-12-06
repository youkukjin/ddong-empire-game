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
	add_child(Cute.Paper.new())
	var title := Label.new()
	title.text = "혼자 하는 레이드"
	title.position = Vector2(0, 24)
	title.size = Vector2(720, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 58, Cute.LILAC.darkened(0.25), Color.WHITE, 12)
	add_child(title)
	_kind = Rules.raid_pick if ORDER.has(Rules.raid_pick) else "mutant"
	var art := BossArt.new()
	art.kind = _kind
	art.position = Vector2(30, 104)
	art.size = Vector2(660, 270)
	add_child(art)
	_pick_buttons()
	_info_card()
	_buttons()


static func boss_name(kind: String) -> String:
	return Remote.raid_name(kind, String(Rules.BOSS_NAMES[kind]))


## 보스 고르기: 그림 양옆 < > 단추와 아래 점 (보스가 둘 이상일 때)
func _pick_buttons() -> void:
	var idx := ORDER.find(_kind)
	for side in [-1, 1]:
		var b := Cute.button("<" if side < 0 else ">", Vector2(76, 96), 48, Color(0.62, 0.4, 0.9))
		b.name = "Btn_이전보스" if side < 0 else "Btn_다음보스"
		b.position = Vector2(40, 190) if side < 0 else Vector2(604, 190)
		b.pressed.connect(func() -> void:
			Rules.raid_pick = ORDER[(idx + side + ORDER.size()) % ORDER.size()]
			get_tree().reload_current_scene())
		add_child(b)
	var dots := Label.new()
	dots.text = "%d / %d  %s" % [idx + 1, ORDER.size(), boss_name(_kind)]
	dots.position = Vector2(30, 340)
	dots.size = Vector2(660, 34)
	dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(dots, 26, Cute.LILAC.darkened(0.3), Color.WHITE, 6)
	add_child(dots)


func _row_text() -> Array:
	var hero_id := Save.survivor_hero()
	var hero_name := String(Rules.HEROES.get(hero_id, Rules.HEROES["kid"]).name)
	var secs := int(Remote.num("raid_time"))
	var best := Save.raid_best(_kind)
	return [
		["보스", boss_name(_kind)],
		["보스 체력", big_num(Remote.num(_spec().hp))],
		["큰 공격", "%d초마다 피해 %d" % [int(Remote.num(_spec().interval)), int(Remote.num(_spec().dmg))]],
		["공격 모양", HINT[_kind]],
		["제한 시간", "%d분 %02d초" % [secs / 60, secs % 60]],
		["무료 도전", "하루 %d번" % int(Remote.num("raid_free"))],
		["그다음 도전", "광고 보고 도전"],
		["클리어 보상", "랜덤 %s 룬 1개" % Runes.GRADES[int(Remote.num(_spec().grade))].name],
		["오늘 남은 횟수", "%d / %d (이 보스)" % [_left_today(), int(Remote.num("raid_daily_limit"))]],
		["나갈 똥", hero_name],
		["내 최고 기록", ("체력 %d%% 깎음" % int(best * 100.0)) if best > 0.0 else "아직 없어요"],
	]


func _left_today() -> int:
	return maxi(int(Remote.num("raid_daily_limit")) - Save.raid_tries_today(_kind), 0)


func _info_card() -> void:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", Cute.panel_style())
	card.position = Vector2(30, 386)
	card.size = Vector2(660, 600)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var y := 18.0
	for r in _row_text():
		var k := Label.new()
		k.text = String(r[0])
		k.position = Vector2(26, y)
		k.size = Vector2(250, 44)
		Cute.style_label(k, 31, Cute.COCOA.lightened(0.15))
		card.add_child(k)
		var v := Label.new()
		v.text = String(r[1])
		v.position = Vector2(260, y)
		v.size = Vector2(380, 44)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Cute.style_label(v, 33, Cute.COCOA)
		card.add_child(v)
		y += 44.0
	var rule := Label.new()
	rule.text = "룬 등급은 늘 같고 종류만 무작위예요.\n지면 그 도전 기회는 돌아오지 않아요."
	rule.position = Vector2(26, y + 10)
	rule.size = Vector2(610, 76)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(rule, 28, Cute.COCOA.lightened(0.2))
	card.add_child(rule)


func _buttons() -> void:
	_go = Cute.button("무료로 도전하기", Vector2(660, 100), 44, Color(0.62, 0.4, 0.9))
	_go.name = "Btn_도전"
	_go.position = Vector2(30, 988)
	_go.pressed.connect(_ask)
	add_child(_go)
	_note = Label.new()
	_note.position = Vector2(30, 1092)
	_note.size = Vector2(660, 40)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(_note, 28, Color(0.85, 0.25, 0.3))
	add_child(_note)
	var heroes := Cute.button("캐릭터 고르기", Vector2(320, 84), 32, Cute.MINT)
	heroes.name = "Btn_캐릭터"
	heroes.position = Vector2(30, 1150)
	heroes.pressed.connect(func() -> void: get_tree().change_scene_to_file(HERO_SCENE))
	add_child(heroes)
	var back := Cute.button("뒤로", Vector2(320, 84), 32, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(370, 1150)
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
