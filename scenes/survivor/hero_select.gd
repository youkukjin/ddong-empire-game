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
const Remote := preload("res://scripts/remote_config.gd")
const CharmUI := preload("res://scenes/survivor/charm_ui.gd")
const SkinUI := preload("res://scenes/survivor/skin_ui.gd")
const Skins := preload("res://scripts/skins.gd")
## 캐릭터 칸에 보이는 짧은 무기 이름
const SHORT := {"sword": "검", "chain": "철퇴", "fist": "주먹", "bomb": "폭탄", "flies": "파리", "beam": "광선", "boomerang": "부메랑", "cloud": "방귀", "lightning": "번개", "thorns": "가시", "puddle": "웅덩이", "ice": "얼음", "headbutt": "박치기"}
const Stamina := preload("res://scripts/stamina.gd")
const StaminaBadge := preload("res://scripts/stamina_badge.gd")
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const RAID_SCENE := "res://scenes/survivor/raid_select.tscn"
const TOWER_SCENE := "res://scenes/survivor/tower_select.tscn"
const ODD_SCENE := "res://scenes/survivor/odd_select.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const WARDROBE_SCENE := "res://scenes/survivor/wardrobe.tscn"
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")
const TOP_H := 198.0    # 줄 윗부분(그림·이름·단추). 그 아래는 능력치 칸
const STAT_H := 220.0    # 전투력 줄 + 강한 곳 알약 줄 + 능력치 타일 2줄 (2026-12-23)
const BTN_H := 362.0    # 맨 아래 큰 단추 줄 (스킬 강화·옷장·부적, 2026-12-11 주인님 "크기를 키우고")
const ROW_H := TOP_H + STAT_H + BTN_H
const HeroStats := preload("res://scenes/survivor/hero_stats.gd")

const BG := Color(1.0, 0.969, 0.91)    # 2026-11-29 사용자 "UI 귀엽고 깔끔하게": 밝은 크림 바탕 (메뉴와 같게)
const MenuBackdrop := preload("res://scripts/art/menu_backdrop.gd")
const SHELF := Color(1, 1, 1)
const CREAM := Color(0.43, 0.26, 0.17)    # 글자 (코코아색)
const GOLD := Color(1.0, 0.72, 0.3)

var coin_label: Label
var buttons: Dictionary = {}
var lv_buttons: Dictionary = {}
var skill_buttons: Dictionary = {}
var rune_labels: Dictionary = {}
var rune_buttons: Dictionary = {}    # {영웅 id: {"스킬_칸": Button}}
var chip_buttons: Dictionary = {}    # 카드 위에서 바로 스킬 레벨업 (2026-12-11 주인님 "스킬레벨업도 넣어"): {영웅 id: {스킬 id: Button}}
var _panel: Control = null
var _panel_hero := ""
var _note: Label
var _off_y := 0.0    # 긴 폰에서 ScreenMode.fit이 가운데로 내린 만큼. 알림 글자 자리를 옮길 때 같이 더해요
const NOTE_Y := 1110.0          # 알림 글자: 목록 아래, 시작 버튼 위
const NOTE_Y_PANEL := 1168.0    # 스킬 강화 창이 열렸을 때
var rows: Dictionary = {}
var _list: Control
var _scroll: ScrollContainer
var _ring: Node3D    # 뒤에서 빙 둘러선 영웅들 (2026-12-11 주인님 "뒤쪽에 다른 캐릭들이 원형 3D로 대기")
const RING_R := 3.3
const RING_H := 180.0    # 위쪽 원형 무대 높이 (2026-12-11 주인님 "둥글게 서 있는 캐릭터들이 위쪽으로")
var _page_label: Label


func _page() -> int:
	return clampi(roundi(float(_scroll.scroll_horizontal) / 720.0), 0, Rules.HEROES.size() - 1)


func _snap() -> void:
	_go_page(_page())


func _step(d: int) -> void:
	var n := Rules.HEROES.size()
	_go_page(posmod(_page() + d, n))    # 끝에서 ▶ → 첫 영웅(쪼꼬미), 첫 영웅에서 ◀ → 마지막


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_RIGHT:
			_step(1)
		elif e.keycode == KEY_LEFT:
			_step(-1)


