extends Control
## 순위표 (2026-11-29 사용자: "처음 화면에서 순위표, 어떤 캐릭으로 몇 분 버텼는지, 같은 무대 같은 캐릭은 한 번만").
## 서바이버 무대마다, 캐릭터마다 가장 오래 버틴 기록 한 줄씩 보여 줘요. 지금은 이 기기의 기록이에요.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const FlagIcon := preload("res://scripts/art/flag_icon.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const StageBase := preload("res://scripts/stage_base.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Leaderboard := preload("res://scripts/leaderboard.gd")
const Rank := preload("res://scripts/rank.gd")
const TITLE_SCENE := "res://scenes/title/title_screen.tscn"
const TOWER_SCENE := "res://scenes/survivor/tower_select.tscn"
const MEDALS := [Color(1, 0.8, 0.2), Color(0.78, 0.8, 0.85), Color(0.85, 0.55, 0.3)]

var stage := 0
var _tower_only := false    # 탑 창에서 열었어요: 무한의 탑 순위표만, 닫으면 탑 창으로
var stage_label: Label
var hard := false    # 어려움 순위표를 보는 중 (난이도마다 따로)
var hell := false    # 지옥 순위표를 보는 중 (hard도 같이 true, 서버 순위표만 있어요)
var list: VBoxContainer
var head: Label
var scroll: ScrollContainer
## 보는 순위표: false = 이 기기 기록, true = 세계 순위 (구글 연동 때, [제안])
var world := false
var _plugin: Object = null
var debug_line: Label
var _loaded_note := ""
var _retried := {}    # 올린 직후엔 순위표가 비어 보일 수 있어서, 비면 무대마다 한 번 다시 불러요


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	Sound.ensure()
	stage = Save.survivor_stage()
	hard = Save.survivor_hard()
	hell = Save.survivor_hell()
	_tower_only = Rules.rank_from_tower
	Rules.rank_from_tower = false
	if _tower_only:
		stage = Rules.STAGES.size()
		hard = false
		hell = false
	var bg := ColorRect.new()
	bg.color = Cute.CREAM
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := Label.new()
	title.text = "순위표"
	title.position = Vector2(0, 58)    # 위쪽 단추 줄(8~52) 아래로 내려 겹치지 않게
	title.size = Vector2(720, 72)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 60, Color(0.9, 0.6, 0.15), Color.WHITE, 12)
	add_child(title)
	# 무대 고르기 ◀ 이름 ▶
	var prev := Cute.button("◀", Vector2(90, 80), 36, Cute.CARAMEL)
	prev.name = "Btn_이전무대"
	prev.position = Vector2(40, 140)
	prev.pressed.connect(_shift.bind(-1))
	add_child(prev)
	var next := Cute.button("▶", Vector2(90, 80), 36, Cute.CARAMEL)
	next.name = "Btn_다음무대"
	next.position = Vector2(590, 140)
	next.pressed.connect(_shift.bind(1))
	add_child(next)
	prev.visible = not _tower_only
	next.visible = not _tower_only
	stage_label = Label.new()
	stage_label.name = "StageName"
	stage_label.position = Vector2(140, 140)
	stage_label.size = Vector2(440, 80)
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(stage_label, 38, Cute.COCOA)
	add_child(stage_label)
	if not _tower_only and Remote.on("hard_mode"):    # 잠겨 있어도 순위표는 볼 수 있어요
		var tog := Cute.button("난이도: 일반", Vector2(210, 44), 22, Cute.MINT)
		tog.name = "Btn_난이도"
		tog.position = Vector2(480, 8)
		tog.pressed.connect(func() -> void:
			# 일반 → 어려움 → (지옥이 열렸으면) 지옥 → 일반
			if hell:
				hard = false
				hell = false
			elif hard:
				hell = Remote.on("hell_mode")
				hard = hell
			else:
				hard = true
			tog.text = _diff_text()
			_fill())
		tog.text = _diff_text()
		add_child(tog)
	head = Label.new()
	head.position = Vector2(0, 228)
	head.size = Vector2(720, 40)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(head, 26, Color(0.55, 0.42, 0.32))
	add_child(head)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.position = Vector2(40, 276)
	scroll.size = Vector2(640, 840)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.name = "List"
	list.custom_minimum_size = Vector2(640, 0)
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	var back := Cute.button("탑으로" if _tower_only else "처음으로", Vector2(300, 96), 36, Cute.PINK)
	back.name = "Btn_처음으로"
	back.position = Vector2(210, 1140)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TOWER_SCENE if _tower_only else TITLE_SCENE))
	add_child(back)
	debug_line = Label.new()
	debug_line.name = "DebugLine"
	debug_line.position = Vector2(10, 1244)    # '처음으로' 버튼(1140~1236) 아래
	debug_line.size = Vector2(700, 28)
	debug_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	debug_line.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	Cute.style_label(debug_line, 15, Color(0.5, 0.4, 0.35))
	add_child(debug_line)
	_plugin = Leaderboard.plugin()
	if Rank.enabled():
		_add_season_button()
	elif not Leaderboard._submitted_once:    # 세션당 한 번, 목록을 먼저 받은 뒤에 (불러오기와 줄 서지 않게)
		Leaderboard._submitted_once = true
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			if is_inside_tree():
				Leaderboard.submit_local_bests(Save.survivor_board))
	if _plugin != null:
		_plugin.connect("board_loaded", _on_board_loaded)
		_plugin.connect("board_failed", _on_board_failed)
		if _plugin.has_signal("score_submitted"):
			_plugin.connect("score_submitted", _on_score_submitted)
	_refresh_debug()
	_fill()


