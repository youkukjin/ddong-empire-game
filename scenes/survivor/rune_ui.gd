extends Control
## 룬 창들 (2026-11-30): 룬 주머니(합치기), 룬 확률(공개), 룬 칸에 끼우기.
## 캐릭터 고르기 화면과 스킬 강화 창 위에 띄워요. 닫으면 closed 신호.

signal closed

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const StarBadge := preload("res://scripts/star_badge.gd")
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const COCOA := Color(0.43, 0.26, 0.17)
const GOLD := Color(1.0, 0.72, 0.3)

var mode := "bag"          # bag / odds / pick
var hid := ""
var sid := ""
var slot := 0
var _box: Panel
var _list: VBoxContainer
var _note: Label


static func open(parent: Node, how: String, hero := "", skill := "", at := 0) -> Control:
	var ui = load("res://scenes/survivor/rune_ui.gd").new()
	ui.mode = how
	ui.hid = hero
	ui.sid = skill
	ui.slot = at
	ui.name = "RuneUI_" + how
	parent.add_child(ui)
	return ui


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Cute.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	Cute.input_shield.call_deferred(self)
	_box = Panel.new()
	# 2026-11-30 주인님 "글씨가 너무 작다": 창을 키우고 글 칸도 넓혔어요
	_box.position = Vector2(24, 40)
	_box.size = Vector2(672, 1200)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1)
	sb.set_corner_radius_all(22)
	sb.border_color = GOLD
	sb.set_border_width_all(5)
	_box.add_theme_stylebox_override("panel", sb)
	add_child(_box)
	var title := Label.new()
	title.position = Vector2(0, 14)
	title.size = Vector2(672, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 40, Color(0.93, 0.42, 0.55), Color(1, 1, 1), 10)
	_box.add_child(title)
	_note = Label.new()
	_note.name = "Note"
	_note.position = Vector2(16, 68)
	_note.size = Vector2(640, 96)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(_note, 21, Color(0.2, 0.55, 0.3))
	_box.add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 170)
	scroll.size = Vector2(640, 910)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(624, 0)
	_list.add_theme_constant_override("separation", 10)
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(_list)
	var close := Cute.close_button(220, 80)
	close.name = "Btn_닫기"
	close.position = Vector2(46 if mode == "bag" else 226, 1098)
	close.pressed.connect(_close)
	_box.add_child(close)
	if mode == "bag":
		var odds := Cute.button("룬 확률", Vector2(300, 80), 30, Color(0.55, 0.6, 0.95))
		odds.name = "Btn_룬확률"
		odds.position = Vector2(326, 1098)
		odds.pressed.connect(func() -> void: open(self, "odds"))
		_box.add_child(odds)
	match mode:
		"bag":
			title.text = "룬 주머니"
		"odds":
			title.text = "룬 확률"
		"pick":
			title.text = "%s 룬 칸 %d" % [Rules.weapon_name_for(hid, sid), slot + 1]
	_fill()


func _close() -> void:
	Sound.play("click", 0.9, -6.0)
	closed.emit()
	queue_free()


func _clear() -> void:
	for c in _list.get_children():
		c.queue_free()


func _fill() -> void:
	_clear()
	match mode:
		"bag":
			_fill_bag()
		"odds":
			_fill_odds()
		"pick":
			_fill_pick()
	Cute.touch_scroll(_list)


# ------------------------------------------------------------------ 룬 주머니