func _go_page(i: int, anim := true) -> void:
	i = clampi(i, 0, Rules.HEROES.size() - 1)
	if anim:
		create_tween().tween_property(_scroll, "scroll_horizontal", i * 720, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_scroll.scroll_horizontal = i * 720
	_page_label.text = "%d / %d" % [i + 1, Rules.HEROES.size()]


var _from_raid := false
var _from_tower := false
var _from_odd := false

func _ready() -> void:
	_from_raid = Rules.from_raid
	_from_tower = Rules.from_tower
	_from_odd = Rules.from_odd
	Rules.from_odd = false
	Rules.from_tower = false
	Rules.from_raid = false
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	_off_y = ScreenMode.extra(get_tree()).y * 0.5
	Sound.ensure()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	bg.queue_free()
	add_child(MenuBackdrop.new())
	var title := Label.new()
	title.text = "캐릭터 고르기"
	title.position = Vector2(200, 20)    # 왼쪽 위 스테미나 자리 비우려고 오른쪽으로 40
	title.size = Vector2(400, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 56, Color(0.93, 0.42, 0.55), Color(1, 1, 1), 12)
	Cute.fit_width(title, 400)
	add_child(title)
	coin_label = Label.new()
	coin_label.position = Vector2(40, 88)
	coin_label.size = Vector2(720, 46)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(coin_label, 34, Color(0.88, 0.55, 0.1), Color(1, 1, 1), 8)
	add_child(coin_label)
	# 예전 똥 대장간에 쓴 똥전은 한 번 돌려줘요 (대장간은 빠졌어요)
	var back_coins := Save.refund_forge(_forge_costs())
	Runes.migrate_banana_to_flies()    # 쌩쌩이 바나나 → 파리 떼 (강화·룬 옮기기, 한 번만)
	# 룬 주머니 (2026-11-30): 모은 룬 보기, 합치기, 룬 확률
	var bag := Cute.button("룬 주머니", Vector2(196, 60), 28, Color(0.55, 0.6, 0.95))
	bag.name = "Btn_룬주머니"
	bag.position = Vector2(512, 80)
	bag.pressed.connect(func() -> void:
		Sound.play("click", 1.1, -6.0)
		RuneUI.open(self, "bag"))
	add_child(bag)
	# 2026-11-30 주인님 "글씨가 너무 작다": 글씨를 키운 만큼 줄을 높이고, 캐릭터 목록은 위아래로 밀어 봐요
	var scroll := ScrollContainer.new()
	scroll.name = "HeroList"
	scroll.position = Vector2(0, RING_H + 138.0)
	scroll.size = Vector2(720, 966)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER    # 옆으로 한 장씩 넘겨요 (2026-12-11 주인님 "옆으로 해줘")
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll = scroll
	add_child(scroll)
	_list = Control.new()
	_list.custom_minimum_size = Vector2(Rules.HEROES.size() * 720.0, ROW_H + 10.0)
	scroll.add_child(_list)
	var x := 16.0
	for id in Rules.HEROES:
		_row(String(id), Vector2(x, 4.0))
		x += 720.0
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	Cute.touch_scroll(_list)    # 손가락으로 끌어 목록 밀기
	scroll.scroll_ended.connect(_snap)
	_build_ring()
	_page_label = Label.new()
	_page_label.position = Vector2(16, 90)
	_page_label.size = Vector2(200, 40)
	Cute.style_label(_page_label, 26, Color(0.43, 0.26, 0.17), Color(1, 1, 1), 6)
	add_child(_page_label)
	for d in [-1, 1]:
		var ab := Cute.button("◀" if d < 0 else "▶", Vector2(70, 56), 28, Color(0.55, 0.6, 0.95))
		ab.name = "Page_%s" % ("prev" if d < 0 else "next")
		ab.position = Vector2(16 if d < 0 else 634, 134.0 + RING_H * 0.5 - 28.0)
		ab.pressed.connect(func() -> void: _step(d))
		add_child(ab)
	_go_page.call_deferred(Rules.HEROES.keys().find(Save.survivor_hero()), false)
	var play := Cute.button("시작!", Vector2(380, 90), 36, Color(1, 0.72, 0.25))
	play.name = "Btn_시작"
	play.position = Vector2(16, 1110 + 60)
	play.position.y = 1110 + 50
	play.pressed.connect(func() -> void:
		if _from_odd:
			get_tree().change_scene_to_file(ODD_SCENE)    # 황당 규칙 창에서 왔으면 캐릭터만 바꾸고 돌아가요
			return
		if _from_tower:
			get_tree().change_scene_to_file(TOWER_SCENE)    # 탑 창에서 왔으면 캐릭터만 바꾸고 돌아가요
			return
		if _from_raid:
			get_tree().change_scene_to_file(RAID_SCENE)    # 레이드 창에서 왔으면 캐릭터만 바꾸고 돌아가요
			return
		Stamina.gate(self, func() -> void: get_tree().change_scene_to_file(SURVIVOR_SCENE)))
	add_child(play)
	var stam := StaminaBadge.make(Vector2(8, 8))
	stam.scale = Vector2(0.8, 0.8)
	add_child(stam)    # 스테미나는 위쪽 (2026-12-13 주인님 "다른 게임들처럼")
	var back := Cute.button("뒤로", Vector2(190, 90), 32, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(514, 1160)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(ODD_SCENE if _from_odd else TOWER_SCENE if _from_tower else (RAID_SCENE if _from_raid else SELECT_SCENE)))
	add_child(back)
	_note = Label.new()
	_note.position = Vector2(0, NOTE_Y)    # 긴 폰에서는 ScreenMode.fit이 _off_y만큼 내려 줘요
	_note.size = Vector2(720, 44)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(_note, 24, Color(0.2, 0.6, 0.25), Color(1, 1, 1), 6)
	add_child(_note)
	if back_coins > 0:
		_note.text = "똥 대장간이 없어져서 똥전 %d을 돌려받았어요!" % back_coins
	else:
		_note.text = "스킬 아래 보석 칸에 룬을 끼워요 (숫자 = 열리는 스킬 Lv)"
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
	row.size = Vector2(688, ROW_H)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(row)
	# 2026-11-30 주인님 "옷장도 겹쳐": 캐릭터 그림은 옷장 단추 위 칸에만 (단추가 얼굴을 가리지 않게)
	row.add_child(_hero_view(id, Vector2(150, 128)))
	var b := Cute.button("", Vector2(172, 58), 24, GOLD)
	b.name = "Hero_" + id
	b.position = Vector2(510, TOP_H - 62.0)
	b.pressed.connect(_pick.bind(id))
	row.add_child(b)
	buttons[id] = b
	# 강하게: 이 캐릭터만 Lv이 올라요
	var up := Cute.button("", Vector2(176, 78), 24, Color(0.45, 0.78, 0.4))
	up.name = "Up_" + id
	up.position = Vector2(506, 6)    # 2026-12-11 주인님 "강하게는 위쪽 골랐어요 옆으로"
	up.pressed.connect(_level_up.bind(id))
	row.add_child(up)
	lv_buttons[id] = up
	# 스킬 강화: 이 캐릭터 스킬마다 따로 (2026-11-29 사용자)
	var by := TOP_H + STAT_H + 274.0
	var kit: Array = Rules.kit_of(id)
	chip_buttons[id] = {}
	rune_buttons[id] = {}
	# 2026-12-11 주인님 "획기적으로 한눈에": 스킬마다 3D 그림 타일(누르면 레벨업) + 그 아래 보석 모양 룬 칸 3개
	for ci in mini(kit.size(), 6):
		var sid := String(kit[ci])
		var cx := 12.0 + (ci % 3) * 226.0
		var cy := TOP_H + STAT_H + 2.0 + (ci / 3) * 134.0
		var tile := SkillTile.new()
		tile.name = "Chip_%s_%s" % [id, sid]
		tile.hid = id
		tile.sid = sid
		tile.position = Vector2(cx, cy)
		tile.size = Vector2(212, 84)
		tile.pressed.connect(_chip_up.bind(id, sid))
		row.add_child(tile)
		chip_buttons[id][sid] = tile
		var rl := Label.new()
		rl.text = "룬"
		rl.position = Vector2(cx + 2.0, cy + 88.0)
		rl.size = Vector2(46, 40)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Cute.style_label(rl, 24, Color(0.55, 0.38, 0.92), Color(1, 1, 1), 6)
		row.add_child(rl)
		Cute.fit_width(rl, 44.0, 0.55)
		rune_labels[id + "_" + sid] = rl
		for k in Runes.SLOT_COUNT:
			var gem := RuneGem.new()
			gem.name = "Rune_%s_%s_%d" % [id, sid, k]
			gem.position = Vector2(cx + 50.0 + k * 54.0, cy + 86.0)
			gem.size = Vector2(50, 44)
			gem.pressed.connect(_chip_rune.bind(id, sid, k))
			row.add_child(gem)
			rune_buttons[id][sid + "_" + str(k)] = gem
	# 버튼 줄: 스킬 강화·옷장·부적(+모양). 모양(스킨)이 되는 영웅은 4칸, 아니면 3칸
	var four := Skins.on() and Skins.supports(id)
	var bw := 154.0 if four else 212.0
	var gap := 10.0 if four else 14.0
	var fs := 26 if four else 28
	var sk := Cute.button("스킬 강화", Vector2(bw, 80), fs, Color(0.5, 0.7, 1.0))
	sk.name = "Skill_" + id
	sk.position = Vector2(12, by)
	sk.pressed.connect(_open_skills.bind(id))
	row.add_child(sk)
	skill_buttons[id] = sk
	var slot := 1
	# 옷장: 스킬 강화처럼 이 캐릭터마다 따로 (2026-11-29 사용자 "서로의 옷장 따로 스킬처럼")
	var wd := Cute.button("옷장", Vector2(bw, 80), fs, Color(0.75, 0.55, 0.85))
	wd.name = "Wardrobe_" + id
	wd.position = Vector2(12 + slot * (bw + gap), by)
	wd.pressed.connect(_open_wardrobe.bind(id))
	row.add_child(wd)
	slot += 1
	# 부적: 캐릭터마다 한 개 (2026-12-06 주인님). 미션을 깬 부적만 끼워요
	if Remote.on("charms"):
		var cb := Cute.button("부적", Vector2(bw, 80), fs, Color(1.0, 0.75, 0.35))
		cb.name = "Charm_" + id
		cb.position = Vector2(12 + slot * (bw + gap), by)
		cb.pressed.connect(_open_charm.bind(id))
		row.add_child(cb)
		slot += 1
	# 모양(스킨): 수집한 몸 색·장식을 여기서 바로 입혀요 (2026-12-15 오빠)
	if four:
		var mb := Cute.button("모양", Vector2(bw, 80), fs, Color(0.4, 0.8, 0.7))
		mb.name = "Skin_" + id
		mb.position = Vector2(12 + slot * (bw + gap), by)
		mb.pressed.connect(_open_skin.bind(id))
		row.add_child(mb)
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
	if id == "ddonggun":    # 키가 크고 팔이 넓어서 조금 멀리서 봐야 머리·파리·주먹이 안 잘려요
		cam.look_at_from_position(Vector3(0.1, 2.0, 8.6), Vector3(0.1, 1.42, 0), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(0, 1.6, 5.6), Vector3(0, 0.98, 0), Vector3.UP)
	var hero := HeroModels.make_dressed(id)
	hero.set_meta("spin", true)
	_mute_bubbles(hero)
	vp.add_child(hero)
	var tw := hero.create_tween().set_loops()
	tw.tween_property(hero, "rotation:y", 0.3, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hero, "rotation:y", -0.3, 1.8).set_trans(Tween.TRANS_SINE)
	return box


func _stage_ok(id: String) -> bool:
	return Rules.hero_stage_ok(id, Save.survivor_stages_open(), Save.hero_unlocked(id, _cost(id)))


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
		var hst := Save.hero_star(id)
		if lv >= Rules.HERO_LV_MAX and hst < Rules.HERO_STAR_MAX:
			up.text = Cute.t("초월 ★%d\n%d 똥전") % [hst + 1, Rules.hero_star_cost(hst)]
			up.disabled = Save.survivor_coins() < Rules.hero_star_cost(hst)
		elif lv >= Rules.HERO_LV_MAX:
			up.text = Cute.t("Lv %d ★%d 최고!") % [lv, hst]
			up.disabled = true
		else:
			up.text = "강하게 Lv%d\n%d 똥전" % [lv + 1, Rules.hero_lv_cost(lv)]
			up.disabled = Save.survivor_coins() < Rules.hero_lv_cost(lv)
		row.chosen = id == cur
		row.st = HeroStats.of(id)
		for sid in chip_buttons.get(id, {}):
			var tile: SkillTile = chip_buttons[id][sid]
			var slv := Save.skill_level(id, String(sid))
			tile.visible = open
			rune_labels[id + "_" + String(sid)].visible = open
			tile.lv = slv
			tile.cost = Rules.skill_cost_of(id, slv)
			tile.maxed = slv >= Rules.SKILL_LV_MAX
			tile.star = Save.skill_star(id, String(sid))
			if tile.maxed:
				tile.cost = Rules.skill_star_cost(tile.star)
				tile.can = tile.star < Rules.SKILL_STAR_MAX and Save.survivor_coins() >= tile.cost
			else:
				tile.can = Save.survivor_coins() >= tile.cost
			tile.queue_redraw()
			for k in Runes.SLOT_COUNT:
				var gem: RuneGem = rune_buttons[id][String(sid) + "_" + str(k)]
				gem.visible = open
				gem.locked = not Runes.is_open(id, String(sid), k)
				gem.need = int(Runes.SLOT_LVS[k])
				var rid := Runes.equipped(id, String(sid), k)
				gem.filled = rid != ""
				gem.col = Runes.color_of(rid) if rid != "" else Color(0.6, 0.45, 0.95)
				gem.queue_redraw()
		row.queue_redraw()
		if not open:
			if _stage_ok(id):
				b.text = "%d 똥전" % _cost(id)
				b.disabled = Save.survivor_coins() < _cost(id)
			else:
				b.text = "무대 %d 클리어\n+ %d 똥전" % [Rules.hero_need_stage(id), _cost(id)]
				b.disabled = true
		elif id == cur:
			b.text = "골랐어요"
			b.disabled = true
		else:
			b.text = "고르기"
			b.disabled = false


func _level_up(id: String) -> void:
	var lv := Save.hero_level(id)
	if lv >= Rules.HERO_LV_MAX:    # 초월 (2026-12-13)
		var hs := Save.hero_star(id)
		if hs >= Rules.HERO_STAR_MAX or not Save.star_up_hero(id, Rules.hero_star_cost(hs)):
			Sound.play("hurt", 1.3, -6.0)
			return
		Sound.play("build", 1.0, -2.0)
		Sound.play("coin", 1.2, -6.0)
		_note.text = Cute.t("%s 초월 ★%d! 체력·공격 +%d%%") % [Cute.t(String(Rules.HEROES[id].name)), hs + 1, roundi(Remote.num("star_hero") * 100.0 * (hs + 1))] + (Cute.t("  몸에 금빛이 감돌아요") if hs + 1 >= 3 else "")
		_refresh()
		return
	if not Save.level_up_hero(id, Rules.hero_lv_cost(lv)):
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
	# 2026-11-30 주인님 "글씨가 너무 작다": 창을 위아래로 넓혀 큰 글씨가 들어가게
	box.position = Vector2(24, 40)
	box.size = Vector2(672, 1200)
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
	var rh: float = minf(150.0, 900.0 / kit.size())
	for i in kit.size():
		var sid := String(kit[i])
		var y := 112.0 + i * rh
		# 스킬마다 따로 칸(카드)으로 묶어서 어디까지가 한 스킬인지 보이게 (2026-12-23 UI 정리)
		var card := Panel.new()
		card.name = "Card_" + sid
		card.position = Vector2(12, y)
		card.size = Vector2(648, rh - 6)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.99, 0.95), 20, Color(0.93, 0.85, 0.78), 3))
		box.add_child(card)
		# 스킬 3D 그림 (2026-11-29 사용자: "스킬 강화창에 스킬 이미지도 넣어")
		var ic := minf(rh - 20.0, 96.0)
		var icon := Icon3D.make_view(sid, Vector2(ic, ic), 0.5)
		icon.name = "Icon_" + sid
		icon.position = Vector2(22, y + (rh - 6.0 - ic) * 0.5)
		box.add_child(icon)
		var nm := Label.new()
		nm.name = "Name_" + sid
		nm.position = Vector2(126, y + 3)
		nm.size = Vector2(396, rh - 6.0 - 54.0)
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.add_theme_constant_override("line_spacing", -3)
		Cute.style_label(nm, 18 if rh > 120 else 14, CREAM, Color(1, 1, 1), 5)
		box.add_child(nm)
		# 룬 칸 (2026-12-06): 강화 Lv10·30·50에 하나씩, 총 3칸. 글 아래 가로 한 줄
		for k in Runes.SLOT_COUNT:
			var rb := Cute.button("", Vector2(126, 40), 15, Color(0.75, 0.75, 0.8))
			rb.name = "Rune_%s_%d" % [sid, k]
			rb.position = Vector2(126 + k * 132.0, y + rh - 6.0 - 46.0)
			rb.size = Vector2(126, 40)
			rb.clip_text = true
			rb.pressed.connect(_open_rune_slot.bind(sid, k))
			box.add_child(rb)
		var b := Cute.button("", Vector2(120, rh - 22), 21 if rh > 120 else 18, Color(0.5, 0.7, 1.0))
		b.name = "SkUp_" + sid
		b.position = Vector2(532, y + 8)
		b.pressed.connect(_skill_up.bind(sid))
		box.add_child(b)
	var bag := Cute.button("룬 주머니", Vector2(200, 80), 26, Color(0.55, 0.6, 0.95))
	bag.name = "Btn_룬주머니"
	bag.position = Vector2(18, 1030)
	bag.pressed.connect(func() -> void:
		Sound.play("click", 1.1, -6.0)
		RuneUI.open(self, "bag").closed.connect(_refresh_skills))
	box.add_child(bag)
	var odds := Cute.button("룬 확률", Vector2(200, 80), 26, Color(0.55, 0.6, 0.95))
	odds.name = "Btn_룬확률"
	odds.position = Vector2(454, 1030)
	odds.pressed.connect(func() -> void:
		Sound.play("click", 1.1, -6.0)
		RuneUI.open(self, "odds"))
	box.add_child(odds)
	var close := Cute.close_button(200, 80)
	close.name = "Btn_닫기"
	close.position = Vector2(236, 1030)
	close.pressed.connect(func() -> void:
		Sound.play("click", 0.9, -6.0)
		_panel.queue_free()
		_panel = null
		# 2026-12-01 주인님 "강화했던 스킬 글씨가 아래에 남아있어": 창을 닫으면 강화 알림은 지워요
		_note.position.y = NOTE_Y + _off_y
		_note.text = ""
		_refresh())
	box.add_child(close)
	move_child(_note, -1)    # 강화 알림 글자는 창 위에 보여요
	_note.position.y = NOTE_Y_PANEL + _off_y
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
		var star := Save.skill_star(_panel_hero, String(sid))
		power = Rules.skill_power(String(sid), lv, star) * (100 + rp) / 100
		var best_t := "한 방 피해 %d (+%d%%)" % [Rules.skill_hit(String(sid), lv), roundi(lv * Rules.SKILL_DMG_PER * 100.0)]
		if star > 0:
			best_t += "\n" + Cute.t("초월 ★%d 피해 +%d%%") % [star, roundi(star * Remote.num("star_dmg") * 100.0)] + (Cute.t(" · 범위 +15%·빠르게") if star >= 3 else "")
		if rp > 0:
			best_t += "\n룬 전투력 +%d%%" % rp
		for k in Runes.SLOT_COUNT:
			var rb: Button = box.get_node("Rune_%s_%d" % [String(sid), k])
			var rid := Runes.equipped(_panel_hero, String(sid), k)
			if not Runes.is_open(_panel_hero, String(sid), k):
				rb.text = "Lv%d" % int(Runes.SLOT_LVS[k])    # 잠긴 칸: 열리는 스킬 Lv만 크게 (짧아서 글씨를 키울 수 있어요)
				Cute.style_button(rb, Cute.LOCKED, 22)
			elif rid == "":
				rb.text = "룬 +"
				Cute.style_button(rb, Color(0.72, 0.72, 0.78), 22)
			else:
				rb.text = Runes.short_of(rid)
				Cute.style_button(rb, Runes.color_of(rid), 20)
			# 칸 너비에 맞게 글씨를 맞춰요 (잘리거나 두 줄로 쪼개지지 않게)
			rb.add_theme_font_size_override("font_size", Cute.fit_size(FONT, rb.text, Cute.fs(22), rb.size.x - 24.0, 17))
		nm.text = "%s  Lv %d/%d\n★ 전투력 %s\n%s" % [Rules.weapon_name_for(_panel_hero, String(sid)), lv, Rules.SKILL_LV_MAX, _comma(power), best_t.replace("\n", " · ")]
		_fit_lines(nm, 24, 17)    # 줄이 길면(초월·룬) 룬 칸 위에 다 들어가게 글씨를 조금 줄여요
		var b: Button = box.get_node("SkUp_" + String(sid))
		if lv >= Rules.SKILL_LV_MAX and star < Rules.SKILL_STAR_MAX:
			b.text = Cute.t("초월 ★%d\n%s 똥전") % [star + 1, _comma(Rules.skill_star_cost(star))]
			b.disabled = Save.survivor_coins() < Rules.skill_star_cost(star)
		elif lv >= Rules.SKILL_LV_MAX:
			b.text = "최고!"
			b.disabled = true
		else:
			b.text = "강화\n%s 똥전" % _comma(Rules.skill_cost_of(_panel_hero, lv))
			b.disabled = Save.survivor_coins() < Rules.skill_cost_of(_panel_hero, lv)