func _exit_tree() -> void:
	if _plugin != null and is_instance_valid(_plugin):
		if _plugin.is_connected("board_loaded", _on_board_loaded):
			_plugin.disconnect("board_loaded", _on_board_loaded)
		if _plugin.is_connected("board_failed", _on_board_failed):
			_plugin.disconnect("board_failed", _on_board_failed)
		if _plugin.has_signal("score_submitted") and _plugin.is_connected("score_submitted", _on_score_submitted):
			_plugin.disconnect("score_submitted", _on_score_submitted)


func _on_score_submitted(_id: String, ok: bool, message: String) -> void:
	Leaderboard.last_submit = ("올리기 성공 (%s)" if ok else "올리기 실패 (%s)") % message
	_refresh_debug()


## 문제 찾기용 작은 글씨 (원격 설정 switches.leaderboard_debug 로 끌 수 있어요)
func _refresh_debug() -> void:
	debug_line.visible = Remote.on("leaderboard_debug") and not Rank.enabled()
	var signed := "?"
	if get_tree().root.has_node("CloudSave"):
		signed = "로그인됨" if get_node("/root/CloudSave").signed_in else "로그인 안 됨"
	var avail := "" if (Leaderboard.available(stage, hard) and not hell) else "순위표 꺼짐(플러그인·ID 없음) · "
	debug_line.text = "%s구글 %s · %s · %s" % [avail, signed, Leaderboard.last_submit if Leaderboard.last_submit != "" else "올린 적 없음", _loaded_note]


func _shift(d: int) -> void:
	stage = posmod(stage + d, Rules.STAGES.size())    # 무한의 탑은 탑 창의 순위표 버튼에서만
	_fill()


## 한 화면에 합쳐 보여 줘요 (2026-12-06 주인님: "내 순위, 세계 순위 따로 넣지 말고 합쳐서").
## 구글 연동이 되면 세계 순위 목록에 내 줄을 파란 테두리로 강조하고,
## 연동이 안 되거나 못 불러오면 이 기기 기록을 같은 화면에 보여 줘요.
func _fill() -> void:
	if _is_tower():
		stage_label.text = "무한의 탑"
	else:
		stage_label.text = ("[지옥] " if hell else ("[어려움] " if hard else "")) + String(Rules.STAGES[stage].name)
	for c in list.get_children():
		c.queue_free()
	if Rank.enabled():
		_fill_server()
		return
	if _is_tower():
		world = false
		_message("무한의 탑 순위표는 서버 순위표가 켜지면 볼 수 있어요.\n내 최고 기록: %d층" % Save.tower_best())
		return
	if Leaderboard.available(stage, hard) and not hell:
		world = true
		_set_head("전 세계에서 가장 오래 버틴 기록")
		# 지난번에 받은 순위가 있으면 바로 보여 주고, 뒤에서 새로 받아 바꿔요 (기다리는 느낌 줄이기)
		if Leaderboard.cache.has(Leaderboard.board_id(stage, hard)):
			show_world(Leaderboard.parse(Leaderboard.cache[Leaderboard.board_id(stage, hard)]))
		else:
			_message("불러오는 중...")
		Leaderboard.load_board(stage, hard)
		return
	world = false
	_show_local("구글 연동을 하면 세계 순위도 함께 보여요")