func _fill_bag() -> void:
	if _note.text == "":
		_note.text = "같은 룬 3개를 눌러 한 등급 위로 합쳐요 (영웅까지)\n룬은 스킬 강화 창의 룬 칸에서 끼워요"
	for kind in Runes.KIND_ORDER:
		var row := _card(Vector2(624, 262))
		var chip := RuneChip.new()
		chip.rid = "%s:3" % kind
		chip.position = Vector2(8, 10)
		chip.size = Vector2(60, 60)
		row.add_child(chip)
		var nm := _label(row, Vector2(76, 4), Vector2(540, 40), String(Runes.KINDS[kind].name), 26, COCOA)
		nm.name = "Kind_" + kind
		_label(row, Vector2(76, 44), Vector2(540, 34), String(Runes.KINDS[kind].desc), 18, COCOA.lightened(0.25))
		for g in 4:
			var rid := "%s:%d" % [kind, g]
			var n := Runes.count(rid)
			var can := Runes.can_merge(rid)
			var col: Color = Runes.GRADES[g].color
			var b := Cute.button("%s %d개%s" % [Runes.GRADES[g].name, n, "\n합치기" if can else ""], Vector2(146, 78), 18, col if n > 0 else Cute.LOCKED)
			b.name = "Merge_" + rid
			b.position = Vector2(8 + g * 152, 84)
			b.pressed.connect(_on_merge.bind(rid))
			row.add_child(b)
			var eff := _label(row, Vector2(8 + g * 152, 164), Vector2(146, 94), "전투력 +%d%%\n%s" % [int(Runes.POWER_PCT[g]), Runes.value_text(kind, g)], 17, col.darkened(0.35))
			eff.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lrow := _card(Vector2(624, 150))
	_label(lrow, Vector2(16, 6), Vector2(600, 140), "전설 룬 (스킬 하나 전용, 합쳐서는 못 만들어요)\n끼우면 그 스킬 전투력 +%d%%, 피해도 +30%%\n또 얻으면 별이 늘어요 (5개마다 별 색이 바뀜)" % int(Runes.POWER_PCT[4]), 22, Color(0.85, 0.55, 0.05))
	var any := false
	for o in Runes.owned():
		var rid := String(o[0])
		if not rid.begins_with("L:"):
			continue
		any = true
		var row := _card(Vector2(624, 170))
		var chip := RuneChip.new()
		chip.rid = rid
		chip.position = Vector2(8, 28)
		chip.size = Vector2(60, 60)
		row.add_child(chip)
		_label(row, Vector2(78, 4), Vector2(400, 40), "%s" % Runes.name_of(rid), 24, Color(0.8, 0.5, 0.05))
		if Runes.legend_stars(rid) > 0:
			var sm := StarMark.new()
			sm.name = "Stars_" + rid.replace(":", "_")
			sm.stars = Runes.legend_stars(rid)
			sm.position = Vector2(470, 2)
			sm.size = Vector2(150, 40)
			row.add_child(sm)
		_label(row, Vector2(78, 44), Vector2(540, 70), "%s: %s\n%s" % [_skill_name(Runes.legend_skill(rid)), Runes.desc_of(rid), _power(rid)], 17, COCOA)
	if not any:
		var row := _card(Vector2(624, 84))
		_label(row, Vector2(16, 6), Vector2(600, 72), "아직 없어요. 마지막 보스가 아주 가끔 떨어뜨려요!", 20, COCOA.lightened(0.2))
	# 어려움 전용 룬 (합쳐서는 못 만들어요, 어려움 난이도 중간 보스가 아주 가끔)
	var hrow := _card(Vector2(624, 90))
	hrow.name = "HardRuneHead"
	_label(hrow, Vector2(16, 6), Vector2(600, 78), "어려움·지옥 전용 룬 (합칠 수 없어요)\n어려움에서 아주 가끔, 지옥 마지막 보스는 더 센 룬을 들고 있어요", 22, Color(0.85, 0.2, 0.2))
	var hany := false
	for o in Runes.owned():
		var hrid := String(o[0])
		if not Runes.is_hard(hrid):
			continue
		hany = true
		var hr := _card(Vector2(624, 120))
		hr.name = "HardRune_" + hrid.replace(":", "_").replace("!", "h").replace("@", "x")
		var hchip := RuneChip.new()
		hchip.rid = hrid
		hchip.position = Vector2(8, 28)
		hchip.size = Vector2(60, 60)
		hr.add_child(hchip)
		_label(hr, Vector2(78, 4), Vector2(540, 40), "%s %s  %d개" % [Runes.grade_name(hrid), Runes.name_of(hrid), int(o[1])], 24, Runes.color_of(hrid).darkened(0.3))
		_label(hr, Vector2(78, 44), Vector2(540, 70), "%s\n%s" % [Runes.desc_of(hrid), _power(hrid)], 17, COCOA)
	if not hany:
		var hr := _card(Vector2(624, 70))
		_label(hr, Vector2(16, 6), Vector2(600, 60), "아직 없어요", 20, COCOA.lightened(0.2))