## 여러 줄 라벨이 높이 안에 들어갈 때까지 글씨를 줄여요
func _fit_lines(l: Label, start: int, min_fs: int) -> void:
	var font := l.get_theme_font("font")
	var fs := start
	while fs > min_fs and font.get_multiline_string_size(Cute.t(l.text), HORIZONTAL_ALIGNMENT_LEFT, l.size.x, fs).y > l.size.y:
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)


## 룬 칸을 누르면: 끼울 룬 고르기 (잠긴 칸이면 알려 줘요)
func _open_rune_slot(sid: String, k: int) -> void:
	if not Runes.is_open(_panel_hero, sid, k):
		Sound.play("hurt", 1.3, -6.0)
		_note.text = "%d번째 룬 칸은 그 스킬 강화 Lv%d에 열려요" % [k + 1, int(Runes.SLOT_LVS[k])]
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


## 부적 창을 이 창 위에 띄워요
func _open_charm(hid: String) -> void:
	Sound.play("click", 1.1, -6.0)
	CharmUI.open(self, hid).closed.connect(_refresh)


## 모양(스킨) 창을 이 창 위에 띄워요. 닫으면 캐릭터 그림을 새로 입혀요
func _open_skin(hid: String) -> void:
	Sound.play("click", 1.1, -6.0)
	SkinUI.open(self, hid).closed.connect(_refresh_hero_view.bind(hid))


