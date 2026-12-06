extends Control
## 똥 옷장 (2026-11-28 사용자: "똥전을 모아서 아이템도 착용할 수 있으면").
## 모자·신발·장신구를 똥전으로 사서 한 칸에 하나씩 끼워요. 위에 지금 고른 똥이 끼운 모습으로 보여요.

const Sound := preload("res://scripts/audio/sound.gd")
const Save := preload("res://scripts/save_data.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const FONT := preload("res://assets/fonts/Jua-Regular.ttf")

const BG := Color(1.0, 0.969, 0.91)    # 2026-11-29 사용자 "UI 귀엽고 깔끔하게": 밝은 크림 바탕 (메뉴와 같게)
const SHELF := Color(1, 1, 1)
const CREAM := Color(0.43, 0.26, 0.17)    # 글자 (코코아색)
const GOLD := Color(1.0, 0.72, 0.3)

var coin_label: Label
var buttons: Dictionary = {}     # id -> Button
var hero: Node3D
var hid := "kid"
## 캐릭터 고르기 창 안에 띄울 때 (2026-11-29 사용자: "똥옷장도 캐릭터창에서 고를 수 있게")
var overlay := false
var target_hero := ""
signal closed
signal switch_hero(to_id: String)


func _ready() -> void:
	if not overlay:
		ScreenMode.portrait(get_tree())
		ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤
	Sound.ensure()
	Save.migrate_equip_split(Rules.retired_equip())    # 공용 장비는 똥전으로 돌려줘요 (한 번)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	bg.queue_free()
	Cute.paper(self)
	var title := Label.new()
	title.text = "똥 옷장"
	title.position = Vector2(0, 20)
	title.size = Vector2(720, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 56, Color(0.93, 0.42, 0.55), Color(1, 1, 1), 12)
	add_child(title)
	coin_label = Label.new()
	coin_label.position = Vector2(0, 84)
	coin_label.size = Vector2(720, 44)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(coin_label, 32, Color(0.88, 0.55, 0.1), Color(1, 1, 1), 8)
	add_child(coin_label)
	hid = target_hero if target_hero != "" else Save.survivor_hero()
	if not Save.hero_unlocked(hid, int(Rules.HEROES.get(hid, {"cost": 0}).cost)):
		hid = "kid"
	# 2026-11-30 주인님 "옷장도 겹쳐": 캐릭터 그림이 아래 이름 글씨와 겹치지 않게 칸을 줄였어요
	var view := _hero_view(Vector2(210, 172))
	view.position = Vector2(255, 126)
	add_child(view)
	# 캐릭터마다 따로 입혀요: ◀ ▶로 열린 캐릭터를 바꿔요 (바꾼 캐릭터로 서바이버를 해요)
	var name_l := Label.new()
	name_l.text = "%s 옷장" % String(Rules.HEROES[hid].name)
	name_l.position = Vector2(0, 300)
	name_l.size = Vector2(720, 36)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(name_l, 26, Color(0.2, 0.6, 0.25), Color(1, 1, 1), 6)
	add_child(name_l)
	var open_heroes: Array = []
	for h in Rules.HEROES:
		if Save.hero_unlocked(String(h), int(Rules.HEROES[h].cost)):
			open_heroes.append(String(h))
	for side in [-1, 1]:
		var arrow := Cute.button("◀" if side < 0 else "▶", Vector2(90, 130), 40, Cute.MINT)
		arrow.name = "Btn_캐릭터" + ("앞" if side < 0 else "뒤")
		arrow.position = Vector2(140 if side < 0 else 490, 160)
		arrow.disabled = open_heroes.size() < 2
		var to: String = open_heroes[posmod(open_heroes.find(hid) + int(side), maxi(open_heroes.size(), 1))] if not open_heroes.is_empty() else hid
		arrow.pressed.connect(func() -> void:
			if overlay:
				switch_hero.emit(to)    # 창 안에서 캐릭터만 바꿔요
			else:
				Save.set_survivor_hero(to)
				get_tree().reload_current_scene())
		add_child(arrow)
	var y := 338.0
	for slot in Rules.EQUIP_SLOTS:
		var head := Label.new()
		head.text = String(Rules.EQUIP_SLOTS[slot])
		head.position = Vector2(0, y)
		head.size = Vector2(720, 34)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Cute.style_label(head, 26, CREAM.darkened(0.2))
		add_child(head)
		y += 36.0
		for id in Rules.EQUIP:
			if Rules.EQUIP[id].slot == slot and Rules.equip_fits(String(id), hid):    # 지금 똥이 낄 수 있는 것만
				_row(String(id), Vector2(20, y))
				y += 54.0
	var play := Cute.button("서바이버 시작!", Vector2(400, 90), 32, Color(1, 0.72, 0.25))
	play.name = "Btn_시작"
	play.position = Vector2(20, 1170)
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file(SURVIVOR_SCENE))
	add_child(play)
	var back := Cute.button("뒤로", Vector2(260, 90), 30, Cute.CARAMEL)
	back.name = "Btn_뒤로"
	back.position = Vector2(440, 1170)
	back.pressed.connect(func() -> void:
		if overlay:
			closed.emit()
			queue_free()
		else:
			get_tree().change_scene_to_file(SELECT_SCENE))
	add_child(back)
	_refresh()