## 2026-12-06 주인님 "어느 정도 강해지는지 표현이 안 됨": 등급마다 전투력 몇 % 오르는지 숫자로 (표시만, 계산은 Runes.POWER_PCT)
func _power(rid: String) -> String:
	return "스킬 전투력 +%d%%" % int(Runes.POWER_PCT[Runes.grade_of(rid)])


func _skill_name(s: String) -> String:
	for h in Rules.HERO_KITS:
		if Rules.HERO_KITS[h].has(s):
			return Rules.weapon_name_for(String(h), s)
	return Rules.weapon_name_for("prince", s)


func _on_merge(rid: String) -> void:
	if not Runes.merge(rid):
		Sound.play("hurt", 1.3, -6.0)
		_note.text = "같은 룬, 같은 등급 3개가 있어야 합쳐요" if Runes.grade_of(rid) < 3 else "영웅 룬은 더 합칠 수 없어요"
		return
	Sound.play("win", 1.3, -4.0)
	var up := "%s:%d" % [Runes.kind_of(rid), Runes.grade_of(rid) + 1]
	_note.text = "뿅! %s %s이(가) 생겼어요" % [Runes.grade_name(up), Runes.name_of(up)]
	_fill()


# ------------------------------------------------------------------ 룬 확률 (확률 공개)

func _fill_odds() -> void:
	_note.text = "게임 안 확률을 그대로 보여 줘요. 룬은 플레이로만 얻어요"
	var p := Runes.odds(0)
	var top := Rules.STAGES.size() - 1
	# 2026-12-01 주인님 "설명글 아래쪽 짤려서안보이네": 스크롤 없이 창 하나에 다 보이게 촘촘히
	# 2026-12-01 주인님 "등급마다 따로 굴려요는 무슨 말이야?": plan_run 규칙 그대로 쉬운 말로 (등급마다 한 번 뽑기, 같은 등급 1개, 합쳐 최대 rune_max)
	for g in 5:
		var row := _card(Vector2(624, 78))
		row.name = "Odds_%d" % g
		var chip := RuneChip.new()
		chip.rid = ("split:%d" % g) if g < Runes.LEGEND else "L:sword:0"
		chip.position = Vector2(10, 9)
		chip.size = Vector2(60, 60)
		row.add_child(chip)
		_label(row, Vector2(84, 4), Vector2(114, 70), String(Runes.GRADES[g].name), 32, (Runes.GRADES[g].color as Color).darkened(0.25))
		var pct := Runes.pct_text(float(p[g]))
		if g == Runes.LEGEND:
			pct = "%s~%s" % [Runes.pct_text(Runes.legend_odds(0)).trim_suffix("%"), Runes.pct_text(Runes.legend_odds(top))]
		var pl := _label(row, Vector2(200, 4), Vector2(150, 70), pct, 38 if g < Runes.LEGEND else 30, COCOA)
		pl.name = "Pct"
		_label(row, Vector2(350, 2), Vector2(266, 74), "얻는 곳: %s\n끼우면 전투력 +%d%%" % [String(Runes.GRADES[g].from), int(Runes.POWER_PCT[g])], 19, COCOA.lightened(0.2))
	# 무대마다 전설 확률: 5칸씩 두 줄 (무대 10곳, 창 높이는 그대로라 스크롤 없이 한 화면)
	var lrow := _card(Vector2(624, 176))
	lrow.name = "LegendByStage"
	_label(lrow, Vector2(16, 4), Vector2(600, 40), "무대마다 전설 확률 (무대가 오를수록 올라요)", 22, Color(0.85, 0.55, 0.05))
	for i in top + 1:
		var cell := Panel.new()
		cell.position = Vector2(12 + (i % 5) * 121, 48 + (i / 5) * 62)
		cell.size = Vector2(114, 56)
		cell.add_theme_stylebox_override("panel", Cute.round_box(Color(1.0, 0.92, 0.72), 14))
		lrow.add_child(cell)
		var l := _label(cell, Vector2(0, 0), Vector2(114, 56), "무대%d\n%s" % [i + 1, Runes.pct_text(Runes.legend_odds(i))], 19, COCOA)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("line_spacing", -8)    # 두 줄이 칸 안에 다 들어가게
		l.name = "Legend_%d" % i
	var info := _card(Vector2(624, 250))
	info.name = "Info"
	var il := _label(info, Vector2(16, 6), Vector2(600, 238),
		"- 판을 시작할 때 등급마다 따로 뽑아요. 룬이 0개인 판도 있어요\n- 같은 등급은 한 판에 1개, 모두 합쳐 최대 %d개예요\n- 일반·고급은 보통 적, 희귀·영웅은 중간 보스, 전설은 마지막 보스가 들고 있어요\n- 어려움 전용 룬은 어려움 중간 보스만 (희귀급 %s·영웅급 %s)" % [Runes.max_per_run(), Runes.pct_text(Runes.hard_odds(2)), Runes.pct_text(Runes.hard_odds(3))], 19, COCOA)
	il.name = "InfoText"