func _refresh_hero_view(hid: String) -> void:
	var row: Control = rows[hid]
	for c in row.get_children():
		if c is SubViewportContainer:
			row.remove_child(c)
			c.queue_free()
			var v := _hero_view(hid, Vector2(150, 128))
			row.add_child(v)
			row.move_child(v, 0)
			break
	_refresh()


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
	if lv >= Rules.SKILL_LV_MAX:    # 초월 (2026-12-13): Lv50 다음 ★1~5
		var st := Save.skill_star(_panel_hero, sid)
		if st >= Rules.SKILL_STAR_MAX or not Save.star_up_skill(_panel_hero, sid, Rules.skill_star_cost(st)):
			Sound.play("hurt", 1.3, -6.0)
			return
		Sound.play("build", 1.3, -2.0)
		Sound.play("coin", 1.2, -6.0)
		_note.text = Cute.t("%s 초월 ★%d! 전투력 %s → %s") % [Cute.t(Rules.weapon_name_for(_panel_hero, sid)), st + 1, _comma(Rules.skill_power(sid, lv, st)), _comma(Rules.skill_power(sid, lv, st + 1))] + (Cute.t("  범위·속도도 올라요") if st + 1 == 3 else "")
		_refresh_skills()
		coin_label.text = "똥전 %d" % Save.survivor_coins()
		return
	if not Save.level_up_skill(_panel_hero, sid, Rules.skill_cost_of(_panel_hero, lv)):
		Sound.play("hurt", 1.3, -6.0)
		return
	Sound.play("build", 1.2, -2.0)
	Sound.play("coin", 1.2, -6.0)
	var before := Rules.skill_power(sid, lv)
	var after := Rules.skill_power(sid, lv + 1)
	_note.text = "%s 강화! 전투력 %s → %s" % [Rules.weapon_name_for(_panel_hero, sid), _comma(before), _comma(after)]
	_refresh_skills()
	coin_label.text = "똥전 %d" % Save.survivor_coins()


