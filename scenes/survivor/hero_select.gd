extends Control
## 캐릭터 고르기 (2026-11-28 사용자: "초반에는 약한 똥들, 똥 왕자는 똥전을 모아서 해금, 왕자 능력이 제일 좋게").
## 한 줄 = 3D 캐릭터 + 이름 + 체력·속도 + 시작 무기 + 특기 + 고르기/열기 버튼.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Icon3D := preload("res://scenes/survivor/icon3d.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const RuneUI := preload("res://scenes/survivor/rune_ui.gd")
## 캐릭터 칸에 보이는 짧은 무기 이름
const SHORT := {"sword": "검", "chain": "철퇴", "fist": "주먹", "bomb": "폭탄", "flies": "파리", "beam": "광선", "boomerang": "부메랑", "cloud": "방귀", "lightning": "번개", "thorns": "가시", "puddle": "웅덩이", "ice": "얼음"}
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const WARDROBE_SCENE := "res://scenes/survivor/wardrobe.tscn"
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")

const BG := Color(1.0, 0.969, 0.91)    # 2026-11-29 사용자 "UI 귀엽고 깔끔하게": 밝은 크림 바탕 (메뉴와 같게)
const SHELF := Color(1, 1, 1)
const CREAM := Color(0.43, 0.26, 0.17)    # 글자 (코코아색)
const GOLD := Color(1.0, 0.72, 0.3)

var coin_label: Label
var buttons: Dictionary = {}
var lv_buttons: Dictionary = {}
var skill_buttons: Dictionary = {}
var _panel: Control = null
var _panel_hero := ""
var _note: Label
var rows: Dictionary = {}


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	Sound.ensure()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	bg.queue_free()
	Cute.paper(self)
	var title := Label.new()
	title.text = "캐릭터 고르기"
	title.position = Vector2(0, 20)
	title.size = Vector2(720, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 56, Color(0.93, 0.42, 0.55), Color(1, 1, 1), 12)
	add_child(title)
	coin_label = Label.new()
	coin_label.position = Vector2(0, 88)
	coin_label.size = Vector2(720, 46)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(coin_label, 34, Color(0.88, 0.55, 0.1), Color(1, 1, 1), 8)
	add_child(coin_label)
	# 시험용 비밀 버튼 (2026-11-29 사용자 "내 캐릭터 똥전 가득 채워봐"): 똥전 글자를 빠르게 5번 톡톡 누르면 똥전이 가득 차요.
	# 구글 플레이에 올리기 전에 지워야 해요 (CHEAT_COINS = false).
	if CHEAT_COINS:
		coin_label.mouse_filter = Control.MOUSE_FILTER_STOP
		coin_label.gui_input.connect(_on_coin_tap)
	# 예전 똥 대장간에 쓴 똥전은 한 번 돌려줘요 (대장간은 빠졌어요)
	var back_coins := Save.refund_forge(_forge_costs())
	# 룬 주머니 (2026-11-30): 모은 룬 보기, 합치기, 룬 확률
	var bag := Cute.button("룬 주머니", Vector2(160, 46), 22, Color(0.55, 0.6, 0.95))
	bag.name = "Btn_룬주머니"
	bag.position = Vector2(548, 88)
	bag.pressed.connect(func() -> void:
		Sound.play("click", 1.1, -6.0)
		RuneUI.open(self, "bag"))
	add_child(bag)
	var y := 140.0
	for id in Rules.HEROES:
		_row(String(id), Vector2(16, y))
		y += 160.0
	var play := Cute.button("시작!", Vector2(400, 90), 36, Color(1, 0.72, 0.25))
	play.name = "Btn_시작"
	play.position = Vector2(16, 1110 + 60)
	play.position.y = 1110 + 50
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file(SURVIVOR_SCENE))
	add_child(play)
	var back := Cute.button("뒤로", Vector2(270, 90), 32, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(434, 1160)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(SELECT_SCENE))
	add_child(back)
	_note = Label.new()
	_note.position = Vector2(0, 1110)
	_note.size = Vector2(720, 44)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(_note, 24, Color(0.2, 0.6, 0.25), Color(1, 1, 1), 6)
	add_child(_note)
	if back_coins > 0:
		_note.text = "똥 대장간이 없어져서 똥전 %d을 돌려받았어요!" % back_coins
	else:
		_note.text = "똥전으로 캐릭터마다 따로 강하게 할 수 있어요"
	_refresh()


func _forge_costs() -> Dictionary:
	var out := {}
	for id in Rules.FORGE:
		out[id] = int(Rules.FORGE[id].cost)
	return out