func _row(id: String, pos: Vector2) -> void:
	var row := EquipRow.new()
	row.id = id
	row.position = pos
	row.size = Vector2(680, 50)
	add_child(row)
	var b := Cute.button("", Vector2(170, 42), 22, GOLD)
	b.name = "Equip_" + id
	b.position = Vector2(504, 4)
	b.pressed.connect(_press.bind(id))
	row.add_child(b)
	buttons[id] = b


func _press(id: String) -> void:
	var e: Dictionary = Rules.EQUIP[id]
	var slot := String(e.slot)
	if not Save.equip_owned(id):
		if not Save.buy_equip(id, int(e.cost)):
			Sound.play("hurt", 1.2, -6.0)
			return
		Sound.play("coin", 1.0, -2.0)
		Save.set_equipped(slot, id, hid)
	elif Save.equipped(slot, hid) == id:
		Save.set_equipped(slot, "", hid)      # 벗기
		Sound.play("swing", 1.2, -6.0)
	else:
		Save.set_equipped(slot, id, hid)
		Sound.play("power", 1.3, -6.0)
	_refresh()


func current_equip() -> Array:
	var out: Array = []
	for slot in Rules.EQUIP_SLOTS:
		var eid := Save.equipped(slot, hid)
		if eid != "" and Save.equip_owned(eid) and Rules.equip_fits(eid, hid):
			out.append(eid)
	return out


func _refresh() -> void:
	coin_label.text = "똥전 %d" % Save.survivor_coins()
	for id in buttons:
		var b: Button = buttons[id]
		var e: Dictionary = Rules.EQUIP[id]
		var row: EquipRow = b.get_parent()
		row.owned = Save.equip_owned(id)
		row.worn = Save.equipped(String(e.slot), hid) == id and row.owned
		if row.worn:
			b.text = "끼는 중"
			Cute.style_button(b, Cute.MINT, 22)
		elif row.owned:
			b.text = "끼우기"
			Cute.style_button(b, GOLD, 22)
		else:
			b.text = "%d 똥전" % int(e.cost)
			Cute.style_button(b, GOLD if Save.survivor_coins() >= int(e.cost) else Color(0.78, 0.75, 0.72), 22)
		row.queue_redraw()
	if hero:
		HeroModels.apply_gear(hero, {"equip": current_equip()})


## 지금 고른 똥이 장비를 끼운 모습 (살짝 좌우로 돌아요)
func _hero_view(size: Vector2) -> SubViewportContainer:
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
	cam.fov = 30.0
	vp.add_child(cam)
	if hid == "ddonggun" or hid == "ddongyeon":    # 키가 커서 모자가 잘리지 않게 조금 멀리서 봐요
		cam.look_at_from_position(Vector3(0, 2.2, 7.2), Vector3(0, 1.3, 0), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(0, 1.9, 5.6), Vector3(0, 1.08, 0), Vector3.UP)
	hero = HeroModels.make(hid)
	vp.add_child(hero)
	var tw := hero.create_tween().set_loops()
	tw.tween_property(hero, "rotation:y", 0.7, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hero, "rotation:y", -0.7, 1.6).set_trans(Tween.TRANS_SINE)
	return box


class EquipRow extends Control:
	var id := ""
	var owned := false
	var worn := false

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = SHELF if not worn else SHELF.lerp(Color(0.4, 0.75, 0.55), 0.3)
		sb.set_corner_radius_all(12)
		sb.border_color = Color(0.93, 0.85, 0.8) if not worn else Color(0.45, 0.85, 0.6)
		sb.set_border_width_all(3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var e: Dictionary = Rules.EQUIP[id]
		var mine := String(e.get("hero", "")) != ""
		var nc := Color(0.88, 0.55, 0.1) if mine else CREAM    # 이 똥 전용 장비는 금색 이름
		# 2026-11-30 주인님 "글씨가 너무 작다": 이름 28, 효과 글씨 24 안팎 (칸에 맞게 조금 줄어들 수 있어요)
		var ns := Cute.fit_size(FONT, String(e.name), 28, 196, 22)
		draw_string_outline(FONT, Vector2(14, 34), String(e.name), HORIZONTAL_ALIGNMENT_LEFT, -1, ns, 5, Color(1, 1, 1))
		draw_string(FONT, Vector2(14, 34), String(e.name), HORIZONTAL_ALIGNMENT_LEFT, -1, ns, nc)
		var ds := Cute.fit_size(FONT, String(e.desc), 24, 236, 19)
		draw_string(FONT, Vector2(214, 33), String(e.desc), HORIZONTAL_ALIGNMENT_LEFT, -1, ds, Color(0.2, 0.55, 0.5))