func _chip_up(id: String, sid: String) -> void:
	_panel_hero = id
	_skill_up(sid)
	_refresh()


func _chip_rune(id: String, sid: String, k: int) -> void:
	_panel_hero = id
	if not Runes.is_open(id, sid, k):
		Sound.play("hurt", 1.3, -6.0)
		_note.text = "%d번째 룬 칸은 그 스킬 강화 Lv%d에 열려요" % [k + 1, int(Runes.SLOT_LVS[k])]
		return
	Sound.play("click", 1.1, -6.0)
	RuneUI.open(self, "pick", id, sid, k).closed.connect(_refresh)


func _pick(id: String) -> void:
	if not Save.hero_unlocked(id, _cost(id)):
		if not _stage_ok(id):
			_note.text = "무대 %d의 대마왕을 물리쳐야 열려요!" % Rules.hero_need_stage(id)
			Sound.play("hurt", 1.3, -6.0)
			return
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
	var st: Dictionary = {}

	func _draw() -> void:
		var sb := Cute.glass(28, SHELF if not chosen else SHELF.lerp(GOLD, 0.3), 0.92)
		if chosen:
			sb.border_color = GOLD
			sb.set_border_width_all(4)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var h: Dictionary = Rules.HEROES[id]
		var x := 158.0
		var name_col := CREAM if not locked else CREAM.darkened(0.4)
		# 이름은 크게, 괄호(원래 종류)는 작게 붙여요. 체력은 둘째 줄로 내려서 겹치지 않게 (2026-11-29 사용자: "글자가 겹친다")
		var full_name := Cute.t(String(h.name))
		var cut := full_name.find(" (")
		var main_name := full_name if cut < 0 else full_name.substr(0, cut)
		var kind_name := "" if cut < 0 else full_name.substr(cut + 1)
		draw_string_outline(FONT, Vector2(x, 42), Cute.t(main_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 6, Color(1, 1, 1))
		draw_string(FONT, Vector2(x, 42), Cute.t(main_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, name_col)
		var kw := FONT.get_string_size(Cute.t(main_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		if kind_name != "":
			draw_string(FONT, Vector2(x + kw + 6, 42), Cute.t(kind_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, CREAM.darkened(0.25))
			kw += FONT.get_string_size(Cute.t(kind_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 6
		if not locked:
			draw_string(FONT, Vector2(x + kw + 8, 42), Cute.t("Lv%d" % level), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color(0.25, 0.65, 0.25))
		# 2026-11-30 주인님 "글씨가 너무 작다": 작은 줄은 25 안팎으로 키우고, 긴 글은 두 줄로 나눠요
		var tw := 344.0
		var wname: String = Rules.weapon_name_for(id, String(h.weapon))
		var mv := int(st.move) if not st.is_empty() else int(float(h.speed) * 100.0)
		draw_string(FONT, Vector2(x, 76), Cute.t("이동 속도 %d%%" % mv), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, CREAM.darkened(0.2))
		var wl := "무기: %s · 각성: %s" % [wname, Rules.GOD_INFO[id].name]
		draw_string(FONT, Vector2(x, 108), Cute.t(wl), HORIZONTAL_ALIGNMENT_LEFT, -1, Cute.fit_size(FONT, wl, 25, tw, 21), Color(0.85, 0.45, 0.1))
		var lines := Cute.wrap_lines(FONT, String(h.skill), 24, tw)
		if lines.size() > 2:    # 특성이 길면(똥건 근육 게이지) 조금 작게 세 줄로
			lines = Cute.wrap_lines(FONT, String(h.skill), 21, tw)
			for li in mini(lines.size(), 3):
				draw_string(FONT, Vector2(x, 134 + li * 25), Cute.t(lines[li]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.2, 0.55, 0.5))
		else:
			for li in mini(lines.size(), 2):
				draw_string(FONT, Vector2(x, 140 + li * 30), Cute.t(lines[li]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.2, 0.55, 0.5))
		_draw_stats(name_col)
		if locked:
			draw_string(FONT, Vector2(516, 56), Cute.t("잠겨 있어요"), HORIZONTAL_ALIGNMENT_CENTER, 166, 27, Color(0.88, 0.32, 0.32))

	## 능력치 칸 (줄 아래쪽): 전투력 크게 → 강한 곳·약한 곳 알약 → 능력치 6개를 3칸 x 2줄 작은 타일로 묶어요
	## (2026-12-23 UI 정리: 예전엔 한 덩어리 작은 글씨였어요). 숫자는 HeroStats(= 실제 판 계산)
	func _draw_stats(col: Color) -> void:
		if st.is_empty():
			return
		var y0 := TOP_H + 2.0
		draw_line(Vector2(16, y0), Vector2(size.x - 16, y0), Color(0.43, 0.26, 0.17, 0.18), 3.0)
		var pw := "★ " + Cute.t("전투력") + "  " + _fmt(int(st.power))
		draw_string_outline(FONT, Vector2(20, y0 + 46), pw, HORIZONTAL_ALIGNMENT_LEFT, size.x - 40, 40, 7, Color(1, 1, 1))
		draw_string(FONT, Vector2(20, y0 + 46), pw, HORIZONTAL_ALIGNMENT_LEFT, size.x - 40, 40, Color(0.88, 0.5, 0.05) if not locked else col)
		# 무대 궁합 (2026-12-13): 강한 곳은 초록, 약한 곳은 빨강 알약. 길면 글씨를 줄여서 한 줄에 맞춰요
		if Remote.on("stage_affinity"):
			var an: Dictionary = Rules.affinity_names(id)
			var groups := [[Cute.t("강한 곳"), an.up, Color(0.2, 0.6, 0.3)], [Cute.t("약한 곳"), an.down, Color(0.82, 0.3, 0.3)]]
			var fsz := 23
			while fsz > 17 and _pill_width(groups, fsz) > size.x - 40.0:
				fsz -= 1
			var px := 20.0
			var py := y0 + 58.0
			for g in groups:
				draw_string(FONT, Vector2(px, py + 26.0), String(g[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, g[2])
				px += FONT.get_string_size(String(g[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 8.0
				for n in g[1]:
					var nt := Cute.t(String(n))
					var tw := FONT.get_string_size(nt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
					var pill := Cute.round_box(Color(g[2], 0.16), 17, Color(g[2], 0.5), 2)
					draw_style_box(pill, Rect2(px, py, tw + 18.0, 34.0))
					draw_string(FONT, Vector2(px + 9.0, py + 26.0), nt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, g[2].darkened(0.1))
					px += tw + 18.0 + 6.0
				px += 14.0
		var items := [
			["체력", str(int(st.hp)), Color(0.85, 0.3, 0.35)], ["공격력", "%d%%" % int(st.atk), Color(0.9, 0.45, 0.1)], ["방어력", "%d%%" % int(st.def), Color(0.25, 0.5, 0.85)],
			["공격 범위", "%d%%" % int(st.area), Color(0.3, 0.6, 0.35)], ["공격 속도", "%d%%" % int(st.rate), Color(0.55, 0.4, 0.8)], ["크리티컬", "%d%%" % int(st.crit), Color(0.75, 0.5, 0.1)],
		]
		var cw := (size.x - 32.0 - 16.0) / 3.0
		for i in items.size():
			var cx := 16.0 + (i % 3) * (cw + 8.0)
			var cy := y0 + 102.0 + (i / 3) * 58.0
			var c: Color = items[i][2]
			draw_style_box(Cute.round_box(Color(c, 0.13), 16), Rect2(cx, cy, cw, 52.0))
			var lab := Cute.t(String(items[i][0]))
			var ls := Cute.fit_size(FONT, lab, 21, cw - 16.0, 16)
			draw_string(FONT, Vector2(cx + 10.0, cy + 20.0), lab, HORIZONTAL_ALIGNMENT_LEFT, cw - 16.0, ls, CREAM.darkened(0.1))
			draw_string(FONT, Vector2(cx + 10.0, cy + 46.0), String(items[i][1]), HORIZONTAL_ALIGNMENT_LEFT, cw - 16.0, 30, c.darkened(0.1))

	func _pill_width(groups: Array, fsz: int) -> float:
		var w := 0.0
		for g in groups:
			w += FONT.get_string_size(String(g[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 8.0
			for n in g[1]:
				w += FONT.get_string_size(Cute.t(String(n)), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 24.0
			w += 14.0
		return w

	static func _fmt(n: int) -> String:
		var t := str(n)
		var o := ""
		for i in t.length():
			if i > 0 and (t.length() - i) % 3 == 0:
				o += ","
			o += t[i]
		return o


## 둥근 대기 무대: 영웅 전부가 원을 그리며 서 있고, 고른 카드의 영웅이 맨 앞으로 와요. 카드를 끄는 만큼 같이 돌아요.
func _build_ring() -> void:
	var box := SubViewportContainer.new()
	box.name = "HeroRing"
	box.stretch = true
	box.position = Vector2(0, 134.0)
	box.size = Vector2(720, RING_H)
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
	env.environment.ambient_light_color = Color(0.85, 0.8, 0.75)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -20, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.4, 9.5), Vector3(0, 0.55, 0.6), Vector3.UP)
	_ring = Node3D.new()
	vp.add_child(_ring)
	var n := Rules.HEROES.size()
	var i := 0
	for id in Rules.HEROES:
		var h := HeroModels.make_dressed(String(id))
		var a := TAU * float(i) / float(n)
		h.position = Vector3(sin(a), 0, cos(a)) * RING_R
		h.rotation.y = a
		h.scale = Vector3.ONE * 0.9
		_mute_bubbles(h)
		_ring.add_child(h)
		i += 1
	set_process(true)


func _process(_dt: float) -> void:
	if _ring == null or _scroll == null:
		return
	var target := -float(_scroll.scroll_horizontal) / 720.0 * TAU / float(Rules.HEROES.size())
	_ring.rotation.y = lerp_angle(_ring.rotation.y, target, 0.25)
	var pt := "%d / %d" % [_page() + 1, Rules.HEROES.size()]
	if _page_label.text != pt:
		_page_label.text = pt
	_icons_near(_page())


## 스킬 3D 그림은 보이는 카드(와 양옆)에만 만들어요. 멀어지면 지워서 폰이 버거워지지 않게
var _icon_page := -1
var _icons_paused := false
func _icons_near(p: int) -> void:
	var panel_open := _panel != null
	if p == _icon_page and panel_open == _icons_paused:
		return
	_icon_page = p
	_icons_paused = panel_open
	var ids := Rules.HEROES.keys()
	for i in ids.size():
		var near := absi(i - p) <= 1
		for sid in chip_buttons.get(String(ids[i]), {}):
			var tile: SkillTile = chip_buttons[String(ids[i])][sid]
			if near and tile.icon_view == null:
				tile.icon_view = Icon3D.make_view(String(sid), Vector2(72, 72), 0.5)
				tile.icon_view.position = Vector2(4, 6)
				tile.add_child(tile.icon_view)
			elif not near and tile.icon_view != null:
				tile.icon_view.queue_free()
				tile.icon_view = null
			# 지금 보이는 카드(와 창이 안 덮을 때)만 계속 그려요. 나머지는 멈춰서 폰이 가벼워져요 (2026-12-14 렉)
			if tile.icon_view != null:
				var vp := tile.icon_view.get_child(0) as SubViewport
				if panel_open:
					vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
				elif i != p:
					vp.render_target_update_mode = SubViewport.UPDATE_ONCE    # 옆 카드는 한 번만 그려 둬요
				else:
					vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## 스킬 타일: 왼쪽 3D 그림, 오른쪽 이름·큰 Lv·다음 비용. 누르면 레벨업.
## 올릴 수 있으면 초록 테두리+반짝 "UP", 똥전 모자라면 회색, 최고면 금색
class SkillTile extends Button:
	var hid := ""
	var sid := ""
	var lv := 0
	var cost := 0
	var can := false
	var maxed := false
	var star := 0
	var icon_view: Control = null

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var edge := Color(1.0, 0.75, 0.2) if maxed else (Color(0.3, 0.72, 0.3) if can else Color(0.75, 0.72, 0.68))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.95) if not maxed else Color(1.0, 0.96, 0.82)
		sb.set_corner_radius_all(18)
		sb.border_color = edge
		sb.set_border_width_all(4)
		if is_pressed():
			sb.bg_color = sb.bg_color.darkened(0.08)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var nm := Cute.t(Rules.weapon_name_for(hid, sid))
		var x := 80.0
		var w := size.x - x - 8.0
		draw_string(FONT, Vector2(x, 26), nm, HORIZONTAL_ALIGNMENT_LEFT, w, Cute.fit_size(FONT, nm, 24, w, 17), CREAM)
		draw_string(FONT, Vector2(x, 54), ("Lv %d  ★%d" % [lv, star]) if star > 0 else ("Lv %d" % lv), HORIZONTAL_ALIGNMENT_LEFT, w, 26, Color(0.25, 0.6, 0.25) if not maxed else Color(0.85, 0.55, 0.05))
		var ct := Cute.t("최고!") if maxed and star >= 5 else ((Cute.t("초월") + " " + HeroRow._fmt(cost)) if maxed else ("UP  " + HeroRow._fmt(cost)))
		var cc := (Color(0.85, 0.55, 0.05) if star >= 5 or not can else Color(0.2, 0.62, 0.2)) if maxed else (Color(0.2, 0.62, 0.2) if can else Color(0.6, 0.55, 0.5))
		draw_string(FONT, Vector2(x, 78), ct, HORIZONTAL_ALIGNMENT_LEFT, w, 24, cc)


## 룬 칸: 보석(마름모) 모양. 잠김 = 회색 보석 + 필요한 스킬 Lv, 빈 칸 = 보라 테두리 + "+", 끼움 = 룬 색으로 꽉
class RuneGem extends Button:
	var locked := true
	var filled := false
	var need := 10
	var col := Color(0.6, 0.45, 0.95)

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.48
		var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, 0), c + Vector2(0, r), c + Vector2(-r * 0.85, 0)])
		if locked:
			draw_colored_polygon(pts, Color(0.82, 0.8, 0.86))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.6, 0.58, 0.66), 2.5, true)
			var t := str(need)
			draw_string(FONT, c + Vector2(-20, 7), t, HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color(0.45, 0.42, 0.5))
		elif filled:
			draw_colored_polygon(pts, col)
			draw_polyline(pts + PackedVector2Array([pts[0]]), col.darkened(0.35), 3.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.7), c + Vector2(r * 0.3, -r * 0.1), c + Vector2(-r * 0.2, -r * 0.05)]), Color(1, 1, 1, 0.6))
		else:
			draw_colored_polygon(pts, Color(0.93, 0.89, 1.0))
			draw_polyline(pts + PackedVector2Array([pts[0]]), col, 3.5, true)
			draw_string(FONT, c + Vector2(-20, 9), "+", HORIZONTAL_ALIGNMENT_CENTER, 40, 28, col)


## 2026-12-11 주인님 "UI 겹치는 것들은 삭제": 이 화면에선 영웅 말풍선 글씨(쿵! 아야~ 등)를 안 띄워요
static func _mute_bubbles(n: Node) -> void:
	if "speak_3d" in n:
		n.set("speak_3d", false)
	for c in n.get_children():
		_mute_bubbles(c)