func _row(id: String, pos: Vector2) -> void:
	var row := HeroRow.new()
	row.id = id
	row.position = pos
	row.size = Vector2(688, 150)
	add_child(row)
	# 2026-11-30 주인님 "옷장도 겹쳐": 캐릭터 그림은 옷장 단추 위 칸에만 (단추가 얼굴을 가리지 않게)
	row.add_child(_hero_view(id, Vector2(150, 110)))
	var b := Cute.button("", Vector2(150, 48), 24, GOLD)
	b.name = "Hero_" + id
	b.position = Vector2(528, 98)
	b.pressed.connect(_pick.bind(id))
	row.add_child(b)
	buttons[id] = b
	# 강하게: 이 캐릭터만 Lv이 올라요
	var up := Cute.button("", Vector2(150, 48), 18, Color(0.55, 0.8, 0.45))
	up.name = "Up_" + id
	up.position = Vector2(528, 2)
	up.pressed.connect(_level_up.bind(id))
	row.add_child(up)
	lv_buttons[id] = up
	# 스킬 강화: 이 캐릭터 스킬마다 따로 (2026-11-29 사용자)
	var sk := Cute.button("스킬 강화", Vector2(150, 44), 22, Color(0.5, 0.7, 1.0))
	sk.name = "Skill_" + id
	sk.position = Vector2(528, 52)
	sk.pressed.connect(_open_skills.bind(id))
	row.add_child(sk)
	skill_buttons[id] = sk
	# 옷장: 스킬 강화처럼 이 캐릭터마다 따로 (2026-11-29 사용자 "서로의 옷장 따로 스킬처럼")
	var wd := Cute.button("옷장", Vector2(142, 36), 20, Color(0.75, 0.55, 0.85))
	wd.name = "Wardrobe_" + id
	wd.position = Vector2(4, 112)
	wd.pressed.connect(_open_wardrobe.bind(id))
	row.add_child(wd)
	rows[id] = row


## 캐릭터 3D 미리보기 (살짝 좌우로 돌아요)
func _hero_view(id: String, size: Vector2) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size = size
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
	cam.fov = 25.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 5.6), Vector3(0, 0.98, 0), Vector3.UP)
	var hero := HeroModels.make(id)
	hero.set_meta("spin", true)
	vp.add_child(hero)
	var tw := hero.create_tween().set_loops()
	tw.tween_property(hero, "rotation:y", 0.3, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hero, "rotation:y", -0.3, 1.8).set_trans(Tween.TRANS_SINE)
	return box


const CHEAT_COINS := true
const CHEAT_FULL := 9999999
var _coin_taps: Array = []


func _on_coin_tap(ev: InputEvent) -> void:
	# 마우스 누름도 터치로 바뀌어 들어와요 (emulate_touch_from_mouse), 그래서 터치만 세요
	if not (ev is InputEventScreenTouch and ev.pressed):
		return
	var now := Time.get_ticks_msec()
	_coin_taps.append(now)
	_coin_taps = _coin_taps.filter(func(t): return now - int(t) < 2000)
	if _coin_taps.size() >= 5:
		_coin_taps.clear()
		Save.set_value("coins", maxi(CHEAT_FULL, Save.survivor_coins()), "survivor")
		Runes.cheat_fill(Save.survivor_hero())
		_note.text = "시험용: 똥전과 룬을 가득 채웠어요!"
		_refresh()


func _cost(id: String) -> int:
	return int(Rules.HEROES[id].cost)


func _refresh() -> void:
	coin_label.text = "똥전 %d" % Save.survivor_coins()
	var cur := Save.survivor_hero()
	for id in buttons:
		var b: Button = buttons[id]
		var row: HeroRow = rows[id]
		var open := Save.hero_unlocked(id, _cost(id))
		row.locked = not open
		row.level = Save.hero_level(id)
		var up: Button = lv_buttons[id]
		var lv := Save.hero_level(id)
		up.visible = open
		skill_buttons[id].visible = open
		if lv >= Rules.HERO_LV_MAX:
			up.text = "Lv %d 최고!" % lv
			up.disabled = true
		else:
			up.text = "강하게 Lv%d\n%d 똥전" % [lv + 1, Rules.hero_lv_cost(lv)]
			up.disabled = Save.survivor_coins() < Rules.hero_lv_cost(lv)
		row.chosen = id == cur
		row.queue_redraw()
		if not open:
			b.text = "%d 똥전" % _cost(id)
			b.disabled = Save.survivor_coins() < _cost(id)
		elif id == cur:
			b.text = "골랐어요"
			b.disabled = true
		else:
			b.text = "고르기"
			b.disabled = false