# ------------------------------------------------------------------ 룬 칸에 끼우기

func _fill_pick() -> void:
	var cur := Runes.equipped(hid, sid, slot)
	if cur != "":
		var row := _card(Vector2(624, 124))
		var chip := RuneChip.new()
		chip.rid = cur
		chip.position = Vector2(8, 28)
		chip.size = Vector2(66, 66)
		row.add_child(chip)
		_label(row, Vector2(82, 4), Vector2(380, 40), "지금: %s %s" % [Runes.grade_name(cur), Runes.name_of(cur)], 22, (Runes.color_of(cur)).darkened(0.35))
		_label(row, Vector2(82, 44), Vector2(380, 76), Runes.desc_of(cur) + "\n" + _power(cur), 17, COCOA)
		var off := Cute.button("빼기", Vector2(140, 70), 24, Color(0.95, 0.55, 0.55))
		off.name = "Btn_빼기"
		off.position = Vector2(470, 26)
		off.pressed.connect(func() -> void:
			Runes.unequip(hid, sid, slot)
			Sound.play("click", 1.2, -4.0)
			_note.text = "룬을 뺐어요. 주머니로 돌아갔어요"
			_fill())
		row.add_child(off)
	if _note.text == "":
		_note.text = "끼우면 이 스킬이 이렇게 바뀌어요. 빼면 주머니로 돌아와요"
	var shown := 0
	for o in Runes.owned():
		var rid := String(o[0])
		if rid.begins_with("L:") and Runes.legend_skill(rid) != sid:
			continue    # 다른 스킬 전설은 안 보여요
		shown += 1
		var why := Runes.block_reason(hid, sid, slot, rid)
		var row := _card(Vector2(624, 124))
		row.name = "Pick_" + rid.replace(":", "_")
		var chip := RuneChip.new()
		chip.rid = rid
		chip.position = Vector2(8, 28)
		chip.size = Vector2(66, 66)
		row.add_child(chip)
		_label(row, Vector2(82, 4), Vector2(380, 40), "%s %s  %d개" % [Runes.grade_name(rid), Runes.name_of(rid), int(o[1])], 22, Runes.color_of(rid).darkened(0.35))
		_label(row, Vector2(82, 44), Vector2(380, 76), (Runes.desc_of(rid) + "\n" + _power(rid)) if why == "" else why, 17, COCOA if why == "" else Color(0.8, 0.3, 0.3))
		var b := Cute.button("끼우기", Vector2(140, 70), 24, Color(0.45, 0.75, 0.45))
		b.name = "Equip_" + rid.replace(":", "_")
		b.position = Vector2(470, 26)
		b.disabled = why != ""
		b.pressed.connect(func() -> void:
			if Runes.equip(hid, sid, slot, rid):
				Sound.play("build", 1.3, -2.0)
				_close())
		row.add_child(b)
	if shown == 0:
		var row := _card(Vector2(624, 104))
		_label(row, Vector2(16, 6), Vector2(600, 92), "주머니에 룬이 없어요. 서바이버에서 적이 떨어뜨린 룬을 주워 와요!", 21, COCOA.lightened(0.2))