func _is_tower() -> bool:
	return stage >= Rules.STAGES.size()


## 서버 순위표 (닉네임 표시, 주마다 시즌). 받는 동안 이 기기 기록은 안 보여 줘요.
var _req := 0


func _fill_server() -> void:
	world = true
	_set_head("이번 시즌 전 세계 기록")
	_req += 1
	var my := _req
	var st := stage
	var hd := 0 if _is_tower() else (2 if hell else (1 if hard else 0))    # 탑은 난이도 없이 하나
	var old := Rank.cached(st, hd)
	if old.is_empty():
		_message("불러오는 중...")
	else:
		_set_head("이번 시즌 · %d일 남음 · %d명 (새로 받는 중)" % [int(old.get("days_left", 0)), int(old.get("total", 0))])
		show_world(Rank.parse(old))
	# 방금 끝난 판 기록이 아직 올라가는 중이면 다 올린 뒤에 받아요 (바로 열면 내 기록이 빠져 보였어요)
	Rank.when_synced(get_tree(), func() -> void:
		if my != _req or not is_inside_tree():
			return
		_load_server(st, hd, old, my))


func _load_server(st: int, hd: int, old: Dictionary, my: int, retry := true) -> void:
	Rank.load_board(get_tree(), st, hd, func(r: Dictionary) -> void:
		if my != _req or not is_inside_tree():
			return    # 그 사이 다른 무대로 넘겼어요
		if r.is_empty() and retry:
			_load_server(st, hd, old, my, false)    # 서버 첫 호출이 느려 실패하는 경우가 있어서 한 번 더
			return
		if r.is_empty():
			if not old.is_empty():
				_set_head("이번 시즌 · 지난번에 받은 순위")
				return
			world = false
			_message("세계 순위를 못 불러왔어요.\n내 최고 기록: %d층" % Save.tower_best()) if _is_tower() else _show_local("세계 순위를 못 불러와서 이 기기 기록이에요")
			return
		_set_head("이번 시즌 · %d일 남음 · %d명" % [int(r.get("days_left", 0)), int(r.get("total", 0))])
		show_world(Rank.parse(r)))


## 머리말 한 줄: 글이 길면(영어·일본어) 글씨를 줄여 화면 안에 넣어요
func _set_head(t: String) -> void:
	head.text = t
	Cute.fit_width(head, 680, 0.6)


## 시즌 보상표 단추 (서버 순위표일 때)
func _add_season_button() -> void:
	var b := Cute.button("시즌 보상", Vector2(210, 44), 22, Cute.PINK)
	b.name = "Btn_시즌보상"
	b.position = Vector2(30, 8)
	b.pressed.connect(_show_rewards)
	add_child(b)


func _show_rewards() -> void:
	var shade := ColorRect.new()
	shade.name = "RewardInfo"
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var box := PanelContainer.new()
	box.position = Vector2(60, 380)
	box.size = Vector2(600, 480)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.9)
	sb.set_corner_radius_all(26)
	sb.border_color = Color(0.45, 0.3, 0.2)
	sb.set_border_width_all(6)
	sb.set_content_margin_all(28)
	box.add_theme_stylebox_override("panel", sb)
	shade.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	box.add_child(col)
	var t := Label.new()
	t.text = "시즌 보상"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(t, 38, Color(0.35, 0.2, 0.12))
	col.add_child(t)
	var note := Label.new()
	note.text = "시즌은 일주일(월요일 0시에 새로 시작)이에요. 끝나면 무대·난이도·무한의 탑 순위표 중 가장 좋은 순위로 똥전을 한 번 받아요."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(note, 22, Color(0.5, 0.38, 0.3))
	col.add_child(note)
	for tier in Rank.TIERS:
		var l := Label.new()
		l.text = "%s   똥전 %d개" % [Rank.TIER_NAMES[tier], Rank.reward_coins(tier)]
		Cute.style_label(l, 30, Cute.COCOA)
		col.add_child(l)
	var ok := Cute.button("닫기", Vector2(220, 60), 28, Color(1, 0.72, 0.3))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(shade.queue_free)
	col.add_child(ok)