func _level_up(id: String) -> void:
	var lv := Save.hero_level(id)
	if lv >= Rules.HERO_LV_MAX or not Save.level_up_hero(id, Rules.hero_lv_cost(lv)):
		Sound.play("hurt", 1.3, -6.0)
		return
	Sound.play("build", 1.1, -2.0)
	Sound.play("coin", 1.2, -6.0)
	_note.text = "%s Lv %d! %s" % [String(Rules.HEROES[id].name), lv + 1, Rules.growth_text(id)]
	var row: Control = rows[id]
	var tw := row.create_tween()
	tw.tween_property(row, "scale", Vector2(1.03, 1.03), 0.08)
	tw.tween_property(row, "scale", Vector2.ONE, 0.12)
	_refresh()


## 스킬 강화 창: 이 캐릭터가 얻는 스킬마다 Lv 0~5, Lv마다 그 스킬 피해 +15%
func _open_skills(id: String) -> void:
	if _panel:
		_panel.queue_free()
	_panel_hero = id
	Sound.play("click", 1.1, -6.0)
	var root := Control.new()
	root.name = "SkillPanel"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_panel = root
	var dim := ColorRect.new()
	dim.color = Color(0.2, 0.12, 0.2, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var box := Panel.new()
	box.position = Vector2(24, 120)
	box.size = Vector2(672, 1020)
	var sb := StyleBoxFlat.new()
	sb.bg_color = SHELF
	sb.set_corner_radius_all(22)
	sb.border_color = GOLD
	sb.set_border_width_all(5)
	box.add_theme_stylebox_override("panel", sb)
	root.add_child(box)
	var title := Label.new()
	title.text = "%s 스킬 강화" % String(Rules.HEROES[id].name)
	title.position = Vector2(0, 14)
	title.size = Vector2(672, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 40, Color(0.93, 0.42, 0.55), Color(1, 1, 1), 10)
	box.add_child(title)
	var sub := Label.new()
	sub.name = "Coins"
	sub.position = Vector2(0, 70)
	sub.size = Vector2(672, 36)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(sub, 24, Color(0.88, 0.55, 0.1), Color(1, 1, 1), 6)
	box.add_child(sub)
	var kit: Array = Rules.kit_of(id)
	var rh: float = minf(123.0, 740.0 / kit.size())
	for i in kit.size():
		var sid := String(kit[i])
		var y := 112.0 + i * rh
		# 스킬 3D 그림 (2026-11-29 사용자: "스킬 강화창에 스킬 이미지도 넣어")
		var ic := rh - 8.0
		var icon := Icon3D.make_view(sid, Vector2(ic, ic), 0.5)
		icon.name = "Icon_" + sid
		icon.position = Vector2(12, y + 2)
		box.add_child(icon)
		var nm := Label.new()
		nm.name = "Name_" + sid
		nm.position = Vector2(16 + ic, y)
		nm.size = Vector2(404 - ic, rh - 6)
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Cute.style_label(nm, 18 if rh > 90 else 16, CREAM, Color(1, 1, 1), 5)
		box.add_child(nm)
		# 룬 칸 (2026-11-30): 칸 1개, 강화 Lv10이면 하나 더
		var sh := (rh - 16.0) / 2.0
		for k in 2:
			var rb := Cute.button("", Vector2(112, sh), 15, Color(0.75, 0.75, 0.8))
			rb.name = "Rune_%s_%d" % [sid, k]
			rb.position = Vector2(412, y + 2 + k * (sh + 4.0))
			rb.size = Vector2(112, sh)
			rb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rb.pressed.connect(_open_rune_slot.bind(sid, k))
			box.add_child(rb)
		var b := Cute.button("", Vector2(132, rh - 12), 21 if rh > 90 else 18, Color(0.5, 0.7, 1.0))
		b.name = "SkUp_" + sid
		b.position = Vector2(530, y + 3)
		b.pressed.connect(_skill_up.bind(sid))
		box.add_child(b)
	var bag := Cute.button("룬 주머니", Vector2(200, 80), 26, Color(0.55, 0.6, 0.95))
	bag.name = "Btn_룬주머니"
	bag.position = Vector2(18, 870)
	bag.pressed.connect(func() -> void:
		Sound.play("click", 1.1, -6.0)
		RuneUI.open(self, "bag").closed.connect(_refresh_skills))
	box.add_child(bag)
	var odds := Cute.button("룬 확률", Vector2(200, 80), 26, Color(0.55, 0.6, 0.95))
	odds.name = "Btn_룬확률"
	odds.position = Vector2(454, 870)
	odds.pressed.connect(func() -> void:
		Sound.play("click", 1.1, -6.0)
		RuneUI.open(self, "odds"))
	box.add_child(odds)
	var close := Cute.button("닫기", Vector2(200, 80), 32, Cute.CARAMEL)
	close.name = "Btn_닫기"
	close.position = Vector2(236, 870)
	close.pressed.connect(func() -> void:
		Sound.play("click", 0.9, -6.0)
		_panel.queue_free()
		_panel = null
		_refresh())
	box.add_child(close)
	move_child(_note, -1)    # 강화 알림 글자는 창 위에 보여요
	_note.text = "스킬마다 똥전으로 강화해요"
	_refresh_skills()


func _refresh_skills() -> void:
	if _panel == null:
		return
	var box: Node = _panel.get_child(1)
	(box.get_node("Coins") as Label).text = "똥전 %d   (강화 Lv마다 그 스킬 피해 +%d%%)" % [Save.survivor_coins(), roundi(Rules.SKILL_DMG_PER * 100.0)]
	for sid in Rules.kit_of(_panel_hero):
		var lv := Save.skill_level(_panel_hero, String(sid))
		var nm: Label = box.get_node("Name_" + String(sid))
		# 전투력은 스킬 피해 공식으로 계산 (판 기록이 없어도 0이 아니에요, 2026-11-29 사용자)
		var rp := Runes.power_pct(_panel_hero, String(sid))
		var power := Rules.skill_power(String(sid), lv) * (100 + rp) / 100    # 끼운 룬도 전투력에 더해요
		var best_t := "한 방 피해 %d (피해 +%d%%)" % [Rules.skill_hit(String(sid), lv), roundi(lv * Rules.SKILL_DMG_PER * 100.0)]
		if rp > 0:
			best_t += "\n룬 전투력 +%d%%" % rp
		for k in 2:
			var rb: Button = box.get_node("Rune_%s_%d" % [String(sid), k])
			var rid := Runes.equipped(_panel_hero, String(sid), k)
			if k >= Runes.slots(_panel_hero, String(sid)):
				rb.text = "Lv%d 열림" % Runes.SLOT2_LV
				Cute.style_button(rb, Cute.LOCKED, 17)
			elif rid == "":
				rb.text = "룬 +"
				Cute.style_button(rb, Color(0.72, 0.72, 0.78), 19)
			else:
				rb.text = Runes.short_of(rid)
				Cute.style_button(rb, Runes.color_of(rid), 17 if Runes.short_of(rid).length() <= 5 else 14)
		nm.text = "%s\n★ 전투력 %s · 강화 Lv %d/%d\n%s" % [Rules.weapon_name_for(_panel_hero, String(sid)), _comma(power), lv, Rules.SKILL_LV_MAX, best_t]
		var b: Button = box.get_node("SkUp_" + String(sid))
		if lv >= Rules.SKILL_LV_MAX:
			b.text = "최고!"
			b.disabled = true
		else:
			b.text = "강화\n%s 똥전" % _comma(Rules.skill_cost_of(_panel_hero, lv))
			b.disabled = Save.survivor_coins() < Rules.skill_cost_of(_panel_hero, lv)


## 룬 칸을 누르면: 끼울 룬 고르기 (잠긴 칸이면 알려 줘요)
func _open_rune_slot(sid: String, k: int) -> void:
	if k >= Runes.slots(_panel_hero, sid):
		Sound.play("hurt", 1.3, -6.0)
		_note.text = "두 번째 룬 칸은 그 스킬 강화 Lv%d에 열려요" % Runes.SLOT2_LV
		return
	Sound.play("click", 1.1, -6.0)
	RuneUI.open(self, "pick", _panel_hero, sid, k).closed.connect(_refresh_skills)


## 똥 옷장을 이 창 위에 띄워요 (캐릭터 고르기에서 바로 옷을 골라요)
func _open_wardrobe(hid: String) -> void:
	var w: Control = load(WARDROBE_SCENE).instantiate()
	w.overlay = true
	w.target_hero = hid
	w.closed.connect(_refresh)
	w.switch_hero.connect(func(to: String) -> void:
		w.queue_free()
		_open_wardrobe(to))
	add_child(w)


## 숫자에 쉼표 (12345 → 12,345)
func _comma(n: int) -> String:
	var t := str(n)
	var out := ""
	var cnt := 0
	for i in range(t.length() - 1, -1, -1):
		out = t[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			out = "," + out
	return out


func _skill_up(sid: String) -> void:
	var lv := Save.skill_level(_panel_hero, sid)
	if lv >= Rules.SKILL_LV_MAX or not Save.level_up_skill(_panel_hero, sid, Rules.skill_cost_of(_panel_hero, lv)):
		Sound.play("hurt", 1.3, -6.0)
		return
	Sound.play("build", 1.2, -2.0)
	Sound.play("coin", 1.2, -6.0)
	var before := Rules.skill_power(sid, lv)
	var after := Rules.skill_power(sid, lv + 1)
	_note.text = "%s 강화! 전투력 %s → %s" % [Rules.weapon_name_for(_panel_hero, sid), _comma(before), _comma(after)]
	_refresh_skills()
	coin_label.text = "똥전 %d" % Save.survivor_coins()


func _pick(id: String) -> void:
	if not Save.hero_unlocked(id, _cost(id)):
		if not Save.unlock_hero(id, _cost(id)):
			Sound.play("hurt", 1.3, -6.0)
			return
		Sound.play("win", 1.0, -2.0)
	Sound.play("fart", randf_range(0.9, 1.2), -4.0)
	Save.set_survivor_hero(id)
	_refresh()


class HeroRow extends Control:
	var id := ""
	var locked := false
	var chosen := false
	var level := 1

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = SHELF if not chosen else SHELF.lerp(GOLD, 0.25)
		sb.set_corner_radius_all(16)
		sb.border_color = GOLD if chosen else Color(0.93, 0.85, 0.8)
		sb.set_border_width_all(4 if chosen else 3)
		sb.shadow_color = Color(0.4, 0.2, 0.2, 0.15)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 4)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var h: Dictionary = Rules.HEROES[id]
		var x := 158.0
		var name_col := CREAM if not locked else CREAM.darkened(0.4)
		# 이름은 크게, 괄호(원래 종류)는 작게 붙여요. 체력은 둘째 줄로 내려서 겹치지 않게 (2026-11-29 사용자: "글자가 겹친다")
		var full_name := String(h.name)
		var cut := full_name.find(" (")
		var main_name := full_name if cut < 0 else full_name.substr(0, cut)
		var kind_name := "" if cut < 0 else full_name.substr(cut + 1)
		draw_string_outline(FONT, Vector2(x, 42), main_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 6, Color(1, 1, 1))
		draw_string(FONT, Vector2(x, 42), main_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, name_col)
		var kw := FONT.get_string_size(main_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		if kind_name != "":
			draw_string(FONT, Vector2(x + kw + 6, 42), kind_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, CREAM.darkened(0.25))
			kw += FONT.get_string_size(kind_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 6
		if not locked:
			draw_string(FONT, Vector2(x + kw + 8, 42), "Lv%d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.25, 0.65, 0.25))
		var wname: String = Rules.weapon_name_for(id, String(h.weapon))
		var lv_hp := float(Rules.HERO_GROWTH.get(id, {}).get("hp", 0.0)) * (level - 1)
		draw_string(FONT, Vector2(x, 68), "체력 %d  이동 %d%%" % [int(float(h.hp) + lv_hp), int(float(h.speed) * 100.0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CREAM.darkened(0.2))
		draw_string(FONT, Vector2(x, 92), "무기: %s · 각성: %s" % [wname, Rules.GOD_INFO[id].name], HORIZONTAL_ALIGNMENT_LEFT, 380, 20, Color(0.85, 0.45, 0.1))
		draw_string(FONT, Vector2(x, 116), String(h.skill), HORIZONTAL_ALIGNMENT_LEFT, 360, 21, Color(0.2, 0.55, 0.5))
		# 레벨업에서 나오는 무기 (캐릭터마다 달라요)
		if Rules.HERO_KITS.has(id):
			var names: Array = []
			for w in Rules.HERO_KITS[id]:
				names.append(Rules.weapon_name_for(id, String(w)))
			draw_string(FONT, Vector2(x, 142), "얻는 무기: " + " · ".join(names), HORIZONTAL_ALIGNMENT_LEFT, 362, 17, CREAM.darkened(0.3))
		else:
			draw_string(FONT, Vector2(x, 138), "얻는 무기: 12개 전부!", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.88, 0.55, 0.1))
		if locked:
			draw_string(FONT, Vector2(538, 50), "잠겨 있어요", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.88, 0.32, 0.32))
