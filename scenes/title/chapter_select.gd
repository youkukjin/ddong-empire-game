extends Control
## 장 고르기: 열린 장을 골라서 바로 할 수 있어요. 깬 장에는 최고 별이 보여요.

const UserLevel := preload("res://scripts/user_level.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Stickers := preload("res://scripts/stickers.gd")
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Session := preload("res://scripts/game_session.gd")
const Chapters := preload("res://scripts/chapters.gd")
const MISSION_SCENE := "res://scenes/title/daily_ui.tscn"
const TITLE_SCENE := "res://scenes/title/title_screen.tscn"
const StaminaBadge := preload("res://scripts/stamina_badge.gd")
const Stamina := preload("res://scripts/stamina.gd")
const SURVIVOR_SCENE := "res://scenes/survivor/survivor.tscn"
const RAID_SCENE := "res://scenes/survivor/raid_select.tscn"
const FORGE_SCENE := "res://scenes/survivor/forge.tscn"
const SurvivorRules := preload("res://scenes/survivor/survivor_rules.gd")
const HERO_SCENE := "res://scenes/survivor/hero_select.tscn"
const WARDROBE_SCENE := "res://scenes/survivor/wardrobe.tscn"
const StageBackdrop := preload("res://scripts/art/stage_backdrop3d.gd")
const FlagIcon := preload("res://scripts/art/flag_icon.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const MenuBackdrop := preload("res://scripts/art/menu_backdrop.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const PetUI := preload("res://scenes/survivor/pet_ui.gd")


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	Sound.ensure()
	add_child(MenuBackdrop.new())
	var title := Label.new()
	title.text = "[지옥 모드]" if Save.survivor_hell() else ("[어려움 모드]" if Save.survivor_hard() else "무대 고르기")
	title.position = Vector2(0, 78)
	title.size = Vector2(720, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 58, (Color(0.55, 0.12, 0.8) if Save.survivor_hell() else Color(0.85, 0.15, 0.12)) if Save.survivor_hard() else Cute.PINK.darkened(0.15), Color.WHITE, 12)
	title.add_theme_font_size_override("font_size", 52)
	add_child(title)
	add_child(StaminaBadge.make(Vector2(480, 12)))    # 스테미나 (2026-12-06 아드님 제안, 2026-12-11 다시 보임)
	# 서바이버 화면 맨 위 칸: 이야기(스토리 모드는 따로 있어요) 대신 고른 똥을 지금 무대 색 배경 위에 크게
	# (2026-11-29 사용자: "이야기는 빼고 여기에 내가 고른 캐릭터", "배경은 무대와 컨셉 맞추고")
	var story := Cute.button("", Vector2(660, 280), 34, Cute.PEACH)
	story.name = "Btn_캐릭터"
	story.position = Vector2(30, 150)
	story.pressed.connect(func() -> void: get_tree().change_scene_to_file(HERO_SCENE))
	add_child(story)
	story.add_child(_story_hero_view(clampi(Save.survivor_stage(), 0, SurvivorRules.STAGES.size() - 1)))
	if Save.survivor_hard():    # 어려움이면 그림 틀이 붉어요 (한눈에 구분)
		var frame := Panel.new()
		frame.name = "HardFrame"
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.size = story.size
		var sb := StyleBoxFlat.new()
		var hell_frame := Save.survivor_hell()    # 지옥: 보라·검붉은 틀 + 불꽃 색 안개
		sb.bg_color = Color(0.45, 0.05, 0.6, 0.22) if hell_frame else Color(0.9, 0.1, 0.1, 0.12)
		sb.set_border_width_all(14 if hell_frame else 10)
		sb.border_color = Color(0.5, 0.1, 0.75) if hell_frame else Color(0.86, 0.15, 0.12)
		sb.set_corner_radius_all(40)
		frame.add_theme_stylebox_override("panel", sb)
		story.add_child(frame)
	# 서바이버 모드: 처음부터 열려 있어요
	var coins := Save.survivor_coins()
	var best := Save.survivor_best()
	var hard := Save.survivor_hard()
	var hell := Save.survivor_hell()
	# 어려움·지옥은 무대를 순서대로 열어요: 잠긴 무대도 볼 수는 있지만 시작은 못 해요
	var open_n := Save.diff_stages_open()
	var stage := clampi(Save.survivor_stage(), 0, SurvivorRules.STAGES.size() - 1) if hard else mini(Save.survivor_stage(), open_n - 1)
	var locked := stage >= open_n
	var st: Dictionary = SurvivorRules.STAGES[stage]
	# 어려움은 줄 수를 줄이고 수치는 원격 설정에서 읽어요 (2026-12-06 주인님 "빨간 상자가 옆으로 넘어가네")
	var best_line := "(최고 %d:%02d, 똥전 %d)" % [int(best) / 60, int(best) % 60, coins] if (coins > 0 or best > 0.0) else ""
	var label: String
	if hell:
		label = "[지옥] 무대 %d: %s\n체력 ×%s · 공격 ×%s · 똥전 ×%s" % [stage + 1, st.name, _num(Remote.num("hell_hp_mult")), _num(Remote.num("hell_dmg_mult")), _num(Remote.num("hell_coin_mult"))]
	elif hard:
		label = "[어려움] 무대 %d: %s\n체력 ×%s · 공격 ×%s · 똥전 ×%s" % [stage + 1, st.name, _num(Remote.num("hard_hp_mult")), _num(Remote.num("hard_dmg_mult")), _num(Remote.num("hard_coin_mult"))]
	else:
		label = "무대 %d: %s\n똥전 ×%.1f · 적 세기 ×%.2f" % [stage + 1, st.name, float(st.get("coin", 1.0)), float(st.mult)]
	if Stickers.on() and not locked:    # 이 무대 스티커 수집 진행 (2026-12-13 수집): 지금 난이도에서 몇 개
		var st_lv := 2 if hell else (1 if hard else 0)
		best_line = ("%s  " % best_line if best_line != "" else "") + "스티커 %d/3" % Stickers.count_at(stage, st_lv)
	if best_line != "":
		label += "\n" + best_line
	if locked:
		label = "[%s] 무대 %d: %s\n[잠김]\n앞 무대를 클리어하세요" % ["지옥" if hell else "어려움", stage + 1, st.name]
	# 안내 상자(짧게 2~3줄)는 ◀ ▶ 사이에, 시작은 아래 큰 노란 단추 (2026-12-06 주인님 시안)
	var info := Label.new()
	info.name = "StageInfo"
	info.text = label
	info.position = Vector2(110, 505)
	info.size = Vector2(500, 150)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.clip_text = true
	Cute.style_label(info, 30, Color.WHITE, Color(0, 0, 0, 0.35), 4)
	info.add_theme_stylebox_override("normal", Cute.round_box((Color(0.42, 0.1, 0.55) if hell else Color(0.82, 0.18, 0.16)) if hard else Color(0.95, 0.55, 0.18), 30, Cute.COCOA, 5))
	add_child(info)
	# 무대 궁합 (2026-12-13): 고른 영웅이 이 무대에서 강한지 약한지 바로 보이게 안내 상자 아래 한 줄
	var aff_hid := Save.survivor_hero()
	var aff_t := SurvivorRules.affinity_badge(aff_hid, stage)
	if aff_t != "" and not locked:
		var aff := Label.new()
		aff.name = "AffinityNote"
		aff.position = Vector2(60, 658)
		aff.size = Vector2(600, 32)
		aff.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var good := SurvivorRules.stage_affinity_of(aff_hid, stage) > 1.0
		Cute.style_label(aff, 25, Color(0.15, 0.6, 0.25) if good else Color(0.85, 0.22, 0.2), Color.WHITE, 6)
		aff.text = Cute.t(aff_t)
		add_child(aff)
	var surv := Cute.button("전투 시작!", Vector2(500, 130), 60, Color(1, 0.82, 0.15))
	surv.name = "Btn_서바이버"
	surv.position = Vector2(110, 690)
	surv.size = Vector2(500, 130)
	surv.disabled = locked
	surv.add_theme_color_override("font_color", Cute.COCOA)
	surv.add_theme_font_size_override("font_size", 60)
	surv.pressed.connect(func() -> void: Stamina.gate(self, func() -> void: get_tree().change_scene_to_file(SURVIVOR_SCENE)))
	add_child(surv)
	# 난이도 고르기: 일반 / 어려움 (일반 전 무대를 클리어하면 어려움이 열려요, 2026-12-06 주인님)
	if Remote.on("hard_mode"):
		var unlocked := Save.survivor_hard_open()
		var toast := Label.new()
		toast.name = "HardNote"
		toast.position = Vector2(30, 826)
		toast.size = Vector2(660, 40)
		toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Cute.style_label(toast, 25, Color(0.8, 0.2, 0.18), Color.WHITE, 6)
		add_child(toast)
		var hell_on := Remote.on("hell_mode")
		var hell_unlocked := Save.survivor_hell_open()
		var cur := 2 if hell else (1 if hard else 0)
		for lv in (3 if hell_on else 2):    # 0 일반 / 1 어려움 / 2 지옥 (2026-12-13 지옥 추가)
			var names := [("Normal" if Cute.I18n.is_en() else "일반"), "어려움", "지옥"]
			var open_it: bool = lv == 0 or (lv == 1 and unlocked) or (lv == 2 and hell_unlocked)
			var cols := [Cute.MINT, Color(0.86, 0.22, 0.2), Color(0.45, 0.12, 0.6)]
			var d := Cute.button(names[lv], Vector2(206, 62), 32 if lv < 2 else 34, cols[lv] if open_it else Color(0.6, 0.55, 0.55))
			d.name = "Btn_" + names[lv] if lv > 0 else "Btn_일반"
			d.position = Vector2(30 + lv * 236 if hell_on else (110 + lv * 250), 438)
			d.size = Vector2(206 if hell_on else 250, 62)
			d.custom_minimum_size = d.size
			if cur == lv and open_it:
				d.text = names[lv] + " · 지금"
				d.add_theme_font_size_override("font_size", 28)
				d.modulate = Color(1, 1, 1)
			elif open_it:
				d.modulate = Color(1, 1, 1, 0.6)
			if not open_it:
				d.text = names[lv] + " (잠김)"
				d.add_theme_font_size_override("font_size", 28)
				var why := "일반 난이도 전 무대를 클리어하면 열려요" if lv == 1 else "어려움 10번 무대를 클리어하면 열려요"
				d.pressed.connect(func() -> void: toast.text = why)
			else:
				d.pressed.connect(func() -> void:    # 지금 고른 쪽도 흐리게 안 하고 선명하게 둬요
					if cur != lv:
						if lv == 2:
							Save.set_survivor_hell(true)
						else:
							Save.set_survivor_hard(lv == 1)
						get_tree().reload_current_scene())
			# 난이도별 스테미나 사용량 (원격 설정 stamina_cost*에서 읽어요, 2026-12-15 오빠)
			if Stamina.enabled():
				var ckey: String = ["stamina_cost", "stamina_cost_hard", "stamina_cost_hell"][lv]
				d.text += "\n%s %d" % [Cute.t("스테미나"), int(Remote.num(ckey))]
				d.add_theme_font_size_override("font_size", 22)
			add_child(d)
	# 무대 바꾸기 (열린 무대만)
	for side in [-1, 1]:
		var arrow := Cute.button("◀" if side < 0 else "▶", Vector2(70, 150), 40, Color(0.98, 0.7, 0.35))
		arrow.name = "Btn_무대" + ("앞" if side < 0 else "뒤")
		arrow.position = Vector2(30 if side < 0 else 620, 505)
		var target: int = stage + int(side)
		arrow.disabled = target < 0 or target >= (SurvivorRules.STAGES.size() if hard else open_n)
		arrow.pressed.connect(func() -> void:
			Save.set_survivor_stage(target)
			get_tree().reload_current_scene())
		add_child(arrow)
	# 아랫줄 (2026-12-06 주인님 시안): 캐릭터·옷장 / 레이드·미션 (미션은 매일·칭호가 탭으로 한 곳에), 맨 아래 작은 뒤로
	var rows := [
		[["Btn_캐릭터2", "캐릭터 고르기 · 강하게", Cute.MINT, HERO_SCENE, 430], ["Btn_옷장", "똥 옷장", Color(0.75, 0.55, 0.85), WARDROBE_SCENE, 210]],
		[["Btn_레이드", "혼자 하는 레이드", Color(0.62, 0.4, 0.9), RAID_SCENE, 320], ["Btn_미션", "미션", Color(1, 0.6, 0.3), MISSION_SCENE, 320]],
	]
	var ry := 860.0
	for r in rows:
		var rx := 30.0
		for it in r:
			if it[0] == "Btn_미션" and not (Remote.on("daily") or Remote.on("titles")):
				continue
			var rb := Cute.button(String(it[1]), Vector2(float(it[4]), 100), 30, it[2])
			rb.name = it[0]
			rb.position = Vector2(rx, ry)
			rb.size = Vector2(float(it[4]), 100)
			var scene_path: String = it[3]
			rb.pressed.connect(func() -> void: get_tree().change_scene_to_file(scene_path))
			add_child(rb)
			rx += float(it[4]) + 20.0
		ry += 120.0
	var back := Cute.button("뒤로가기", Vector2(240, 76), 30, Cute.CARAMEL)
	back.name = "Btn_처음으로"
	back.position = Vector2(240, 1112)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	add_child(back)
	# 수집 단추 (2026-12-15 오빠 "수집탭 여기에 넣어줘 첫화면 말고"): 뒤로가기 옆에
	var pets_on: bool = Remote.on("pets")
	if pets_on:    # 펫 단추 (2026-12-19): 뒤로가기·펫·수집 세 칸
		back.position = Vector2(30, 1112)
		back.custom_minimum_size = Vector2(200, 76)
		back.size = Vector2(200, 76)
		var pb := Cute.button("펫", Vector2(200, 76), 30, Color(0.95, 0.6, 0.35))
		pb.name = "Btn_펫"
		pb.position = Vector2(260, 1112)
		pb.size = Vector2(200, 76)
		pb.pressed.connect(func() -> void: PetUI.open(self))
		add_child(pb)
	if Remote.on("codex"):
		back.position = Vector2(30, 1112) if pets_on else Vector2(80, 1112)
		var col_w := 200.0 if pets_on else 240.0
		var col := Cute.button("수집", Vector2(col_w, 76), 30, Color(0.55, 0.78, 0.45))
		col.name = "Btn_수집"
		col.position = Vector2(490, 1112) if pets_on else Vector2(400, 1112)
		col.size = Vector2(col_w, 76)
		col.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/title/collection_ui.tscn"))
		add_child(col)
	# 내 이름과 국기 (순위표에 보여요): 왼쪽 위 알약
	var me := Cute.button("      " + Save.nickname(), Vector2(260, 60), 26, Color(0.3, 0.45, 0.6))
	me.name = "Btn_내이름"
	me.position = Vector2(30, 14)
	me.size = Vector2(260, 60)
	me.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/title/profile.tscn"))
	add_child(me)
	var flag := FlagIcon.new(Save.country())
	flag.position = Vector2(14, 9)
	flag.size = Vector2(60, 42)
	me.add_child(flag)
	if UserLevel.enabled():    # 닉네임 옆 사용자 레벨
		var lv := Label.new()
		lv.text = "Lv.%d" % UserLevel.level()
		Cute.style_label(lv, 28, Color(1, 0.9, 0.4), Color(0.2, 0.1, 0.1), 5)
		lv.position = Vector2(305, 18)
		add_child(lv)

func _num(v: float) -> String:
	return str(snappedf(v, 0.1))


func _open(n: int) -> void:
	Session.hard_mode = false
	Session.clear_checkpoint()
	get_tree().change_scene_to_file(Chapters.scene(n))


## 이야기 칸 안의 3D 똥 (고른 똥, 무대 색 배경)
func _story_hero_view(stage_idx: int) -> Control:
	var st: Dictionary = SurvivorRules.STAGES[stage_idx]
	# 둥근 모서리로 잘라 보여요 (2026-12-06 주인님 "세련되게"): 둥근 Panel이 자식을 모양대로 잘라요
	var mask := Panel.new()
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var mb := StyleBoxFlat.new()
	mb.bg_color = Color.WHITE
	mb.set_corner_radius_all(40)
	mask.add_theme_stylebox_override("panel", mb)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(holder)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = StageBackdrop.sky_color(stage_idx)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.82, 0.78)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 36.0
	cam.position = Vector3(0, 1.5, 7.5)
	cam.rotation_degrees = Vector3(-7, 0, 0)
	vp.add_child(cam)
	vp.add_child(StageBackdrop.new(stage_idx))    # 2026-12-09 무대마다 3D 배경
	var hero: Node3D = HeroModels.make_dressed(Save.survivor_hero())
	hero.scale = Vector3.ONE * 1.0
	vp.add_child(hero)
	return mask