## 이 기기 기록 (세계 순위를 못 쓸 때)
func _show_local(note: String) -> void:
	_set_head(note if note != "" else "캐릭터마다 가장 오래 버틴 기록")
	for c in list.get_children():
		c.queue_free()
	var board: Array = Save.survivor_board(stage, hard, hell)
	if board.is_empty():
		var empty := Label.new()
		empty.text = "아직 기록이 없어요.\n서바이버 모드에서 버텨 봐요!"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size = Vector2(640, 200)
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Cute.style_label(empty, 32, Color(0.55, 0.42, 0.32))
		list.add_child(empty)
		return
	for i in board.size():
		var r: Dictionary = board[i].duplicate()
		r["mine"] = true
		list.add_child(_row(i + 1, r))
	Cute.touch_scroll(list)


func _message(text: String) -> void:
	for c in list.get_children():
		c.queue_free()
	var m := Label.new()
	m.name = "Msg"
	m.text = text
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.custom_minimum_size = Vector2(640, 200)
	m.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(m, 32, Color(0.55, 0.42, 0.32))
	list.add_child(m)


## 세계 순위를 받았어요 (지금 보는 무대 것일 때만 그려요)
func _on_board_loaded(id: String, json: String) -> void:
	if not Leaderboard.parse(json).top.is_empty():
		Leaderboard.cache[id] = json    # 다음에 열 때 바로 보여 줄 사본
	if not world or id != Leaderboard.board_id(stage, hard):
		return
	var parsed := Leaderboard.parse(json)
	_loaded_note = "불러옴 %d명%s" % [parsed.top.size(), (", 내 순위 %d" % int(parsed.me.rank)) if not parsed.me.is_empty() else ", 내 기록 없음"]
	_refresh_debug()
	if parsed.top.is_empty() and parsed.me.is_empty() and not _retried.has(stage) and not Save.survivor_board(stage, hard, hell).is_empty():
		_retried[stage] = true
		_message("불러오는 중...")
		var st := stage
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if world and stage == st and is_inside_tree():
				Leaderboard.load_board(st, hard))
		return
	show_world(parsed)


func _on_board_failed(id: String, why: String) -> void:
	_loaded_note = "불러오기 실패 (%s)" % why
	_refresh_debug()
	if world and id == Leaderboard.board_id(stage, hard):
		_show_local("세계 순위를 못 불러와서 이 기기 기록이에요")


## 세계 순위 그리기: parsed = Leaderboard.parse 결과
func show_world(parsed: Dictionary) -> void:
	for c in list.get_children():
		c.queue_free()
	var top: Array = parsed.top
	if top.is_empty() and not parsed.me.is_empty():
		# 위쪽 목록은 비었는데 내 점수는 있어요 (구글이 아직 순위를 못 매긴 때): 내 기록 한 줄이라도 보여 줘요
		var only: Dictionary = parsed.me.duplicate()
		only["mine"] = true
		list.add_child(_row(int(only.rank), only))
		Cute.touch_scroll(list)
		return
	if top.is_empty():
		_message("아직 아무도 기록이 없어요.\n첫 번째가 되어 봐요!")
		return
	var me: Dictionary = parsed.me
	for e in top:
		var line: Dictionary = e.duplicate()
		if not me.is_empty() and int(e.rank) == int(me.rank):
			line["mine"] = true    # 세계 순위 안의 내 줄 강조
		list.add_child(_row(int(e.rank), line))
	if not me.is_empty() and int(me.rank) > int(top[top.size() - 1].rank):
		var mine := me.duplicate()
		mine["mine"] = true
		list.add_child(_row(int(me.rank), mine))
	Cute.touch_scroll(list)


