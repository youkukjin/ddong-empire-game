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
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const HERO_SCENE := "res://scenes/survivor/hero_select.tscn"

var _go: Button
var _note: Label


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
	var art := BossArt.new()
	art.position = Vector2(30, 104)
	art.size = Vector2(660, 270)
	add_child(art)
	_info_card()
	_buttons()


func _row_text() -> Array:
	var hero_id := Save.survivor_hero()
	var hero_name := String(Rules.HEROES.get(hero_id, Rules.HEROES["kid"]).name)
	var secs := int(Remote.num("raid_time"))
	var best := Save.raid_best()
	return [
		["보스", "돌연변이 똥드래곤"],
		["보스 체력", big_num(Remote.num("raid_boss_hp"))],
		["큰 공격", "%d초마다 쾅! 피해 %d" % [int(Remote.num("raid_attack_interval")), int(Remote.num("raid_boss_dmg"))]],
		["제한 시간", "%d분 %02d초" % [secs / 60, secs % 60]],
		["무료 도전", "하루 %d번" % int(Remote.num("raid_free"))],
		["그다음 도전", "광고 보고 도전"],
		["클리어 보상", "랜덤 %s 룬 1개" % Runes.GRADES[int(Remote.num("raid_reward_grade"))].name],
		["오늘 남은 횟수", "%d / %d" % [_left_today(), int(Remote.num("raid_daily_limit"))]],
		["나갈 똥", hero_name],
		["내 최고 기록", ("체력 %d%% 깎음" % int(best * 100.0)) if best > 0.0 else "아직 없어요"],
	]


func _left_today() -> int:
	return maxi(int(Remote.num("raid_daily_limit")) - Save.raid_tries_today(), 0)


func _info_card() -> void:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", Cute.panel_style())
	card.position = Vector2(30, 386)
	card.size = Vector2(660, 590)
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
		y += 46.0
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
	return Save.raid_tries_today() >= int(Remote.num("raid_free"))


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
	sub.text = "이기면 %s 룬을 받아요" % Runes.GRADES[int(Remote.num("raid_reward_grade"))].name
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
	Save.raid_begin()
	Rules.raid_mode = true
	get_tree().change_scene_to_file(SURVIVOR_SCENE)


## 보스 그림 (귀엽고 기괴한 돌연변이: 초록 몸, 보라·연두 거품, 부글부글)
class BossArt extends Control:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var ink := Color(0.2, 0.11, 0.08)
		var card := Cute.round_box(Color(0.93, 0.88, 1.0), 40, Color(0.7, 0.58, 0.95), 5)
		draw_style_box(card, Rect2(Vector2.ZERO, size))
		var c := Vector2(size.x / 2.0, 118.0 + sin(_t * 2.0) * 4.0)
		var green := Color(0.42, 0.74, 0.28)
		# 날개
		for sx in [-1.0, 1.0]:
			var w := PackedVector2Array([c + Vector2(sx * 90, -40), c + Vector2(sx * 230, -110 + sin(_t * 5.0) * 14.0), c + Vector2(sx * 210, 10), c + Vector2(sx * 120, 30)])
			draw_colored_polygon(w, Color(0.55, 0.32, 0.8))
			draw_polyline(w + PackedVector2Array([w[0]]), ink, 5.0)
		# 몸통과 머리
		draw_circle(c + Vector2(0, 50), 80, ink)
		draw_circle(c + Vector2(0, 50), 75, green)
		draw_circle(c + Vector2(0, 68), 46, Color(0.75, 0.9, 0.5))
		draw_circle(c + Vector2(0, -30), 92, ink)
		draw_circle(c + Vector2(0, -30), 86, green)
		# 뿔 (둥글게)
		for sx in [-1.0, 1.0]:
			draw_circle(c + Vector2(sx * 56, -108), 22, ink)
			draw_circle(c + Vector2(sx * 56, -108), 17, Color(0.62, 0.32, 0.9))
		# 눈과 입
		for sx in [-1.0, 1.0]:
			Cute.eye(self, c + Vector2(sx * 34, -40), 21, Vector2(0, 0.2))
			draw_line(c + Vector2(sx * 58, -76), c + Vector2(sx * 14, -62), ink, 7.0)    # 찡그린 눈썹
		Cute.smile(self, c + Vector2(0, -2), 50, ink, true)
		# 거품들
		for i in 8:
			var a := TAU * i / 8.0 + _t * 0.5
			var p := c + Vector2(cos(a) * 190, sin(a) * 70 - 20 + sin(_t * 2.0 + i) * 10)
			var r := 15.0 + (i % 3) * 6.0
			var col := Color(0.62, 0.32, 0.9, 0.85) if i % 2 == 0 else Color(0.55, 0.95, 0.4, 0.85)
			draw_circle(p, r + 3, ink)
			draw_circle(p, r, col)
			draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.28, Color(1, 1, 1, 0.8))
