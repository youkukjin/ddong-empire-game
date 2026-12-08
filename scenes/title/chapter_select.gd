extends Control
## 장 고르기: 열린 장을 골라서 바로 할 수 있어요. 깬 장에는 최고 별이 보여요.

const UserLevel := preload("res://scripts/user_level.gd")
const Sound := preload("res://scripts/audio/sound.gd")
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
const FlagIcon := preload("res://scripts/art/flag_icon.gd")
const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const MenuBackdrop := preload("res://scripts/art/menu_backdrop.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")


func _ready() -> void:
	ScreenMode.portrait(get_tree())
	ScreenMode.fit(self)    # 긴 폰·태블릿: 가운데 맞춤, 바탕은 화면 끝까지
	Sound.ensure()
	add_child(MenuBackdrop.new())
	var title := Label.new()
	title.text = "[어려움 모드]" if Save.survivor_hard() else "무대 고르기"
	title.position = Vector2(0, 78)
	title.size = Vector2(720, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, 58, Color(0.85, 0.15, 0.12) if Save.survivor_hard() else Cute.PINK.darkened(0.15), Color.WHITE, 12)
	title.add_theme_font_size_override("font_size", 52)
	add_child(title)
	# add_child(StaminaBadge.make(Vector2(480, 12)))    # 스테미나 (2026-12-06 아드님 제안)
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
		sb.bg_color = Color(0.9, 0.1, 0.1, 0.12)
		sb.set_border_width_all(10)
		sb.border_color = Color(0.86, 0.15, 0.12)
		sb.set_corner_radius_all(40)
		frame.add_theme_stylebox_override("panel", sb)
		story.add_child(frame)
	# 서바이버 모드: 처음부터 열려 있어요
	var coins := Save.survivor_coins()
	var best := Save.survivor_best()
	var hard := Save.survivor_hard()
	# 어려움은 무대를 순서대로 열어요: 잠긴 무대도 볼 수는 있지만 시작은 못 해요
	var open_n := Save.hard_stages_open() if hard else Save.survivor_stages_open()
	var stage := clampi(Save.survivor_stage(), 0, SurvivorRules.STAGES.size() - 1) if hard else mini(Save.survivor_stage(), open_n - 1)
	var locked := stage >= open_n
	var st: Dictionary = SurvivorRules.STAGES[stage]
	# 어려움은 줄 수를 줄이고 수치는 원격 설정에서 읽어요 (2026-12-06 주인님 "빨간 상자가 옆으로 넘어가네")
	var best_line := "(최고 %d:%02d, 똥전 %d)" % [int(best) / 60, int(best) % 60, coins] if (coins > 0 or best > 0.0) else ""
	var label: String
	if hard:
		label = "[어려움] 무대 %d: %s\n체력 ×%s · 공격 ×%s · 똥전 ×%s" % [stage + 1, st.name, _num(Remote.num("hard_hp_mult")), _num(Remote.num("hard_dmg_mult")), _num(Remote.num("hard_coin_mult"))]
	else:
		label = "무대 %d: %s\n똥전 ×%.1f · 적 세기 ×%.2f" % [stage + 1, st.name, float(st.get("coin", 1.0)), float(st.mult)]
	if best_line != "":
		label += "\n" + best_line
	if locked:
		label = "[어려움] 무대 %d: %s\n[잠김]\n앞 무대를 클리어하세요" % [stage + 1, st.name]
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
	info.add_theme_stylebox_override("normal", Cute.round_box(Color(0.82, 0.18, 0.16) if hard else Color(0.95, 0.55, 0.18), 30, Cute.COCOA, 5))
	add_child(info)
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
		for is_hard in [false, true]:
			var d := Cute.button("어려움" if is_hard else "일반", Vector2(250, 62), 34, (Color(0.86, 0.22, 0.2) if is_hard else Cute.MINT) if (unlocked or not is_hard) else Color(0.6, 0.55, 0.55))
			d.name = "Btn_어려움" if is_hard else "Btn_일반"
			d.position = Vector2(360 if is_hard else 110, 438)
			d.custom_minimum_size = Vector2(250, 62)
			d.size = Vector2(250, 62)
			if hard == is_hard and (unlocked or not is_hard):
				d.text = ("어려움" if is_hard else "일반") + " · 지금"
				d.modulate = Color(1, 1, 1)
			elif unlocked or not is_hard:
				d.modulate = Color(1, 1, 1, 0.6)
			if is_hard and not unlocked:
				d.text = "어려움 (잠김)"
				d.pressed.connect(func() -> void: toast.text = "일반 난이도 전 무대를 클리어하면 열려요")
			else:
				d.pressed.connect(func() -> void:    # 지금 고른 쪽도 흐리게 안 하고 선명하게 둬요
					if hard != is_hard:
						Save.set_survivor_hard(is_hard)
						get_tree().reload_current_scene())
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
	# 무대 배경: 위는 무대 안개색(하늘), 아래는 무대 땅색. 그 위에 똥이 서 있어요.
	var sky := ColorRect.new()
	sky.color = (st.fog as Color).lightened(0.35)
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(sky)
	# 무대마다 그림: 성 안 마당은 벽돌 담, 방귀 숲은 나무, 얼음 동굴은 고드름, 화산은 용암 줄
	var scene := Control.new()
	scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.draw.connect(func() -> void:
		var sz := scene.size
		var gy := sz.y * 0.68
		var wall: Color = (st.wall as Color)
		var dark := wall.darkened(0.3)
		var ground_c: Color = st.ground
		scene.draw_rect(Rect2(0, gy, sz.x, sz.y - gy), ground_c)
		match stage_idx:
			0:
				# 성 안 마당: 벽돌 담, 성벽 톱니, 돌 바닥, 빨간 깃발
				scene.draw_rect(Rect2(0, 0, sz.x, gy), wall)
				var bh := sz.y * 0.065
				var row := 0
				var y := 0.0
				while y < gy:
					var bw := sz.x * 0.2
					var x := -bw * (0.5 if row % 2 else 0.0)
					while x < sz.x:
						scene.draw_rect(Rect2(x + 2, y + 2, bw - 4, bh - 4), wall.lightened(0.05 * (row % 3)), true)
						x += bw
					y += bh
					row += 1
				for i in 9:
					scene.draw_rect(Rect2(sz.x * i / 9.0 + 4, 0, sz.x / 18.0, sz.y * 0.05), wall.lightened(0.15))
				for fx in [0.2, 0.8]:
					scene.draw_rect(Rect2(sz.x * fx, sz.y * 0.14, 3, sz.y * 0.26), Color(0.35, 0.3, 0.3))
					scene.draw_colored_polygon(PackedVector2Array([Vector2(sz.x * fx + 3, sz.y * 0.14), Vector2(sz.x * fx + 34, sz.y * 0.18), Vector2(sz.x * fx + 3, sz.y * 0.22)]), Color(0.85, 0.12, 0.15))
				for i in 6:
					var ux := sz.x * (0.04 + i * 0.17)
					scene.draw_line(Vector2(ux, gy + 6), Vector2(ux + sz.x * 0.1, gy + 6), ground_c.lightened(0.18), 2.0)
			1:
				# 방귀 숲: 뒤 나무 두 겹, 풀, 버섯
				scene.draw_rect(Rect2(0, 0, sz.x, gy), wall.lightened(0.1))
				for i in 9:
					var tx := sz.x * (0.03 + i * 0.12)
					scene.draw_colored_polygon(PackedVector2Array([Vector2(tx, gy - sz.y * 0.5), Vector2(tx - sz.x * 0.1, gy), Vector2(tx + sz.x * 0.1, gy)]), wall.darkened(0.2))
				for i in 6:
					var tx2 := sz.x * (0.08 + i * 0.18)
					scene.draw_colored_polygon(PackedVector2Array([Vector2(tx2, gy - sz.y * 0.36), Vector2(tx2 - sz.x * 0.08, gy), Vector2(tx2 + sz.x * 0.08, gy)]), wall.darkened(0.05))
					scene.draw_rect(Rect2(tx2 - 4, gy - 2, 8, sz.y * 0.06), Color(0.3, 0.18, 0.1))
				for i in 14:
					var gx := sz.x * (0.02 + i * 0.07)
					var gyy := gy + sz.y * (0.05 + float(i % 3) * 0.08)
					scene.draw_colored_polygon(PackedVector2Array([Vector2(gx - 5, gyy), Vector2(gx, gyy - 12), Vector2(gx + 5, gyy)]), Color(0.42, 0.62, 0.22))
				for mx in [0.12, 0.7]:
					scene.draw_rect(Rect2(sz.x * mx - 2, gy + 18, 4, 12), Color(0.95, 0.92, 0.85))
					scene.draw_colored_polygon(PackedVector2Array([Vector2(sz.x * mx - 9, gy + 20), Vector2(sz.x * mx, gy + 4), Vector2(sz.x * mx + 9, gy + 20)]), Color(0.85, 0.2, 0.2))
			2:
				# 얼음 동굴: 고드름, 얼음 결정, 반짝이는 바닥 줄
				scene.draw_rect(Rect2(0, 0, sz.x, gy), wall)
				for i in 12:
					var ix := sz.x * (0.02 + i * 0.085)
					var ih := sz.y * (0.1 + float(i % 4) * 0.05)
					scene.draw_colored_polygon(PackedVector2Array([Vector2(ix - sz.x * 0.02, 0), Vector2(ix + sz.x * 0.02, 0), Vector2(ix, ih)]), Color(0.92, 0.98, 1.0, 0.9))
				for i in 6:
					var cx := sz.x * (0.1 + i * 0.16)
					var cy := sz.y * (0.3 + float(i % 2) * 0.1)
					scene.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 12), Vector2(cx + 8, cy), Vector2(cx, cy + 12), Vector2(cx - 8, cy)]), Color(0.85, 0.96, 1.0, 0.8))
				for i in 5:
					var sy := gy + sz.y * (0.06 + i * 0.05)
					scene.draw_line(Vector2(sz.x * 0.05, sy), Vector2(sz.x * 0.95, sy), Color(1, 1, 1, 0.45), 2.0)
			3:
				# 화산: 갈라진 바닥, 용암 웅덩이, 검은 연기 구름
				scene.draw_rect(Rect2(0, 0, sz.x, gy), wall)
				for i in 4:
					var smx := sz.x * (0.15 + i * 0.25)
					scene.draw_circle(Vector2(smx, sz.y * 0.12), sz.y * 0.05, Color(0.2, 0.15, 0.15, 0.7))
					scene.draw_circle(Vector2(smx + 22, sz.y * 0.1), sz.y * 0.04, Color(0.2, 0.15, 0.15, 0.7))
				for i in 3:
					var lx := sz.x * (0.12 + i * 0.3)
					var ly := gy + 14
					scene.draw_colored_polygon(PackedVector2Array([Vector2(lx - 40, ly), Vector2(lx, ly - 10), Vector2(lx + 40, ly), Vector2(lx, ly + 8)]), Color(1, 0.45, 0.1))
					scene.draw_colored_polygon(PackedVector2Array([Vector2(lx - 20, ly), Vector2(lx, ly - 5), Vector2(lx + 20, ly)]), Color(1, 0.8, 0.3))
				for i in 4:
					var cy2 := gy + sz.y * (0.1 + i * 0.07)
					scene.draw_line(Vector2(sz.x * (0.1 + i * 0.2), cy2), Vector2(sz.x * (0.25 + i * 0.2), cy2 + 8), Color(0.9, 0.35, 0.1, 0.8), 2.0)
			4:
				# 드래곤 본거지: 보라 동굴 벽, 보라 수정, 금화 더미, 위에서 내려온 돌 가시
				scene.draw_rect(Rect2(0, 0, sz.x, gy), wall)
				for i in 10:
					var sx := sz.x * (0.03 + i * 0.1)
					var sh := sz.y * (0.08 + float(i % 3) * 0.05)
					scene.draw_colored_polygon(PackedVector2Array([Vector2(sx - sz.x * 0.03, 0), Vector2(sx + sz.x * 0.03, 0), Vector2(sx, sh)]), dark)
				for i in 5:
					var qx := sz.x * (0.08 + i * 0.21)
					var qy := gy - sz.y * (0.02 + float(i % 2) * 0.04)
					scene.draw_colored_polygon(PackedVector2Array([Vector2(qx - 9, qy), Vector2(qx, qy - 30), Vector2(qx + 9, qy)]), Color(0.72, 0.42, 0.95))
					scene.draw_colored_polygon(PackedVector2Array([Vector2(qx + 6, qy), Vector2(qx + 14, qy - 18), Vector2(qx + 20, qy)]), Color(0.85, 0.6, 1.0))
				for i in 3:
					var gx := sz.x * (0.15 + i * 0.35)
					var gyy := gy + sz.y * 0.12
					for k in 4:
						scene.draw_rect(Rect2(gx - 14, gyy - k * 5, 28, 5), Color(1, 0.8, 0.2) if k % 2 == 0 else Color(0.95, 0.68, 0.15))
			5:
				# 드래곤 재도전 둥지: 나뭇가지 벽, 큰 둥지와 보라 알
				scene.draw_rect(Rect2(0, 0, sz.x, gy), wall)
				for i in 16:
					var bx := sz.x * (float(i) / 15.0)
					scene.draw_line(Vector2(bx - 30, gy * (0.15 + float(i % 4) * 0.2)), Vector2(bx + 40, gy * (0.25 + float(i % 3) * 0.2)), wall.lightened(0.15), 4.0)
				var nx := sz.x * 0.5
				var ny := gy + sz.y * 0.1
				for k in 3:
					scene.draw_circle(Vector2(nx - 26 + k * 26, ny - 18), 16.0, [Color(0.75, 0.6, 0.95), Color(0.6, 0.75, 1.0), Color(0.85, 0.7, 1.0)][k])
				scene.draw_colored_polygon(PackedVector2Array([Vector2(nx - 90, ny - 14), Vector2(nx + 90, ny - 14), Vector2(nx + 70, ny + 14), Vector2(nx - 70, ny + 14)]), Color(0.5, 0.34, 0.18))
				for k in 7:
					scene.draw_line(Vector2(nx - 95 + k * 25, ny - 12), Vector2(nx - 75 + k * 25, ny + 10), Color(0.35, 0.22, 0.12), 3.0)
			6:
				# 똥의 신 제단: 금빛 기둥과 빛줄기
				scene.draw_rect(Rect2(0, 0, sz.x, gy), wall)
				scene.draw_colored_polygon(PackedVector2Array([Vector2(sz.x * 0.4, 0), Vector2(sz.x * 0.6, 0), Vector2(sz.x * 0.72, gy), Vector2(sz.x * 0.28, gy)]), Color(1, 0.95, 0.6, 0.35))
				for px in [0.1, 0.3, 0.7, 0.9]:
					scene.draw_rect(Rect2(sz.x * px - 16, gy * 0.15, 32, gy * 0.85), Color(1, 0.82, 0.3))
					scene.draw_rect(Rect2(sz.x * px - 24, gy * 0.1, 48, 12), Color(0.95, 0.7, 0.2))
					scene.draw_rect(Rect2(sz.x * px - 6, gy * 0.2, 6, gy * 0.75), Color(1, 0.92, 0.6))
				for i in 6:
					var sy2 := gy + sz.y * (0.05 + i * 0.05)
					scene.draw_line(Vector2(sz.x * 0.05, sy2), Vector2(sz.x * 0.95, sy2), ground_c.lightened(0.15), 2.0)
			7:
				# 뭉게뭉게 구름 왕국 (제안): 파란 하늘, 몽실 구름, 무지개
				var rb := [Color(1, 0.4, 0.4), Color(1, 0.72, 0.3), Color(1, 0.95, 0.4), Color(0.45, 0.85, 0.45), Color(0.4, 0.62, 1.0), Color(0.68, 0.45, 0.95)]
				for k in rb.size():
					scene.draw_arc(Vector2(sz.x * 0.72, gy), sz.y * 0.5 - k * 9.0, PI, TAU, 40, rb[k], 9.0)
				for c in [[0.15, 0.2, 34.0], [0.45, 0.12, 26.0], [0.85, 0.3, 30.0], [0.3, 0.5, 22.0]]:
					for k in 3:
						scene.draw_circle(Vector2(sz.x * c[0] + (k - 1) * c[2] * 0.9, sz.y * c[1] + (0.0 if k == 1 else c[2] * 0.3)), c[2] * (1.2 if k == 1 else 0.85), Color(1, 1, 1))
				for k in 7:
					scene.draw_circle(Vector2(sz.x * (k / 6.0), gy + 4), 30.0, Color(0.97, 0.98, 1.0))
			8:
				# 반짝반짝 우주 똥별 (제안): 깜깜한 우주, 별, 고리 행성
				scene.draw_rect(Rect2(0, 0, sz.x, gy), Color(0.05, 0.04, 0.14))
				var r := RandomNumberGenerator.new()
				r.seed = 9
				for i in 40:
					scene.draw_circle(Vector2(r.randf() * sz.x, r.randf() * gy), r.randf_range(1.5, 3.5), Color(1, 1, 0.85, r.randf_range(0.5, 1.0)))
				var pc := Vector2(sz.x * 0.8, gy * 0.38)
				scene.draw_circle(pc, 38.0, Color(0.95, 0.6, 0.3))
				scene.draw_arc(pc, 58.0, 0.2, PI - 0.2, 30, Color(1, 0.88, 0.55), 6.0)
				scene.draw_circle(Vector2(sz.x * 0.16, gy * 0.3), 22.0, Color(0.85, 0.85, 0.9))
				for i in 5:
					scene.draw_circle(Vector2(sz.x * (0.1 + i * 0.2), gy + sz.y * 0.12), 14.0, ground_c.darkened(0.3))
			9:
				# 거꾸로 그림자 제국 (제안): 어두운 성벽, 보라 불꽃, 노란 눈
				scene.draw_rect(Rect2(0, 0, sz.x, gy), wall)
				for i in 9:
					scene.draw_rect(Rect2(sz.x * i / 9.0 + 4, 0, sz.x / 18.0, sz.y * 0.05), wall.lightened(0.12))
				for fx in [0.12, 0.88]:
					scene.draw_rect(Rect2(sz.x * fx - 10, gy * 0.45, 20, gy * 0.55), Color(0.12, 0.1, 0.16))
					scene.draw_colored_polygon(PackedVector2Array([Vector2(sz.x * fx - 16, gy * 0.45), Vector2(sz.x * fx, gy * 0.2), Vector2(sz.x * fx + 16, gy * 0.45)]), Color(0.75, 0.35, 1.0))
				for ex in [0.35, 0.65]:
					for sx in [-9.0, 9.0]:
						scene.draw_circle(Vector2(sz.x * ex + sx, gy * 0.35), 5.0, Color(1, 0.85, 0.3))
		)
	holder.add_child(scene)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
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
	var hero: Node3D = HeroModels.make_dressed(Save.survivor_hero())
	hero.scale = Vector3.ONE * 1.0
	vp.add_child(hero)
	return mask