func _row(place: int, r: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(640, 120)
	var sb := StyleBoxFlat.new()
	if place < 1:
		place = 99    # 순위를 아직 모를 때(-1): 메달 없이 "-" 로 보여요
	sb.bg_color = Color.WHITE if place > 3 else MEDALS[place - 1].lightened(0.7)
	sb.set_corner_radius_all(20)
	sb.border_color = Color(0.75, 0.6, 0.45) if place > 3 else MEDALS[place - 1].darkened(0.1)
	if r.get("mine", false):
		sb.border_color = Color(0.1, 0.45, 0.9)    # 내 기록 (세계 순위)
		sb.bg_color = Color(0.82, 0.92, 1.0)
	sb.set_border_width_all(10 if r.get("mine", false) else 5)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	var num := Label.new()
	num.text = "%d" % place if place < 99 else "-"
	num.custom_minimum_size = Vector2(56, 0)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(num, 44, Color(0.35, 0.2, 0.1) if place > 3 else MEDALS[place - 1].darkened(0.35))
	row.add_child(num)
	# 그 판에 쓴 똥 캐릭터 모습 (2026-11-29 사용자: "캐릭터 모습과 사용자가 설정한 닉네임으로")
	var hid := String(r.get("hero", "prince"))
	if hid == "":
		hid = "prince"
	if Rules.HEROES.has(hid):
		row.add_child(_hero_view(hid, Vector2(96, 100)))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.clip_contents = true    # 글이 길어도(영어) 오른쪽 시간·별을 밀어내지 않게
	mid.custom_minimum_size = Vector2(0, 0)
	row.add_child(mid)
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 10)
	mid.add_child(who)
	var f := FlagIcon.new(String(r.get("country", "KR") if String(r.get("country", "KR")) != "" else "KR"))
	f.custom_minimum_size = Vector2(42, 28)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(f)
	var nm := Label.new()
	nm.text = String(r.get("name", Save.nickname())).left(10)
	Cute.style_label(nm, 32, Cute.COCOA)
	who.add_child(nm)
	if r.get("mine", false):
		var me_tag := Label.new()
		me_tag.text = "나"
		Cute.style_label(me_tag, 26, Color.WHITE)
		var tb := StyleBoxFlat.new()
		tb.bg_color = Color(0.1, 0.45, 0.9)
		tb.set_corner_radius_all(12)
		tb.content_margin_left = 12
		tb.content_margin_right = 12
		me_tag.add_theme_stylebox_override("normal", tb)
		who.add_child(me_tag)
	var hero := Label.new()
	var hname: String = String(Rules.HEROES[hid].name) if Rules.HEROES.has(hid) else hid
	hero.text = "%s   Lv%d" % [hname, int(r.level)] if r.has("level") else hname
	Cute.style_label(hero, 22, Color(0.5, 0.38, 0.3))
	hero.clip_text = true
	hero.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mid.add_child(hero)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	var t := Label.new()
	t.text = ("%d층" % int(r.get("floor", 0))) if _is_tower() else StageBase.time_text(float(r.time))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Cute.style_label(t, 40, Color(0.85, 0.4, 0.2))
	right.add_child(t)
	if r.get("cleared", false) and not _is_tower():
		var star := Label.new()
		star.text = ("드래곤" if String(Rules.STAGES[stage].get("final", "")) != "" else "대마왕") + " 처치 ★"
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Cute.style_label(star, 20, Color(0.8, 0.55, 0.1))
		right.add_child(star)
		Cute.fit_width(star, 170, 0.7)
	return p


## 캐릭터 3D 모습 (살짝 좌우로 돌아요)
func _hero_view(id: String, size: Vector2) -> Control:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.custom_minimum_size = size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.75, 0.7)
	env.environment.ambient_light_energy = 0.5
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.5, 4.0), Vector3(0, 0.8, 0), Vector3.UP)
	var hero := HeroModels.make_dressed(id)
	vp.add_child(hero)
	var tw := hero.create_tween().set_loops()
	tw.tween_property(hero, "rotation:y", 0.5, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hero, "rotation:y", -0.5, 1.4).set_trans(Tween.TRANS_SINE)
	return box


func _diff_text() -> String:
	return "난이도: 지옥" if hell else ("난이도: 어려움" if hard else "난이도: 일반")