# ------------------------------------------------------------------ 도우미

func _card(sz: Vector2) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = sz
	p.add_theme_stylebox_override("panel", Cute.round_box(Color(1.0, 0.969, 0.91), 18, Color(0.93, 0.85, 0.8), 3))
	_list.add_child(p)
	return p


func _label(parent: Control, pos: Vector2, sz: Vector2, text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(l, fs, col)
	Cute.fit_wrap(l, sz.y)    # 영어는 길어서 높이 안에 들어갈 때까지 글씨를 줄여요
	l.size = sz
	parent.add_child(l)
	return l


## 룬 그림: 등급 빛깔 동글 보석에 똘망한 눈 (전설은 금빛 왕관)
class RuneChip extends Control:
	var rid := "split:0"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Color = Runes.color_of(rid)
		var s := minf(size.x, size.y)
		var mid := size * 0.5 + Vector2(0, s * 0.06)
		var r := s * 0.36
		var pts := PackedVector2Array([mid + Vector2(0, -r * 1.35), mid + Vector2(r, -r * 0.3), mid + Vector2(r * 0.8, r * 0.6), mid + Vector2(0, r * 1.15), mid + Vector2(-r * 0.8, r * 0.6), mid + Vector2(-r, -r * 0.3)])
		draw_colored_polygon(pts, c.darkened(0.3))
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(mid + (p - mid) * 0.84)
		draw_colored_polygon(inner, c)
		draw_colored_polygon(PackedVector2Array([inner[0], inner[1], mid + Vector2(0, -r * 0.1), inner[5]]), c.lightened(0.3))
		draw_circle(mid + Vector2(-r * 0.4, -r * 0.6), r * 0.13, Color(1, 1, 1, 0.9))
		for sx in [-1.0, 1.0]:
			draw_circle(mid + Vector2(sx * r * 0.32, r * 0.15), r * 0.14, Color(0.15, 0.08, 0.06))
			draw_circle(mid + Vector2(sx * r * 0.32 - r * 0.04, r * 0.1), r * 0.05, Color.WHITE)
			draw_circle(mid + Vector2(sx * r * 0.55, r * 0.42), r * 0.1, Color(1, 0.5, 0.6, 0.6))
		if Runes.is_hard(rid):    # 어려움 전용: 빨간 뿔
			var horn := Color(0.55, 0.1, 0.75) if Runes.is_hell(rid) else Color(0.9, 0.15, 0.1)    # 지옥: 보라 뿔
			for sx in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([mid + Vector2(sx * r * 0.45, -r * 1.05), mid + Vector2(sx * r * 0.95, -r * 1.75), mid + Vector2(sx * r * 0.85, -r * 0.75)]), horn)
		if Runes.grade_of(rid) == Runes.LEGEND:
			var top := mid + Vector2(0, -r * 1.35)
			draw_colored_polygon(PackedVector2Array([top + Vector2(-r * 0.5, 0), top + Vector2(-r * 0.4, -r * 0.45), top + Vector2(-r * 0.15, -r * 0.15), top + Vector2(0, -r * 0.55), top + Vector2(r * 0.15, -r * 0.15), top + Vector2(r * 0.4, -r * 0.45), top + Vector2(r * 0.5, 0)]), Color(1, 0.85, 0.2))


## 전설 룬 별 표시: 3D풍 별 하나 + 단계 안의 개수 (노란 -> 보라 -> 무지개)
class StarMark extends Control:
	var stars := 0

	func _draw() -> void:
		var ti: Array = StarBadge.tier_of(stars)
		StarBadge.draw(self, Vector2(22, 20), 17.0, int(ti[0]))
		draw_string(FONT, Vector2(47, 28), "%s %d/5" % [Cute.t(StarBadge.tier_name(int(ti[0]))), int(ti[1])], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.45, 0.3, 0.1))
