extends "res://scripts/stage_base.gd"
## 똥제국 서바이버 (제안: 원작에 없는 놀이 방식, 장르만 따르고 특정 게임을 베끼지 않아요).
## 첫 무대: 5장 성 안 마당. 위에서 내려다보며 5분 버티고 똥 대마왕을 물리쳐요.
##
## 조작: 화면 아무 데나 손가락을 대고 끌면 그쪽으로 걸어요 (컴퓨터에서는 WASD나 화살표).
## 공격은 알아서 해요. 레벨업하면 카드 3장 중 하나를 골라요.
##
## 화면 좌표: 왕자가 늘 화면 CENTER에 있어요. 화면 점 = 마당 점 - 왕자 + CENTER.

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const View := preload("res://scenes/survivor/view3d_survivor.gd")
const SkillCard := preload("res://scenes/survivor/skill_card.gd")
const DeathPortrait := preload("res://scenes/survivor/death_portrait.gd")
const Ads := preload("res://scripts/ads.gd")
const Leaderboard := preload("res://scripts/leaderboard.gd")
const Rank := preload("res://scripts/rank.gd")
const PowerSaver := preload("res://scripts/power_saver.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Stats := preload("res://scripts/stats.gd")
const FlagIcon := preload("res://scripts/art/flag_icon.gd")
const SELECT_SCENE := "res://scenes/title/chapter_select.tscn"
const HERO_SCENE := "res://scenes/survivor/hero_select.tscn"
const RAID_SCENE := "res://scenes/survivor/raid_select.tscn"
const TOWER_SCENE := "res://scenes/survivor/tower_select.tscn"
const ODD_SCENE := "res://scenes/survivor/odd_select.tscn"
const OddDay := preload("res://scripts/odd_day.gd")
const Combos := preload("res://scripts/combos.gd")
const ItemNav := preload("res://scenes/survivor/item_nav.gd")
const ResultItems := preload("res://scenes/survivor/result_items.gd")
const Titles := preload("res://scripts/titles.gd")
const Codex := preload("res://scripts/codex.gd")
const Badges := preload("res://scripts/badges.gd")
const Stickers := preload("res://scripts/stickers.gd")
const Skins := preload("res://scripts/skins.gd")
const Pets := preload("res://scripts/pets.gd")
const Charms := preload("res://scenes/survivor/charms.gd")
const Gags := preload("res://scripts/gags.gd")
const UserLevel := preload("res://scripts/user_level.gd")
const LevelUI := preload("res://scenes/title/level_ui.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const Daily := preload("res://scripts/daily_missions.gd")
const CENTER := Vector2(360, 640)    # 세로 화면 가운데
const JOY_R := 90.0

var rules
var move := Vector2.ZERO
var _touching := false
var _origin := Vector2.ZERO
var _finger := Vector2.ZERO
var _hit_sound_cd := 0.0
var _gag_cd := 0.0
var _more_cd := 0.0      # 새 개그(2026-12-11) 말풍선이 겹치지 않게 쉬는 시간
var _low_cd := 0.0
var _gem_quip_cd := 0.0
var _min_said := 0
var _fart_t := 8.0
var _runes_full := false    # 판 시작 때 룬 칸이 다 찼는지 (매일 미션)
var _boss_n := 0        # 이번 판에 쓰러뜨린 보스 수 (칭호 미션용)
var _fart_n := 0         # 이번 판에 뀐 방귀 수 (결과 칭호용)
var _taken := 0.0        # 이번 판에 받은 피해 합 (결과 칭호용)
const KILL_GAGS := ["뽀직!", "으악 냄새!", "엄마~!", "꾸에엑", "내 똥꼬!", "퐁!", "변기로 돌아갈래!", "물 내려줘~", "뿌직!"]
const HURT_GAGS := ["아야 내 엉덩이!", "으앙!", "냄새나!", "반칙이야!"]
const LOSE_GAGS := ["똥꼬에 힘이 빠졌어요...", "변기로 휘리릭~", "잠깐 화장실 다녀올게요!", "으앙, 물 내려가요~"]
var _crit_cd := 0.0
var _hurt_flash_cd := 0.0
var _shown_level := 1

var joy: Control
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var muscle_bar: ProgressBar    # 똥건 전용 근육 게이지 (표시만)
var muscle_text: Label
var _muscle_prev := 0.0
var _muscle_n := 0
const MUSCLE_NEXT := {"arm": "다음 근육: 팔", "leg": "다음 근육: 다리", "belly": "다음 근육: 배", "head": "다음 근육: 머리"}
## 근육이 커질 때 나오는 한마디 (부위마다 1~3단계)
const MUSCLE_WORDS := {"arm": ["팔 불끈!", "알통 빵빵!", "왕팔뚝 완성!"], "leg": ["다리 불끈!", "말벅지!", "왕다리 완성!"],
	"belly": ["배 불끈!", "배가 탱탱!", "강철 배 완성!"], "head": ["머리 불끈!", "돌머리!", "왕머리 완성!"]}
var time_label: Label
var storm_label: Label
var affinity_label: Label    # 무대 궁합 표시 (좋음 초록 / 나쁨 빨강)
var best_label: Label
var _best_time := 0.0
var _record_shown := true
var info_label: Label
var god_button: Button
var god_info: Label
var buff_label: Label    # 공격력·방어력 콩 남은 시간
var boss_bar: ProgressBar
var boss_label: Label
var boss_labels: Array = []
var boss_bars: Array = []
var skills_label: Label
var dmg_label: Label    # 게임 중 스킬별 피해 (2026-11-29 사용자: "게임 중에도 어떤 스킬이 데미지를 얼마나 주고 있는지")
var hp_text: Label


func _init() -> void:
	portrait_layout = true


func _setup() -> void:
	rules = Rules.new()
	Stats.count("run")    # 익명 통계: 서바이버 판 수
	var raid_run: bool = Rules.raid_mode    # 레이드 창에서 왔으면 한 번만 레이드로 (다시 불러오면 평소 판)
	var raid_kind: String = Rules.raid_pick
	Rules.raid_mode = false
	var tower_run: bool = Rules.tower_mode    # 탑 창에서 왔으면 한 번만 탑으로
	Rules.tower_mode = false
	var odd_id: String = Rules.odd_mode    # 황당 규칙 창에서 왔으면 한 번만 그 규칙으로
	Rules.odd_mode = ""
	var odd_run := odd_id != ""
	rules.set_hard(Save.survivor_hard() and not raid_run and not tower_run and not odd_run, Save.survivor_hell() and not tower_run and not odd_run)
	rules.set_stage(Rules.RAID_STAGE if raid_run else (Rules.TOWER_STAGE if tower_run else (Rules.ODD_STAGE if odd_run else mini(Save.survivor_stage(), _open_stages() - 1))))
	Sound.survivor_music = "raid" if raid_run else String(Rules.STAGES[rules.stage].music)
	Sound.storm_music(false)
	var hid := Save.survivor_hero()
	if not Save.hero_unlocked(hid, int(Rules.HEROES.get(hid, {"cost": 0}).cost)):
		hid = "kid"
	rules.set_hero(hid)
	rules.apply_hero_level(Save.hero_level(hid))    # 캐릭터마다 따로 올린 Lv
	rules.apply_hero_star(Save.hero_star(hid))    # 캐릭터 초월 ★
	var sk := {}
	var sks := {}
	for sid in Rules.kit_of(hid):
		sk[sid] = Save.skill_level(hid, sid)
		sks[sid] = Save.skill_star(hid, sid)
	rules.apply_skill_levels(sk, sks)    # 스킬별 강화
	Save.migrate_equip_split(Rules.retired_equip())
	var eq: Array = []
	var eq_lv := {}
	var eq_star := {}
	for slot in Rules.EQUIP_SLOTS:
		var eid := Save.equipped(slot, hid)
		if eid != "" and Save.equip_owned(eid):
			eq.append(eid)
			eq_lv[eid] = Save.equip_level(eid)
			eq_star[eid] = Save.equip_dup(eid)
	rules.apply_equip(eq, eq_lv, eq_star)
	for sk_def in Skins.LIST:    # 아직 못 가진 스킨은 보스에게서 나올 수 있어요 (2026-12-13 수집)
		if Skins.owned(String(sk_def.id)):
			rules.skin_have.append(String(sk_def.id))
	for oid in Rules.EQUIP:    # 아직 못 가진 옷 = 이번 판에 드랍될 수 있는 옷 (이 영웅 것은 outfit_pool, 다른 영웅 것은 outfit_pool_other)
		if Rules.EQUIP[oid].hero != hid and not bool(Rules.EQUIP[oid].get("retired", false)) and (rules.hard or not Rules.is_hard_outfit(String(oid))) and (rules.hell or not Rules.is_hell_outfit(String(oid))) and (not Save.equip_owned(String(oid)) or Rules.legend_dup_max(String(oid)) > 0):
			rules.outfit_pool_other.append(String(oid))
		if Rules.EQUIP[oid].hero == hid and not bool(Rules.EQUIP[oid].get("retired", false)) and (rules.hard or not Rules.is_hard_outfit(String(oid))) and (rules.hell or not Rules.is_hell_outfit(String(oid))) and (not Save.equip_owned(String(oid)) or Rules.legend_dup_max(String(oid)) > 0):
			rules.outfit_pool.append(String(oid))
		if Rules.legend_dup_max(String(oid)) > 0 and Save.equip_owned(String(oid)) and not bool(Rules.EQUIP[oid].get("retired", false)):
			rules.outfit_dups[String(oid)] = Save.equip_dup(String(oid))    # 가진 전설 옷 = 또 나오면 별
	rules.apply_title(Titles.current_fx(), Titles.power())    # 단 칭호
	rules.apply_skin_fx(Skins.color_fx(hid))    # 끼운 몸 색 효과
	rules.apply_skin_fx(Pets.fx())    # 끼운 펫 효과 (2026-12-19)
	rules.apply_charm(Charms.equipped(hid))    # 끼운 부적 (영웅마다 한 개)
	rules.apply_runes(Runes.fx_for_hero(hid))    # 끼운 룬
	rules.rune_plan = Runes.plan_run(rules.rng, Rules.kit_of(hid), rules.stage, 1.0, rules.hard, rules.hell)    # 이번 판에 나올 룬
	_runes_full = Runes.all_filled(hid)
	if raid_run:
		rules.start_raid(raid_kind)
	if tower_run:
		rules.start_tower(Save.tower_start_floor(), Save.tower_snapshot())
	if odd_run:
		rules.start_odd(odd_id)
	add_view3d(View)
	if view3d:
		view3d.set_hero_star(rules.hero_star)    # 캐릭터 초월 ★3: 금빛 오라
		view3d.set_pet(Pets.equipped())    # 영웅 옆을 따라다니는 펫
	_build_hud()
	# 긴 폰·태블릿 (2026-12-01 주인님 "화면에 꽉 안 차네"): 위 표시는 위 끝, 아래 버튼은 아래 끝,
	# 카드·결과·멈춤 창은 가운데. 적이 나오는 테두리도 더 보이는 만큼 넓혀요.
	ScreenMode.fit(overlay_root)
	_pin_hud.call_deferred()
	_set_gag.call_deferred()
	var vs := ScreenMode.view_size(get_tree())
	rules.view_stretch = maxf(1.0, (vs.y / vs.x) / (1280.0 / 720.0))


func _pin_hud() -> void:
	ScreenMode.pin_edges(hud_root)


func _intro_pages() -> Array:
	# 설명 장은 처음 한 번만 (2026-12-29 첫 플레이 다듬기): 매 판마다 두 장을 눌러 넘기게 하면 지루해서,
	# 모드(서바이버·레이드·탑)마다 한 번 본 뒤에는 바로 시작해요. 처음 화면 도움말에서 다시 볼 수 있게 키는 그대로 둬요.
	var seen_key := "intro_seen_raid" if rules.raid else ("intro_seen_tower" if rules.tower else "intro_seen_survivor")
	if bool(Save.get_value(seen_key, false, "display")):
		return []
	Save.set_value(seen_key, true, "display")
	if rules.raid:
		var circles := "빨간 동그라미가 떠요" if rules.raid_kind == "mutant" else "빨간 먹물 동그라미가 여러 개 떠요"
		return ["혼자 하는 레이드\n\n%s이 나타났어요!\n%d분 안에 체력을 다 깎아요." % [rules.boss_name(rules.raid_kind), int(rules.raid_time() / 60.0)],
			"어떻게 할까요?\n\n• 손가락으로 끌어서 걸어요, 공격은 알아서!\n• %d초마다 %s\n  2초 뒤 쾅! 동그라미 밖으로 피해요\n• 졸개를 잡아 레벨 업, 카드로 더 강해져요\n• 쓰러지거나 시간이 끝나면 실패예요" % [int(Remote.num(Rules.RAID_BOSSES[rules.raid_kind].interval)), circles]]
	if rules.odd != "":
		var oi := OddDay.info(rules.odd)
		return ["오늘의 황당 규칙\n\n%s\n%s" % [String(oi.name), String(oi.short)],
			"어떻게 할까요?\n\n• %s\n• %d초만 버티면 성공, 보스는 없어요\n• 오늘 첫 성공이면 도장 1개와 똥전을 받아요" % [String(oi.desc).replace("\n", "\n  "), int(OddDay.secs())]]
	if rules.tower:
		return ["무한의 탑\n\n%d층부터 시작해요!\n층은 끝없이 올라가요." % rules.tower_floor,
			"어떻게 할까요?\n\n• %d초 버티면 다음 층, 층을 깰 때 체력이 조금 차요\n• 5층마다 중간 보스, 10층마다 대마왕을 잡아요\n• 10층을 깨면 체크포인트! 스킬도 저장돼서 다음엔 거기서 시작해요\n• 층이 오를수록 적이 계속 세져요\n• 쓰러지면 끝, 깬 층만큼 보상을 받아요" % int(Remote.num("tower_floor_sec"))]
	var aff: float = rules.affinity()
	var aff_t := ""
	if aff > 1.0:
		aff_t = "\n무대 궁합 좋음! 이 무대에선 더 강해요 (+%d%%)" % int(round((aff - 1.0) * 100.0))
	elif aff < 1.0:
		aff_t = "\n무대 궁합 별로... 이 무대에선 조금 약해요 (%d%%)" % int(round((aff - 1.0) * 100.0))
	return [
		"똥제국 서바이버\n\n%s에 똥 무사들이 끝없이 몰려와요!\n1분 40초마다 중간 보스, 5분을 버티면 %s이 나타나요.%s" % [String(Rules.STAGES[rules.stage].name), rules.boss_name("demon"), aff_t],
		"어떻게 할까요?\n\n• 손가락으로 화면을 끌면 그쪽으로 걸어요\n• 공격은 내 똥이 알아서 해요\n• 적이 떨어뜨린 똥 구슬을 모으면 레벨 업!\n  카드 3장 중 하나를 골라 강해져요\n• 빨간 생명력 똥은 체력, 파란 자석 똥은 구슬을 몽땅 끌어와요\n• 게이지가 차면 '각성!' 버튼: 5초 동안 각성\n  공격력과 공격 속도 UP, 이동 속도 UP, 안 아파요!",
	]


# ------------------------------------------------------------------ 화면 위 표시

func _build_hud() -> void:
	# 2026-11-29 사용자 "UI 귀엽고 깔끔하게": 흰 둥근 카드 + 코코아 글자
	xp_bar = _bar(Vector2(10, 6), Vector2(700, 16), Color(1, 0.82, 0.3))
	_hud_card(Vector2(12, 30), Vector2(340, 88))
	var hearts := HudHeart.new()
	hearts.position = Vector2(42, 56)
	hud_root.add_child(hearts)
	hp_bar = _bar(Vector2(72, 42), Vector2(266, 28), Color(1, 0.45, 0.52))
	hp_text = hud_label(Vector2(72, 40), 21)
	hp_text.size = Vector2(266, 30)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_text.add_theme_constant_override("outline_size", 6)
	hp_text.add_theme_color_override("font_outline_color", Color(0.6, 0.15, 0.25))
	info_label = hud_label(Vector2(30, 76), 25, Cute.COCOA)
	info_label.add_theme_constant_override("outline_size", 0)
	_hud_card(Vector2(392, 30), Vector2(196, 70))
	time_label = hud_label(Vector2(380, 30), 50, Cute.COCOA)
	time_label.size = Vector2(220, 66)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_label.add_theme_constant_override("outline_size", 0)
	# 무대 궁합 (2026-12-13 주인님 "이기고 지는 걸 바로 알 수 있게"): 체력 카드 바로 아래 늘 보이는 한 줄
	var aff_txt: String = rules.affinity_badge(rules.hero_id, rules.stage, rules.raid)
	affinity_label = hud_label(Vector2(12, 122), 24, Color(0.75, 1, 0.7) if rules.affinity() > 1.0 else Color(1, 0.7, 0.68))
	affinity_label.size = Vector2(340, 34)
	affinity_label.text = Cute.t(aff_txt)
	affinity_label.visible = aff_txt != ""
	affinity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	affinity_label.add_theme_constant_override("outline_size", 7)
	affinity_label.add_theme_color_override("font_outline_color", Color(0.1, 0.4, 0.15) if rules.affinity() > 1.0 else Color(0.5, 0.1, 0.12))
	# 최고 기록 (2026-11-28 사용자: "점점 강해져서 시간을 늘리는 게 목표")
	best_label = hud_label(Vector2(380, 102), 22, Color(1, 0.85, 0.4))
	best_label.size = Vector2(220, 28)
	# 똥 폭풍 단계 표시 (2026-12-04): 시간 카드 바로 아래. 최고 기록 글자와 안 겹치게 그 아래 칸
	storm_label = hud_label(Vector2(380, 148), 26, Color(1, 0.62, 0.28))
	storm_label.size = Vector2(220, 32)
	storm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	storm_label.add_theme_constant_override("outline_size", 7)
	storm_label.add_theme_color_override("font_outline_color", Color(0.35, 0.12, 0.05))
	storm_label.visible = false
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best_time = Save.survivor_best()
	_record_shown = _best_time <= 0.0
	# 똥건 근육 게이지 (2026-12-06 주인님 "확인이 안 돼", "화면이 덮치잖아"): 가운데를 가리지 않게 왼쪽 아래, 늘 보이는 한 줄
	muscle_bar = _bar(Vector2(14, 922), Vector2(340, 30), Color(1, 0.5, 0.2))
	muscle_text = hud_label(Vector2(14, 920), 21)
	muscle_text.size = Vector2(340, 34)
	muscle_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	muscle_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	muscle_text.add_theme_constant_override("outline_size", 6)
	muscle_text.add_theme_color_override("font_outline_color", Color(0.45, 0.2, 0.05))
	muscle_bar.visible = false
	muscle_text.visible = false
	boss_label = hud_label(Vector2(40, 196), 26, Color(1, 0.75, 0.75))
	boss_label.size = Vector2(640, 30)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = _bar(Vector2(40, 230), Vector2(640, 22), Color(0.7, 0.2, 0.85))
	boss_label.visible = false
	boss_bar.visible = false
	boss_labels = [boss_label]
	boss_bars = [boss_bar]
	# 보스가 여럿이면 체력바도 여러 줄 (2026-11-28 사용자: "두 마리의 체력바가 안 나와")
	for i in range(1, 3):
		var l := hud_label(Vector2(40, 196 + i * 62), 26, Color(1, 0.75, 0.75))
		l.size = Vector2(640, 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.visible = false
		var bb := _bar(Vector2(40, 230 + i * 62), Vector2(640, 22), Color(0.7, 0.2, 0.85))
		bb.visible = false
		boss_labels.append(l)
		boss_bars.append(bb)
	god_button = make_button("각성!", Vector2(180, 110), 40, Color(1, 0.78, 0.2))
	god_button.name = "Btn_각성"
	god_button.position = Vector2(520, 1150)
	god_button.pressed.connect(_on_awaken)
	hud_root.add_child(god_button)
	# 각성 중에 무엇이 좋아졌는지 크게 보여줘요
	god_info = hud_label(Vector2(20, 266), 26, Color(1, 0.88, 0.3))
	god_info.size = Vector2(680, 90)
	god_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART    # 긴 설명이 오른쪽에서 잘리지 않게 줄바꿈
	god_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	god_info.text = "★ 똥의 신 5초 ★\n공격력 2배, 공격 속도 UP, 이동 속도 UP, 안 아파요!"
	god_info.visible = false
	buff_label = hud_label(Vector2(20, 360), 30, Color(1, 0.9, 0.5))
	buff_label.size = Vector2(680, 44)
	buff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buff_label.visible = false
	dmg_label = hud_label(Vector2(20, 1010), 21, Color(1, 0.95, 0.8))
	dmg_label.size = Vector2(420, 130)
	dmg_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	dmg_label.modulate.a = 0.85
	skills_label = hud_label(Vector2(20, 1150), 22)
	skills_label.size = Vector2(480, 110)
	skills_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skills_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# 아래쪽 스킬·피해 글은 스틱과 겹치지 않게 오른쪽 아래로 옮기고, 버튼으로 접고 펼쳐요 (기본: 접힘)
	dmg_label.position = Vector2(20, 960)
	dmg_label.size = Vector2(360, 110)
	dmg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	skills_label.position = Vector2(20, 1070)
	skills_label.size = Vector2(400, 120)
	skills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_info_open = bool(Save.get_value("hud_info_open", false, "display"))
	_info_btn = Cute.button("", Vector2(128, 56), 22, Color(0.6, 0.75, 1.0))
	_info_btn.position = Vector2(20, 1200)    # 왼쪽 끝 아래 (2026-12-15 오빠: 정보 보기는 왼쪽 끝으로)
	_info_btn.pressed.connect(func() -> void:
		_info_open = not _info_open
		Save.set_value("hud_info_open", _info_open, "display")
		_apply_info_open())
	hud_root.add_child(_info_btn)
	_apply_info_open()
	var nav := ItemNav.new()    # 떨어진 아이템 길잡이 화살표
	nav.set_meta("_fit_done", true)    # 화면 전체에 그려요 (긴 폰 맞춤에서 옮기지 않게)
	nav.stage = self
	hud_root.add_child(nav)
	joy = Joystick.new()
	joy.set_anchors_preset(Control.PRESET_FULL_RECT)
	joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(joy)
	_refresh_hud()


## 화면 위 흰 둥근 카드
func _hud_card(pos: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.94, 0.92)
	sb.set_corner_radius_all(26)
	sb.set_border_width_all(3)
	sb.border_width_bottom = 6
	sb.border_color = Color(0.93, 0.8, 0.75)
	sb.shadow_color = Color(0.2, 0.05, 0.15, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	sb.anti_aliasing = true
	p.add_theme_stylebox_override("panel", sb)
	p.position = pos
	p.size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(p)
	return p


class HudHeart extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var Cute2 = load("res://scripts/art/cute.gd")
		Cute2.heart(self, Vector2.ZERO + Vector2(0, -2), 21.0, Color(0.43, 0.26, 0.17), false)
		Cute2.heart(self, Vector2(0, -2), 17.0, Color(1, 0.4, 0.5))


func _bar(pos: Vector2, size: Vector2, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = size
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.43, 0.26, 0.17, 0.35)
	bg.set_corner_radius_all(int(size.y / 2))
	bg.set_border_width_all(3)
	bg.border_color = Color(0.43, 0.26, 0.17, 0.9)
	bg.anti_aliasing = true
	var fg := StyleBoxFlat.new()
	fg.bg_color = color
	fg.set_corner_radius_all(int(size.y / 2))
	fg.set_border_width_all(3)
	fg.border_color = Color(0.43, 0.26, 0.17, 0.9)
	fg.border_width_bottom = 5    # 아래가 살짝 두꺼워 통통해 보여요
	fg.anti_aliasing = true
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	hud_root.add_child(b)
	return b


func _refresh_hud() -> void:
	hp_bar.max_value = rules.max_hp
	hp_bar.value = maxf(rules.hp, 0.0)
	var shown_max := int(ceil(rules.max_hp))
	var shown_hp := mini(int(ceil(maxf(rules.hp, 0.0))), shown_max)
	hp_text.text = "%d / %d" % [shown_hp, shown_max]
	xp_bar.max_value = rules.xp_needed()
	xp_bar.value = rules.xp
	var is_gun: bool = rules.hero_id == "ddonggun"
	muscle_bar.visible = is_gun
	muscle_text.visible = is_gun
	if is_gun:
		muscle_bar.max_value = 1.0
		muscle_bar.value = rules.muscle_gauge
		var mn: String = rules.muscle_next()
		muscle_text.text = "온몸 근육 완성!" if mn == "" else String(MUSCLE_NEXT[mn])
		if rules.muscle_gauge < _muscle_prev - 0.01:
			muscle_bar.modulate = Color(1, 0.4, 0.4) if rules.muscle_total() == _muscle_n else Color(1.6, 1.5, 0.9)    # 맞아서 줄면 빨강, 근육이 커지면 노랑
		muscle_bar.modulate = muscle_bar.modulate.lerp(Color.WHITE, 0.15)
		_muscle_prev = rules.muscle_gauge
		_muscle_n = rules.muscle_total()
	var left: float = maxf(Rules.BOSS_TIME - rules.time, 0.0)
	if rules.odd != "":
		time_label.text = time_text(maxf(OddDay.secs() - rules.time, 0.0))
		best_label.text = String(OddDay.info(rules.odd).name)
	elif rules.tower:
		time_label.text = "%d층" % rules.tower_floor
		best_label.text = "최고 %d층" % maxi(Save.tower_best(), rules.tower_floor - 1)
		if rules.tower_is_boss_floor():
			best_label.text = "보스 층!"
		elif rules.tower_cond != "":
			best_label.text = String(Rules.TOWER_COND_NAME[rules.tower_cond])
	elif rules.raid:
		time_label.text = time_text(maxf(rules.raid_time() - rules.time, 0.0))
		best_label.text = ""
	elif rules.endless:
		time_label.text = "∞ " + time_text(rules.time)
	else:
		time_label.text = time_text(left) if not rules.boss_spawned else "보스!"
	var sg: int = rules.storm_stage
	storm_label.visible = sg > 0
	best_label.visible = sg == 0    # 같은 자리를 폭풍 단계가 써요
	if sg > 0:
		storm_label.text = "똥폭풍 %d단계" % sg
	if rules.raid or rules.tower or rules.odd != "":
		_record_shown = true
	elif _best_time > 0.0 and sg == 0:
		best_label.text = ("최고 %s" % time_text(_best_time)) if rules.time < _best_time else "신기록 도전 중!"
	if not _record_shown and rules.time > _best_time:
		_record_shown = true
		impact(CENTER + Vector2(0, -200), "신기록! 계속 버텨요!", Color(1, 0.85, 0.3), 1.2)
		_sfx("power", 1.3, -2.0)
	info_label.text = "Lv %d   물리친 적 %d" % [rules.level, rules.kills]
	_skills_t -= get_process_delta_time()
	if _info_open and _skills_t <= 0.0:    # 접혀 있으면 만들지 않고, 펼쳤어도 0.3초에 한 번만 (매 프레임 글 만들기 방지)
		_skills_t = 0.3
		var parts: Array = []
		for id in rules.weapons:
			parts.append((Rules.WEAPONS[id].evo + "★") if rules.evolved.has(id) else "%s%d" % [rules.weapon_name(id), rules.weapons[id]])
		for id in rules.passives:
			parts.append("%s%d" % [rules.passive_name(id), rules.passives[id]])
		for id in rules.traits:
			parts.append("%s×%d" % [Rules.TRAITS[id].name, rules.traits[id]])
		skills_label.text = "  ".join(parts)
		var rep: Array = rules.damage_report()
		var total := 0.0
		for r in rep:
			total += float(r[1])
		var lines: Array = []
		for i in mini(rep.size(), 4):
			lines.append("%s  %s (%d%%)" % [String(rep[i][0]), big_num(float(rep[i][1])), roundi(100.0 * float(rep[i][1]) / maxf(total, 1.0))])
		dmg_label.text = "\n".join(lines)
	var bl := ""
	if rules.atk_bean > 0.0:
		bl += "공격력 콩 %d초" % int(ceil(rules.atk_bean))
	if rules.def_bean > 0.0:
		bl += ("   " if bl != "" else "") + "방어력 콩 %d초" % int(ceil(rules.def_bean))
	buff_label.text = bl
	buff_label.visible = bl != "" and phase == Phase.PLAY
	var ready: bool = rules.god_gauge >= 1.0 and rules.god_left <= 0.0
	god_button.visible = phase == Phase.PLAY
	god_button.disabled = not ready
	god_info.visible = rules.god_left > 0.0 and phase == Phase.PLAY
	if god_info.visible:
		god_info.modulate.a = 0.75 + sin(Time.get_ticks_msec() * 0.008) * 0.25
	if rules.god_left > 0.0:
		god_button.text = "%s %d" % [String(rules.god_info_of().get("short", "각성")), int(ceil(rules.god_left))]    # 똥마다 각성 이름 (꼬마똥은 왕똥)
	elif ready:
		god_button.text = "각성!"
	else:
		god_button.text = "각성\n%d%%" % int(rules.god_gauge * 100.0)    # 2026-12-29 처음엔 뭔지 몰라서 이름도 같이
	var bosses: Array = _bosses()
	_update_theme(bosses)
	for i in boss_bars.size():
		var on := i < bosses.size()
		boss_labels[i].visible = on
		boss_bars[i].visible = on
		if on:
			var b: Dictionary = bosses[i]
			boss_labels[i].text = rules.boss_name(String(b.kind))
			if rules.raid and String(b.kind) == rules.raid_kind:
				boss_labels[i].text += "  %d%%" % int(ceil(100.0 * maxf(b.hp, 0.0) / maxf(b.max_hp, 1.0)))
			boss_bars[i].max_value = b.max_hp
			boss_bars[i].value = maxf(b.hp, 0.0)
	god_info.position.y = 266 + maxi(bosses.size() - 1, 0) * 62
	buff_label.position.y = 360 + maxi(bosses.size() - 1, 0) * 62


## 보스가 있으면 보스 곡 (대마왕·드래곤은 더 웅장하게), 없으면 무대 곡
func _update_theme(bosses: Array) -> void:
	var kind := String(Rules.STAGES[rules.stage].music)
	if not bosses.is_empty():
		if String(bosses[0].kind) == "mutant" or String(bosses[0].kind) == "octo":
			kind = "raid"
		elif String(bosses[0].kind) == "demon":
			kind = "dragon" if rules.is_dragon_stage() else "demon"
		else:
			kind = "boss"
	if kind != _theme:
		_theme = kind
		Sound.survivor_theme(kind)


var _theme := ""


## 화면에 있는 보스들 (대마왕이 맨 위)
func _bosses() -> Array:
	var out: Array = []
	for e in rules.enemies:
		if e.boss:
			out.append(e)
	out.sort_custom(func(a, b): return a.kind == "demon" and b.kind != "demon")
	return out.slice(0, 3)


func _big_enemy() -> Dictionary:
	var best: Dictionary = {}
	for e in rules.enemies:
		if e.boss and (best.is_empty() or e.kind == "demon"):
			best = e
	return best


# ------------------------------------------------------------------ 좌표

func world_to_screen(w: Vector2) -> Vector2:
	if view3d:
		return view3d.screen_of(w)
	return w - rules.hero + CENTER


func screen_to_world(p: Vector2) -> Vector2:
	return p - CENTER + rules.hero


# ------------------------------------------------------------------ 플레이

func _on_play_started() -> void:
	Sound.play("power", 1.0, -2.0)
	Ads.warm_up()    # 쓰러졌을 때 바로 볼 수 있게 광고를 미리 불러 둬요
	if view3d:
		view3d.comic(CENTER + Vector2(0, -120), "버텨라!", Color(1, 0.85, 0.2), 1.2)
		var ab: String = rules.affinity_badge(rules.hero_id, rules.stage, rules.raid)
		if ab != "":
			view3d.comic(CENTER + Vector2(0, -40), ab, Color(0.6, 1, 0.6) if rules.affinity() > 1.0 else Color(1, 0.55, 0.5), 1.2)


## 새 개그: 판 시작 인사·1분마다 한마디·체력이 얼마 안 남았을 때 외침 (말풍선만, 계산엔 손대지 않아요)
func _more_gags() -> void:
	if not Gags.more() or not view3d or phase != Phase.PLAY or not rules.choices.is_empty():
		return
	if _min_said == 0 and rules.time > 1.5 and rules.time < 6.0:
		_min_said = -1
		view3d.comic(CENTER + Vector2(0, -230), Gags.pick(Gags.START_LINES), Color(1, 0.95, 0.65), 0.55)
		return
	var m := int(rules.time / 60.0)
	if m >= 1 and m > _min_said and Gags.MINUTE_LINES.has(m) and _more_cd <= 0.0:
		_min_said = m
		_more_cd = 2.0
		view3d.comic(CENTER + Vector2(0, -250), String(Gags.MINUTE_LINES[m]), Color(0.8, 0.95, 1), 0.55)
	if rules.hp > 0.0 and rules.hp < rules.max_hp * 0.2 and _low_cd <= 0.0 and _more_cd <= 0.0:
		_low_cd = 9.0
		_more_cd = 2.0
		view3d.comic(CENTER + Vector2(0, -200), Gags.pick(Gags.LOW_HP_LINES), Color(1, 0.6, 0.55), 0.6)


func _play_process(delta: float) -> void:
	_hit_sound_cd -= delta
	_gag_cd -= delta
	_more_cd -= delta
	_low_cd -= delta
	_gem_quip_cd -= delta
	_more_gags()
	# 개그: 가끔 뿡! 걸으면 더 자주, 서 있어도 뀌어요 (방귀 똥은 더 자주) (2026-11-28 사용자: "방귀를 어느 순간 안 뀌네")
	_fart_t -= delta * (1.0 if move.length() > 0.1 or Input.is_anything_pressed() else 0.6)
	if rules.choices.is_empty():    # 스킬 고르는 동안엔 방귀도 쉬어요 (2026-11-29 사용자)
		if _fart_t <= 0.0:
			_fart_t = randf_range(6.0, 12.0) * (0.5 if rules.hero_id == "gassy" else 1.0)
			if rules.trait_lv("trait_gassy") > 0:
				_fart_t *= 0.65
			if rules.tummy > 0.0:
				_fart_t = randf_range(0.8, 1.6)    # 썩은 빵 배탈: 방귀가 마구 나와요
			_fart_n += 1
			if _fart_n % 5 == 0 and Gags.more() and view3d and _more_cd <= 0.0:
				_more_cd = 2.0
				view3d.comic(CENTER + Vector2(0, -210), Gags.fart_line(rules.hero_id), Color(1, 0.92, 0.6), 0.5)
			Sound.play("fart", randf_range(0.85, 1.25), -5.0)
			for fev in rules.fart_blast():
				_on_event(fev)
			if view3d:
				view3d.on_fart(rules.fart_radius())    # 캐릭터마다 다른 방귀가 닿는 곳까지 퍼져요
				var fc: Color = view3d.fart_color()
				view3d.comic(CENTER + Vector2(-80, -40), view3d.fart_word(), fc.lightened(0.25), 0.55)
	# 2026-12-15 오빠: 장난방구 캐릭터 뒤로 길게 나오는 방귀 꼬리는 지움 (퍼지는 방귀·소리·피해는 그대로)
	_crit_cd -= delta
	_hurt_flash_cd -= delta
	var keys := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var dir: Vector2 = move if keys == Vector2.ZERO else keys.normalized()
	# 프레임이 한 번 늦어져도 한 걸음이 갑자기 커지지 않게 (뚝 끊겼다 튀는 느낌 방지)
	var events: Array = rules.tick(minf(delta, 0.05) * (view3d.evo_slow() if view3d else 1.0), dir)
	for ev in events:
		_on_event(ev)
	while not rules.outfit_drop_fx.is_empty():
		var odf: Dictionary = rules.outfit_drop_fx.pop_front()
		if view3d:    # 연출은 개그를 꺼도 항상 보여요 (개그 놀람만 개그 스위치)
			view3d.on_outfit_drop(odf.pos, int(odf.grade))
	while not rules.outfit_new.is_empty():
		_on_outfit(String(rules.outfit_new.pop_front()))
	if view3d and not rules.evo_fx.is_empty():
		for f in rules.evo_fx.slice(0, 4):    # 한 프레임에 너무 많이 그리지 않아요
			view3d.evo_fire(f.pos, String(f.id))
	rules.evo_fx.clear()
	if view3d:
		view3d.sync(rules, delta)
	_refresh_hud()
	joy.set_state(_touching, _origin, _finger)
	match rules.outcome():
		Rules.Outcome.WIN:
			if rules.odd != "":
				_finish_odd(true)
			elif rules.raid:
				_finish_raid(true)
		Rules.Outcome.LOSE:
			if rules.odd != "":
				_finish_odd(false)
			elif rules.tower:
				_finish_tower()
			elif rules.raid:
				_finish_raid(false)
			elif rules.use_star_revive():
				impact(CENTER + Vector2(0, -160), "★ 옷의 힘으로 일어났어요!", Rules.OUTFIT_GRADES[4].color.lightened(0.15), 1.7)
			elif rules.can_revive() and Ads.available():
				_offer_revive()
			else:
				_finish(rules.boss_defeated)
	if phase == Phase.PLAY and not rules.choices.is_empty() and not overlay_root.has_node("Cards"):
		_show_cards()


## 적이 우르르 몰려올 때 소리가 너무 크지 않게 (2026-11-28 사용자: "무리지어서 올 때 소리가 너무 커"):
## 같은 소리는 짧은 간격 안에 한 번만, 적이 많을수록 효과음을 조금씩 줄여요.
var _sfx_last := {}


func _sfx(n: String, pitch := 1.0, db := 0.0, gap := 0.1) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_sfx_last.get(n, -100000)) < int(gap * 1000.0):
		return
	_sfx_last[n] = now
	var crowd := minf(float(rules.enemies.size()) / 15.0, 8.0) if rules else 0.0
	Sound.play(n, pitch, db - crowd)


func _on_event(ev: Dictionary) -> void:
	match ev.type:
		"hit":
			if _hit_sound_cd <= 0.0:
				_hit_sound_cd = 0.09
				_sfx("hit", randf_range(0.9, 1.2), -9.0)
			if ev.boss and view3d:
				view3d.hit_boss(ev.enemy)
			if ev.crit and _crit_cd <= 0.0 and view3d:
				_crit_cd = 0.12
				_sfx("boom", randf_range(1.5, 1.8), -6.0)
				view3d.on_crit(ev.enemy.pos, float(ev.dmg))
		"kill":
			if view3d:
				view3d.on_kill(ev.enemy)
				# 개그: 가끔 쓰러지며 한마디
				if not ev.enemy.boss and _gag_cd <= 0.0 and randf() < 0.08:
					_gag_cd = 0.7
					view3d.comic(world_to_screen(ev.enemy.pos) + Vector2(0, -50), KILL_GAGS.pick_random(), Color(1, 0.9, 0.6), 0.55)
			if ev.enemy.boss:
				_boss_n += 1
				if Gags.more() and view3d:
					view3d.comic(world_to_screen(ev.enemy.pos) + Vector2(0, -150), Gags.boss_defeat_line(String(ev.enemy.kind)), Color(1, 0.85, 0.7), 0.55)
				impact(world_to_screen(ev.enemy.pos), "콰앙!!", Color(1, 0.6, 0.2), 2.0)
		"headbutt":
			_sfx("boom", 0.8, -10.0, 0.4)
			impact(CENTER, "쿵!", Color(1, 0.8, 0.3), 0.7)
			if view3d:
				view3d.on_headbutt(ev.radius, bool(ev.get("evolved", false)))
		"muscle":
			_sfx("power", 0.9 + 0.12 * int(ev.lv), -4.0)
			if view3d:
				view3d.on_muscle(String(ev.part), int(ev.lv))
				view3d.comic(CENTER + Vector2(0, -190), MUSCLE_WORDS[ev.part][int(ev.lv) - 1], Color(1, 0.78, 0.4), 0.8)
		"deflect":
			_sfx("jump", 1.6, -8.0, 0.1)
			if view3d:
				view3d.on_deflect(ev.pos)
				if _gag_cd <= 0.0:
					_gag_cd = 0.8
					view3d.comic(world_to_screen(ev.pos) + Vector2(0, -60), "팅!", Color(1, 0.9, 0.5), 0.5)
		"guard":
			if view3d:
				view3d.on_guard(ev.hits, bool(ev.evolved))
		"saber":
			_sfx("laser", randf_range(1.1, 1.3), -10.0, 0.2)
			if view3d:
				view3d.on_saber(ev.dir, bool(ev.get("evolved", false)))
		"shoulder":
			_sfx("swing", 0.7, -4.0)
			if view3d:
				view3d.on_shoulder(ev.dirs, ev.reach, bool(ev.get("evolved", false)))
		"swing":
			if rules.hero_id == "prince" and rules.god_left > 0.0:
				# 똥의 신인데 칼을 휘두르면 위엄 없는 뿌웅~ 나팔 소리 (반전 웃음)
				_sfx("toot", randf_range(0.95, 1.1), -6.0, 0.25)
				if view3d and _gag_cd <= 0.0 and randf() < 0.35:
					_gag_cd = 0.8
					view3d.comic(CENTER + Vector2(randf_range(-60, 60), -150), "뿌웅~", Color(1, 0.85, 0.4), 0.5)
			else:
				_sfx("swing", randf_range(0.95, 1.1), -8.0)
			if view3d:
				view3d.on_swing(ev.dirs, ev.reach)
		"ring":
			# 2026-12-15 오빠: 캐릭터 주변 광역 소리가 "띵띵"으로 크고 이상함 → 쇠소리(clang) 대신 낮고 작은 퍽 소리
			if ev.get("fart", false):
				_sfx("fart", 0.7, -9.0, 0.4)
			else:
				_sfx("boom", randf_range(0.95, 1.1), -15.0, 0.45)
			if view3d:
				var rc: Color = ev.color
				var rfx := String(ev.get("fx", ""))
				if rfx == "rope":
					view3d.on_rope(ev.r, rc)    # 줄넘기 줄 고리가 휘돌아요
				elif rfx != "":
					view3d.on_ring_fx(rfx, ev.r, rc)    # 스킬마다 다른 모양 (똑같은 고리는 안 깔아요)
				else:
					view3d.on_slam(ev.r, Color(rc.r, rc.g, rc.b, 0.8))
				view3d.comic(CENTER + Vector2(randf_range(-90, 90), -70), String(ev.word), rc, 0.55)
				if ev.get("evo", false):
					view3d.on_evo_mark(view3d.hero3, float(ev.r) * 0.7)
		"combo":    # 합체 필살기 (scripts/combos.gd)
			var cb := Combos.info(String(ev.id))
			_sfx("boom", 0.7, -4.0, 0.3)
			if view3d and not cb.is_empty():
				view3d.combo_fire(cb, float(ev.r))
				impact(CENTER + Vector2(0, -200), String(cb.name), cb.col, 1.5 if ev.first else 1.1)
				if ev.first:
					view3d.comic(CENTER + Vector2(0, -110), String(cb.tip), Color(1, 0.95, 0.7), 0.6)
			if Combos.mark_seen(String(ev.id)):
				pass    # 도감에 처음 남겼어요
		"pop":
			_sfx("boom", randf_range(0.6, 0.75), -9.0, 0.12)
			if view3d:
				var pc: Color = ev.color
				view3d.on_boom(ev.pos, ev.radius, Color(pc.r, pc.g, pc.b, 0.75), String(ev.word), String(ev.get("fx", "")))
				if ev.get("evo", false):
					view3d.on_evo_mark(view3d.to3(ev.pos), float(ev.radius))
			if ev.get("fx", "") == "flush":
				_flush_lever()
		"drop":
			if view3d:
				view3d.on_drop(ev.pos, ev.t, ev.r, ev.color, String(ev.fx))
		"dot":    # 설사 묻은 적: 부글부글 거품
			if view3d and randf() < 0.35:
				view3d.burst(view3d.to3(ev.pos, 0.5), Color(0.55, 0.38, 0.1), 2, 0.5)
		"trip":
			_sfx("hit", 0.6, -6.0, 0.2)
			if view3d:
				view3d.burst(view3d.to3(ev.pos, 0.6), Color(1.0, 0.88, 0.2), 12, 1.2)    # 바나나 노랑 조각이 팡
				view3d.comic(world_to_screen(ev.pos) + Vector2(0, -40), ["꽈당!", "미끌!", "으앗!"].pick_random(), Color(1, 0.9, 0.3), 0.6)
		"spray":
			_sfx("fart", randf_range(1.3, 1.5), -12.0, 0.4)
		"rune":
			_on_rune(String(ev.rid), ev.pos)
		"zap":
			_sfx("laser", randf_range(1.4, 1.7), -12.0, 0.15)
			if view3d:
				view3d.on_zap(ev.points)
		"echo":
			if view3d and randf() < 0.5:
				view3d.on_echo(ev.pos)
		"pull":
			if view3d:
				view3d.on_pull(ev.pos)
		"god_fart":
			_sfx("fart", randf_range(0.6, 0.8), 0.0)
			if view3d:
				view3d.on_god_wave(ev.r)
				view3d.fart_puff()
				view3d.comic(CENTER + Vector2(randf_range(-120, 120), -60), ["뿌우우웅!!", "뿡뿡뿡!", "푸와앙!"].pick_random(), Color(0.7, 0.9, 0.4), 0.7)
		"flee":
			if view3d:
				view3d.on_flee(rules)
		"god_freeze":
			if view3d:
				view3d.on_ice_hit(rules.hero, true)
		"god_wave":
			_sfx("boom", 0.7, 0.0)
			if view3d:
				view3d.on_god_wave(ev.r)
		"atkbean":
			_sfx("boom", 0.5, 1.6)
			impact(CENTER + Vector2(0, -150), "공격력 콩! 힘이 불끈!", Color(1.0, 0.45, 0.3), 1.0)
		"defbean":
			_sfx("boom", 0.5, 0.8)
			impact(CENTER + Vector2(0, -150), "방어력 콩! 단단~해!", Color(0.45, 0.7, 1.0), 1.0)
		"rocket":
			_sfx("fart", 0.55, 2.0, 0.1)
			impact(CENTER + Vector2(0, -150), "방귀 로켓! 뿌우우웅~", Color(0.7, 0.9, 0.4), 1.0)
		"bread":
			_sfx("fart", 0.7, 0.0)
			_fart_t = 0.5
			impact(CENTER + Vector2(0, -150), "썩은 빵! 배가 꾸르륵~", Color(0.7, 0.9, 0.4), 1.0)
		"magnet":
			_sfx("power", 0.8, -4.0)
			if view3d:
				view3d.comic(CENTER + Vector2(0, -120), "자석 똥! 구슬이 몽땅 와요", Color(0.5, 0.75, 1.0), 0.7)
		"slam":
			impact(CENTER, "쾅!", Color(1, 0.8, 0.25), 0.9)
			if view3d:
				view3d.on_fist_slam(ev.radius, bool(ev.get("evolved", false)))
		"boom":
			_sfx("boom", randf_range(0.9, 1.15), -6.0)
			if view3d:
				view3d.on_boom(ev.pos, ev.radius)
		"beam":
			_sfx("laser", randf_range(0.92, 1.08), -10.0)
			if view3d:
				view3d.on_beam(ev.from, ev.dir, ev.length, ev.width, ev.evolved, ev.hits)
		"bolt":
			_sfx("boom", randf_range(1.3, 1.6), -10.0)
			if view3d:
				view3d.on_bolt(ev.pos, ev.radius)
		"thorns":
			_sfx("clang", 1.0, -6.0)
			if view3d:
				view3d.on_thorns(ev.radius)
		"ice":
			_sfx("swing", 1.6, -12.0)
		"ice_hit":
			if _hit_sound_cd <= 0.0:
				_hit_sound_cd = 0.07
				_sfx("coin", randf_range(1.7, 2.0), -8.0)
			if view3d:
				view3d.on_ice_hit(ev.pos, ev.evo)
		"shot_hit":
			if _hit_sound_cd <= 0.0:
				_hit_sound_cd = 0.07
				_sfx("hit", randf_range(0.9, 1.3) if not ev.big else randf_range(0.6, 0.75), -9.0 if not ev.big else -5.0)
			if view3d:
				view3d.on_shot_hit(ev.pos, ev.color, ev.word, ev.big, String(ev.get("src", "")))
		"bhit":
			if _hit_sound_cd <= 0.0:
				_hit_sound_cd = 0.07
				_sfx("clang" if ev.evolved else "hit", randf_range(0.6, 0.8), -5.0)
			if view3d:
				view3d.on_bhit(ev.pos, ev.evolved)
		"endless":
			_sfx("roar", 0.8, -10.0)
			impact(CENTER + Vector2(0, -240), "무한 모드!", Color(1, 0.4, 0.35), 2.0)
			if rules.hell:
				if Save.clear_hell_stage(rules.stage, Rules.STAGES.size()) and view3d:    # 지옥도 따로 순서대로 열려요
					view3d.comic(CENTER + Vector2(0, 60), "지옥 새 무대 열림: " + String(Rules.STAGES[rules.stage + 1].name), Color(0.8, 0.45, 1.0), 0.9)
			elif rules.hard:
				if Save.clear_hard_stage(rules.stage, Rules.STAGES.size()) and view3d:    # 어려움은 따로 순서대로 열려요
					view3d.comic(CENTER + Vector2(0, 60), "어려움 새 무대 열림: " + String(Rules.STAGES[rules.stage + 1].name), Color(1, 0.6, 0.55), 0.9)
			elif Save.clear_survivor_stage(rules.stage, Rules.STAGES.size()) and view3d:
				view3d.comic(CENTER + Vector2(0, 60), "새 무대 열림: " + String(Rules.STAGES[rules.stage + 1].name), Color(0.6, 1, 0.6), 0.9)
			if view3d:
				view3d.comic(CENTER + Vector2(0, -100), "적이 점점 세져요! %s부터 똥 폭풍!" % Rules.storm_label(), Color(1, 0.85, 0.4), 0.7)
		"charm_tissue":
			_sfx("power", 0.7, -2.0)
			impact(CENTER + Vector2(0, -160), "휴지 한 칸! 다시 일어나요", Color(1, 1, 1), 1.2)
			if view3d:
				view3d.on_charm_tissue(float(ev.radius))
		"charm_signal":
			_sfx("power", 1.1, -2.0)
			impact(CENTER + Vector2(0, -200), "쾌변 신호! %d초 폭증" % int(ev.sec), Color(1, 0.85, 0.3), 1.4)
			if view3d:
				view3d.on_charm_signal()
		"charm_bidet":
			_sfx("swing", 0.6, -4.0)
			if view3d:
				view3d.on_charm_bidet(ev.dir, float(ev.len))
		"charm_air":
			_sfx("coin", 1.6, -8.0)
			if view3d:
				view3d.comic(CENTER + Vector2(0, -130), "향기 보호막!", Color(0.5, 1, 0.75), 0.6)
		"charm_pop":
			_sfx("clang", 1.4, -4.0)
			if view3d:
				view3d.comic(CENTER + Vector2(0, -130), "톡! 막았어요", Color(0.5, 1, 0.75), 0.7)
				view3d.on_charm_pop()
		"storm":
			_sfx("roar", 0.7, -12.0)
			impact(CENTER + Vector2(0, -240), "똥 폭풍 %d단계!" % int(ev.get("stage", 1)), Color(0.75, 0.5, 0.25), 1.6)
			_show_storm_tint(int(ev.get("stage", 1)))
			Sound.storm_music(true)
			if view3d:
				view3d.comic(CENTER + Vector2(0, -100), "가만히 있으면 체력이 줄어요!" if int(ev.get("stage", 1)) == 1 else "폭풍이 더 세져요!", Color(1, 0.85, 0.4), 0.7)
		"surround":
			# 포위되면 소리 없이 글자만 (2026-11-29 사용자 두 번째: "포위될 때 사운드가 너무 커")
			if view3d:
				view3d.comic(CENTER + Vector2(0, -260), "포위됐어요! 뚫고 나가요!", Color(1, 0.55, 0.35), 0.8)
		"god_ending":
			if view3d:
				view3d.comic(CENTER + Vector2(0, 140), "똥 드래곤을 완전히 물리쳤어요!\n똥의 신으로 각성해요!", Color(1, 0.85, 0.25), 1.0)
		"dash":
			_sfx("roar", 1.4 if ev.enemy.kind != "demon" else 0.7, -15.0, 0.6)
		"heal":
			_sfx("power", 1.4, -6.0)
			_hurt_number(float(ev.amount), Color(0.45, 1, 0.45))
			if view3d:
				view3d.comic(CENTER + Vector2(0, -120), "생명력 똥!", Color(1, 0.5, 0.55), 0.6)
		"gem":
			_sfx("coin", randf_range(1.0, 1.3), -14.0)
			if _gem_quip_cd <= 0.0 and randf() < 0.04 and Gags.more() and view3d and _more_cd <= 0.0:
				_gem_quip_cd = 6.0
				_more_cd = 1.5
				view3d.comic(CENTER + Vector2(0, -190), Gags.pick(Gags.GEM_LINES), Color(0.7, 1, 0.8), 0.5)
		"hurt":
			_taken += float(ev.dmg)
			_sfx("hurt", 1.0, -13.0, 0.6)    # 여럿에게 둘러싸여 맞아도 시끄럽지 않게
			if view3d:
				view3d.gag_hurt()
			_hurt_number(-float(ev.dmg), Color(1, 0.3, 0.25))
			if view3d and _gag_cd <= 0.0 and randf() < 0.3:
				_gag_cd = 1.2
				view3d.comic(CENTER + Vector2(60, -170), HURT_GAGS.pick_random(), Color(1, 0.7, 0.7), 0.6)
			# 맞을 때 흔들림과 빨간 번쩍임은 가끔, 약하게 (2026-11-29 사용자: "빨간 화면이 너무 많이 나오네", "너무 많이 흔들리네")
			if _hurt_flash_cd <= 0.0:
				_hurt_flash_cd = 1.2
				shake(2.5)
				if view3d:
					view3d.flash(Color(1, 0.2, 0.2), 0.12)
		"bonk":
			_sfx("boom", randf_range(0.7, 0.85), -12.0, 0.15)
			if view3d and randf() < 0.5:
				view3d.comic(view3d.screen_of(ev.pos), "퉁!", Color(0.85, 0.8, 0.72), 0.5)
		"levelup":
			_sfx("power", 1.2, -3.0)
			if randf() < 0.5:
				_sfx("fart", 1.3, -6.0)
		"tower_floor":
			_sfx("power", 1.1, -2.0)
			if bool(ev.checkpoint):    # 도중에 앱을 꺼도 체크포인트와 스킬 세트는 남아요
				Save.tower_end(int(ev.cleared), rules.tower_checkpoint_new)
				Save.tower_set_snapshot(rules.tower_snapshot)
			if view3d:
				var msg := "%d층 돌파!" % int(ev.cleared)
				if bool(ev.checkpoint):
					msg = "%d층 체크포인트!" % int(ev.cleared)
				impact(CENTER + Vector2(0, -200), msg, Color(1, 0.85, 0.3), 1.3 if bool(ev.checkpoint) else 1.0)
				if bool(ev.streak_up):
					impact(CENTER + Vector2(0, -320), "%d층 연속! 적이 거세졌다!!" % (int(ev.streak) * int(Remote.num("tower_streak_floors"))), Color(1, 0.25, 0.2), 1.6)
					_sfx("roar", 0.7, -4.0, 0.5)
				if String(ev.cond) != "":
					view3d.comic(CENTER + Vector2(0, -120), "%d층: %s" % [int(ev.floor), String(Rules.TOWER_COND_NAME[ev.cond])], Color(1, 0.6, 0.4), 0.7)
		"raid_warn":
			if not ev.get("add", false):
				_sfx("roar", 0.6, -10.0, 0.5)
			if view3d:
				view3d.raid_warn(ev.pos, ev.radius, bool(ev.get("add", false)))
				if not ev.get("add", false):
					view3d.comic(CENTER + Vector2(0, -200), "빨간 동그라미 밖으로 피해요!", Color(1, 0.45, 0.4), 0.8)
		"raid_slam":
			if not ev.get("add", false):
				_sfx("boom", 0.55, -2.0, 0.3)
				shake(7.0)
			if view3d:
				if not ev.get("add", false):
					view3d.raid_clear()
				view3d.on_boom(ev.pos, ev.radius, Color(0.65, 0.35, 0.9, 0.8), "쾅!")
		"bskill_warn":    # 보스 고유 스킬 예고 (큰 소리 없이 바닥 표시와 이름만)
			if view3d:
				view3d.bskill_warn(int(ev.id), ev.zones)
				view3d.comic(CENTER + Vector2(0, -200), "%s! 빨간 곳을 피해요" % ev.name, Color(1, 0.5, 0.4), 0.6)
		"eshot_warn":    # 원거리 똥이 겨눠요: 조그만 빨간 줄만 (소리 없음)
			if view3d:
				view3d.eshot_warn(int(ev.id), ev.pos, float(ev.ang), float(ev.at))
		"mortar_warn":    # 포격 똥이 겨눠요: 바닥에 빨간 동그라미 (소리 작게)
			_sfx("pop", 0.7, -14.0, 0.3)
			if view3d:
				view3d.bskill_warn(-(int(ev.id) + 1000000), ev.zones)
		"mortar_fire":
			_sfx("boom", 0.8, -10.0, 0.2)
			shake(3.0)
			if view3d:
				view3d.bskill_fire(-(int(ev.id) + 1000000), ev.zone)
		"eshot_cancel":
			if view3d:
				view3d.bskill_clear(-int(ev.id))
		"eshot":
			_sfx("pop", 1.4, -16.0, 0.3)
			if view3d:
				view3d.bskill_clear(-int(ev.id))
		"bskill_fire":
			_sfx("boom", 0.7, -12.0, 0.2)
			shake(4.0)
			if view3d:
				view3d.bskill_fire(int(ev.id), ev.zone)
		"boss":
			# 보스 등장은 작은 으르렁 한 번만, 쾅 소리 없이 글자만 (2026-11-29 사용자: "적들이 몰려올때 등장 소리가 너무 크다니깐")
			_sfx("roar", 1.0, -14.0, 1.0)
			if ev.text != "" and view3d:
				view3d.impact(CENTER + Vector2(0, -260), ev.text, Color(1, 0.35, 0.35), 1.6)
			_boss_quip(ev.enemy)


## 옷 세트를 다 맞춰 입으면 판이 시작될 때 개그 한마디 (3벌부터는 능력치만)
func _set_gag() -> void:
	var tg := Titles.current_gag()
	if (rules.set_info.is_empty() or String(rules.set_info.gag) == "") and tg == "":
		return
	if not Gags.on():
		return
	while is_inside_tree() and phase != Phase.PLAY:
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(1.0).timeout
	if tg != "" and is_inside_tree() and view3d and phase == Phase.PLAY:
		view3d.comic(CENTER + Vector2(0, -280), "[%s] %s" % [Titles.current_name(), tg], Color(0.85, 0.95, 1.0), 0.6)
		await get_tree().create_timer(1.8).timeout
	if rules.set_info.is_empty() or String(rules.set_info.gag) == "":
		return
	if is_inside_tree() and view3d and phase == Phase.PLAY:
		impact(CENTER + Vector2(0, -330), String(rules.set_info.name) + "!", Color(1, 0.85, 0.3), 1.2)
		view3d.comic(CENTER + Vector2(0, -230), String(rules.set_info.line), Color(1, 0.95, 0.6), 0.7)
		await get_tree().create_timer(1.6).timeout
		if is_inside_tree() and view3d and phase == Phase.PLAY:
			view3d.comic(CENTER + Vector2(0, -230), String(rules.set_info.gag), Color(0.8, 1, 0.8), 0.55)


## 보스가 이름 인사 뒤에 한마디 더 외쳐요 (보스 고유 스킬과 어울리게, 작은 글씨 말풍선)
func _boss_quip(e: Dictionary) -> void:
	if not Gags.on() or not view3d:
		return
	var kind := String(e.kind)
	if kind == "demon" and rules.is_dragon_stage():
		kind = "final"
	var line := Gags.boss_quip(kind)
	if line == "":
		return
	await get_tree().create_timer(1.3).timeout
	if is_instance_valid(view3d) and phase == Phase.PLAY:
		view3d.comic(world_to_screen(e.pos) + Vector2(0, -110), line, Color(1, 0.8, 0.75), 0.55)


## 왕자 머리 위에 -2, +25 같은 숫자가 톡 튀어 올라요
func _hurt_number(v: float, color: Color) -> void:
	var l := Label.new()
	l.text = ("%+d" % int(round(v))) if absf(v) >= 1.0 else ("%+.1f" % v)
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.07, 0.035, 0.05))
	l.add_theme_constant_override("outline_size", 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(l)
	var p := world_to_screen(rules.hero) + Vector2(randf_range(-30, 10), -130)
	l.position = p
	l.pivot_offset = l.get_minimum_size() * 0.5
	l.scale = Vector2.ONE * 1.6
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", p.y - 70.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tw.tween_callback(l.queue_free)


## 똥 폭풍 가장자리 (2026-12-06 주인님 "1·2·3단계 이미지로"): 셰이더 한 장, 단계가 바뀌면 1.5초에 걸쳐 부드럽게.
## 1단계 옅은 얼룩·방울 / 2단계 흐르는 똥물+파리 / 3단계 두껍게 차오름. 깜빡임·흔들림 없음, 가운데는 비움.
var _storm_edge: ColorRect = null
var _storm_level := 0.0


func _show_storm_tint(stage: int = 1) -> void:
	if hud_root == null:
		return
	if _storm_edge == null:
		_storm_edge = ColorRect.new()
		_storm_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
		_storm_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/art/storm_edge.gdshader")
		_storm_edge.material = mat
		hud_root.add_child(_storm_edge)
		hud_root.move_child(_storm_edge, 0)    # 표시 글자·버튼은 위에
		_storm_edge.resized.connect(_fit_storm_edge)
		_fit_storm_edge()
	var tw := _storm_edge.create_tween()
	tw.tween_method(_set_storm_level, _storm_level, float(clampi(stage, 1, 3)), 1.5)


func _set_storm_level(v: float) -> void:
	_storm_level = v
	if _storm_edge:
		(_storm_edge.material as ShaderMaterial).set_shader_parameter("level", v)


func _fit_storm_edge() -> void:
	if _storm_edge and _storm_edge.size.y > 0.0:
		(_storm_edge.material as ShaderMaterial).set_shader_parameter("aspect", _storm_edge.size.x / _storm_edge.size.y)


var _info_open := false
var _skills_t := 0.0
var _info_btn: Button


func _apply_info_open() -> void:
	dmg_label.visible = _info_open
	skills_label.visible = _info_open
	_info_btn.text = "정보 접기" if _info_open else "정보 보기"


var _touch_idx := 0
var _held_idx := -1             # 카드 창이 뜬 채로 계속 누르고 있는 손가락 (닫히면 조이스틱이 이어져요)
var _held_pos := Vector2.ZERO


func _play_input(event: InputEvent) -> void:
	if not rules.choices.is_empty():
		if event is InputEventScreenTouch:
			_held_idx = event.index if event.pressed else -1
			_held_pos = event.position
		elif event is InputEventScreenDrag and event.index == _held_idx:
			_held_pos = event.position
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _info_btn and _info_btn.is_visible_in_tree() and _info_btn.get_global_rect().grow(8).has_point(event.position):
				return    # 정보 보기 버튼을 누를 땐 스틱이 생기지 않게
			if _touching:
				return    # 이미 한 손가락이 스틱을 잡고 있으면 다른 손가락은 무시 (스틱이 끊기지 않게)
			_touching = true
			_touch_idx = event.index
			_origin = event.position
			_finger = event.position
			move = Vector2.ZERO
		elif _touching and event.index == _touch_idx:
			_touching = false
			move = Vector2.ZERO
	elif event is InputEventScreenDrag and _touching and event.index == _touch_idx:
		_finger = event.position
		_apply_stick()


## 손가락 위치 -> 이동 방향. 입력이 들어오는 순간 바로 최신 값으로 바꿔요 (프레임을 기다리지 않아요).
## 감도(받침 반지름)와 데드존은 설정 창에서 고르고, 기본값은 예전 느낌 그대로예요.
func _apply_stick() -> void:
	var r: float = JOY_R / PowerSaver.stick_sens()
	var d: Vector2 = _finger - _origin
	if d.length() > r:    # 손가락이 너무 멀리 가면 받침이 따라와요
		_origin = _finger - d.normalized() * r
		d = _finger - _origin
	# 데드존만 넘으면 살짝 끌어도 무조건 최대 속도 (2026-12-14 오빠 지시)
	move = d.normalized() if d.length() > PowerSaver.stick_dead() else Vector2.ZERO


func _on_paused() -> void:
	_touching = false
	move = Vector2.ZERO


func _can_pause() -> bool:
	return rules == null or rules.choices.is_empty()


func _on_awaken() -> void:
	if rules.awaken():
		var gi: Dictionary = rules.god_info_of()
		god_info.text = "★ %s %d초 ★\n%s, 안 아파요!" % [String(gi.name).trim_suffix("!"), int(Remote.num("awaken_sec")), gi.desc]
		impact(CENTER + Vector2(0, -140), String(gi.name), Color(1, 0.85, 0.2), 1.8)
		god_info.visible = true
		Sound.play("flash", 1.0, 0.0)
		Sound.awaken_fanfare()
		if view3d:
			view3d.gag_awaken()


# ------------------------------------------------------------------ 레벨업 카드

func _show_cards() -> void:
	if _touching:
		_held_idx = _touch_idx
		_held_pos = _finger
	_touching = false
	move = Vector2.ZERO
	_refresh_pause_button()
	clear_overlay()
	var dim := ColorRect.new()
	dim.name = "Cards"
	dim.color = Cute.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_root.add_child(dim)
	var t := Label.new()
	t.text = "레벨 업! (Lv %d) 하나 골라요" % rules.level
	if String(rules.choices[0].kind) == "trait":
		t.text = "보스를 물리쳤어요! 똥 특성을 골라요"
		Sound.play("power", 0.8, 0.0)
	t.position = Vector2(0, 150)
	t.size = Vector2(720, 70)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(t, 52, Color(1, 0.85, 0.25), Cute.COCOA, 12)
	dim.add_child(t)
	var row := VBoxContainer.new()
	row.position = Vector2(40, 232)
	row.size = Vector2(640, 870)
	row.add_theme_constant_override("separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	dim.add_child(row)
	_card_nodes.clear()
	_card_sel = 0
	for i in rules.choices.size():
		var c: Dictionary = rules.choices[i]
		var b := SkillCard.new(c, int(c.get("level", 0)), int(c.get("max", Rules.MAX_LEVEL)))
		b.selected = i == 0
		_card_nodes.append(b)
		b.name = "Card%d" % i
		b.pressed.connect(choose_card.bind(i))
		row.add_child(b)
		# 한 장씩 톡톡 튀어나와요
		b.modulate.a = 0.0
		var tw := b.create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.15)
	_add_reroll_button(dim)
	Cute.input_shield.call_deferred(dim)    # 움직이던 손가락이 바로 카드를 누르지 않게 0.5초 막아요
	if Gags.on():
		_add_hero_bubble(dim)


## 레벨업 카드 아래에서 영웅이 한마디 해요 (말풍선)
func _add_hero_bubble(dim: Control) -> void:
	var l := Label.new()
	l.text = "%s: %s" % [String(Rules.HEROES[rules.hero_id].short), Gags.level_line(rules.hero_id)]
	l.position = Vector2(40, 1232)
	l.size = Vector2(640, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(l, 34, Color(1, 0.95, 0.6), Cute.COCOA, 10)
	dim.add_child(l)
	var tw := l.create_tween()
	l.modulate.a = 0.0
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	if view3d:
		view3d.gag_cheer()


## 다시 뽑기 버튼 (2026-11-30 주인님: "1회 무료", "2회 광고", "3회 불가" = 무료 1번 + 광고 2번, 4번째는 안 돼요)
## 무료 횟수 -> 광고 횟수 -> 다 쓰면 흐리게. 설정에서 둘 다 0이면 안 보여요. 보스 뒤 특성 카드엔 없어요.
var _reroll_busy := false


func _add_reroll_button(dim: Control) -> void:
	if not rules.reroll_enabled() or not rules.reroll_possible():
		return
	var b := Cute.button("", Vector2(440, 92), 32, Color(0.45, 0.7, 1.0))
	b.name = "Btn_다시뽑기"
	b.position = Vector2(40, 1120)    # 오른쪽 아래 각성 버튼과 겹치지 않게
	if rules.rerolls_free_left > 0:
		b.text = "다시 뽑기 (무료 %d번)" % rules.rerolls_free_left
	elif rules.rerolls_ad_left > 0 and Ads.available():
		b.text = "광고 보고 다시 뽑기 (%d번)" % rules.rerolls_ad_left
		Cute.style_button(b, Color(1, 0.62, 0.3), 30)
	else:
		b.text = "다시 뽑기 다 썼어요"
		b.disabled = true
	b.pressed.connect(reroll_cards)
	dim.add_child(b)


## 다시 뽑기: 무료가 남았으면 바로, 아니면 광고를 끝까지 보면 다시 뽑아요.
func reroll_cards() -> void:
	if _reroll_busy or not rules.reroll_possible():
		return
	if rules.rerolls_free_left > 0:
		_after_reroll(rules.reroll(false))
	elif rules.rerolls_ad_left > 0 and Ads.available():
		_reroll_busy = true
		Ads.show_rewarded(self, "reroll", func(ok: bool) -> void:
			_reroll_busy = false
			if ok:
				_after_reroll(rules.reroll(true)))


func _after_reroll(done: bool) -> void:
	if not done:
		return
	Sound.play("swing", 0.8, -4.0)
	_show_cards()


## 웹·키보드: 위아래(W/S)로 카드를 고르고 스페이스바나 엔터로 정해요 (2026-11-29 사용자 요청)
var _card_nodes: Array = []
var _card_sel := 0


func _input(event: InputEvent) -> void:
	if rules == null or rules.choices.is_empty() or _card_nodes.is_empty():
		return
	if Cute.input_locked(overlay_root.get_node_or_null("Cards")):
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode
	if k in [KEY_UP, KEY_W]:
		_select_card(_card_sel - 1)
	elif k in [KEY_DOWN, KEY_S]:
		_select_card(_card_sel + 1)
	elif k in [KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3]:    # PC: 숫자키로 바로 고르기
		var n := 0 if k in [KEY_1, KEY_KP_1] else (1 if k in [KEY_2, KEY_KP_2] else 2)
		if n < _card_nodes.size():
			get_viewport().set_input_as_handled()
			choose_card(n)
		return
	elif k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		choose_card(_card_sel)
		return
	elif k == KEY_R:
		get_viewport().set_input_as_handled()
		reroll_cards()
		return
	else:
		return
	get_viewport().set_input_as_handled()


func _select_card(i: int) -> void:
	_card_sel = posmod(i, _card_nodes.size())
	for j in _card_nodes.size():
		if is_instance_valid(_card_nodes[j]):
			_card_nodes[j].selected = j == _card_sel
			_card_nodes[j].queue_redraw()
	Sound.play("swing", 1.5, -10.0)


func choose_card(i: int) -> void:
	if rules.choices.is_empty():
		return
	_card_nodes.clear()
	var c: Dictionary = rules.choices[i]
	rules.choose(i)
	clear_overlay()
	Sound.play("build", 1.1, -3.0)
	if view3d:
		if c.kind == "evolve":    # 진화는 글자 없이 바뀐 스킬만 강조해요 (2026-12-01 주인님)
			view3d.evo_showcase(String(c.id))
		else:
			view3d.comic(CENTER + Vector2(0, -130), c.title + "!", Color(0.6, 1, 0.5), 0.8)
	_refresh_pause_button()
	if not rules.choices.is_empty():
		_show_cards()
	elif _held_idx >= 0:
		# 손가락을 안 뗐으면 그 자리에서 조이스틱이 이어져요
		_touching = true
		_origin = _held_pos
		_finger = _held_pos
		move = Vector2.ZERO


# ------------------------------------------------------------------ 끝

## 쓰러지면 한 번: 광고 보고 이어하기
func _offer_revive() -> void:
	phase = Phase.OUTRO
	_touching = false
	move = Vector2.ZERO
	_refresh_pause_button()
	god_button.visible = false
	Sound.play("hurt", 0.7, 0.0)
	show_panel("쓰러졌어요!", "광고를 보면 이 자리에서 한 번 더 일어날 수 있어요.\n(체력 가득, 잠깐 무적, 주변 적을 날려 버리고 더 세져요!)", [
		["광고 보고 이어하기", _watch_revive_ad],
		["그만하기", func() -> void: _finish(rules.boss_defeated)],
	], _death_portrait())


func _watch_revive_ad() -> void:
	clear_overlay()
	Ads.show_rewarded(self, "revive", func(ok: bool) -> void:
		if not ok:
			_finish(rules.boss_defeated)
			return
		rules.revive()
		phase = Phase.PLAY
		_refresh_pause_button()
		Sound.play("power", 0.9, 0.0)
		impact(CENTER + Vector2(0, -160), "다시 일어났다!", Color(1, 0.85, 0.3), 1.6)
		var up := int(round(Remote.num("revive_dmg_bonus") * 100.0))
		if view3d:
			view3d.on_god_wave(minf(Remote.num("revive_clear_r"), 700.0))
			if up > 0:
				view3d.comic(CENTER + Vector2(0, -90), "공격력 +%d%%!" % up, Color(1, 0.5, 0.3), 1.0))


## 레이드 끝: 이기면 룬 보상, 지면 그 도전 기회만 써요 (광고 부활·광고 2배 없음)
func _finish_raid(win: bool) -> void:
	if phase == Phase.RESULT:
		return
	phase = Phase.RESULT
	_touching = false
	move = Vector2.ZERO
	_refresh_pause_button()
	god_button.visible = false
	var boss: Dictionary = rules.raid_boss()
	var left := 0.0 if win or boss.is_empty() else maxf(float(boss.hp), 0.0) / maxf(float(boss.max_hp), 1.0)
	Save.raid_end(win, 1.0 - left, rules.raid_kind)
	var rune_text := ""
	var raid_rune: Array = []
	if win:    # 클리어 보상: 랜덤 룬 한 개 (등급은 원격 설정, 기본 고급)
		var rid := "%s:%d" % [Runes.KIND_ORDER[rules.rng.randi() % Runes.KIND_ORDER.size()], int(Remote.num(Rules.RAID_BOSSES[rules.raid_kind].grade))]
		if Runes.count(rid) == 0:
			_new_runes[rid] = true
		Runes.add(rid, 1)
		raid_rune.append(rid)
		rune_text = "%s(%s)" % [Runes.name_of(rid), Runes.grade_name(rid)]
	Sound.jingle(win)
	if view3d:
		view3d.raid_clear()
		view3d.sync(rules, 0.0)
	var lines := ""
	if win:
		lines = "%s을 물리쳤어요!\n남은 시간 %s\n보상 룬: %s" % [rules.boss_name(rules.raid_kind), time_text(rules.raid_time() - rules.time), rune_text]
	else:
		var why := "쓰러졌어요..." if rules.hp <= 0.0 else "시간이 끝났어요..."
		lines = "%s\n보스 체력이 %d%% 남았어요\n(그 도전 기회는 돌아오지 않아요)" % [why, int(ceil(left * 100.0))]
	lines += "\n\n" + damage_text(rules.damage_report())
	var raid_items := _items_box(raid_rune)
	show_panel("레이드 성공!" if win else "레이드 실패", LOSE_GAGS.pick_random() + "\n" + lines if not win else lines, [
		["레이드 창으로", func() -> void: change_scene(RAID_SCENE)],
		["캐릭터 강하게", func() -> void: get_tree().change_scene_to_file(HERO_SCENE)],
		["처음으로", go_title],
	], _death_portrait(_me_badge(), raid_items != null) if not win else _me_badge(), raid_items)


## 황당 규칙 판이 끝났어요: 시간을 버티면 성공(오늘 첫 성공이면 도장·똥전), 쓰러지면 보상 없이 다시 하기
func _finish_odd(win: bool) -> void:
	if phase == Phase.RESULT:
		return
	phase = Phase.RESULT
	_touching = false
	move = Vector2.ZERO
	_refresh_pause_button()
	god_button.visible = false
	Sound.jingle(win)
	if view3d:
		view3d.sync(rules, 0.0)
	var oi := OddDay.info(rules.odd)
	var lines := ""
	var skin_items: Control = null
	if win:
		var r := OddDay.clear(rules.odd)
		if bool(r.first):
			lines = "%s 성공!\n오늘의 도장 +1 (모두 %d개)   똥전 +%d" % [String(oi.name), int(r.stamps), int(r.coins)]
			for rw in r.rewards:
				lines += ("\n도장 %d개 보상! %s 모양을 받았어요" % [int(rw.need), String(rw.skin)]) if String(rw.skin) != "" else ("\n도장 %d개 보상!" % int(rw.need))
		else:
			lines = "%s 또 성공!\n오늘 도장은 이미 받았어요. 내일은 다른 규칙이에요!" % String(oi.name)
	else:
		lines = "쓰러졌어요... 규칙이 너무 황당했나 봐요!\n(%s 버티기 도전, 몇 번이든 다시 해도 돼요)" % time_text(OddDay.secs())
	lines += "\n물리친 적 %d마리" % rules.kills
	show_panel("황당 규칙 성공!" if win else "황당 규칙 실패", lines, [
		["황당 규칙 창으로", func() -> void: change_scene(ODD_SCENE)],
		["처음으로", go_title],
	], _me_badge() if win else _death_portrait(_me_badge(), false), skin_items)


func _odd_give_up() -> void:
	paused = false
	get_tree().paused = false
	clear_overlay()
	rules.hp = 0.0
	_finish_odd(false)


func _tower_give_up() -> void:
	paused = false
	get_tree().paused = false
	clear_overlay()
	rules.hp = 0.0
	_finish_tower()


## 깬 층 똥전 합: 층이 높을수록 조금씩 늘고, 5층 단위 보스 층은 배수 [제안]
func _tower_floor_coins(from_floor: int, to_floor: int) -> int:
	var base := Remote.num("tower_coin_floor")
	var grow := Remote.num("tower_coin_grow")
	var boss := Remote.num("tower_coin_boss")
	var total := 0.0
	for f in range(from_floor, to_floor + 1):
		var c := base * (1.0 + grow * float(f - 1))
		if f % 5 == 0:
			c *= boss
		total += c
	return int(round(total))


## 탑이 끝났어요 (쓰러지거나 포기): 깬 층만큼 똥전, 처음 넘은 10층마다 룬 1개 (최고 기록 갱신 때만)
func _finish_tower() -> void:
	if phase == Phase.RESULT:
		return
	phase = Phase.RESULT
	_touching = false
	move = Vector2.ZERO
	_refresh_pause_button()
	god_button.visible = false
	var cleared: int = rules.tower_floor - 1    # 마지막으로 깬 층
	var gained := maxi(cleared - rules.tower_start + 1, 0)    # 이번 도전에서 깬 층 수
	var old_best := Save.tower_best()
	var coins: int = _tower_floor_coins(rules.tower_start, cleared) + rules.coins
	Save.set_value("coins", Save.survivor_coins() + coins, "survivor")
	var runes: Array = []
	var every := maxi(int(Remote.num("tower_rune_every")), 1)
	var new_marks: int = cleared / every - old_best / every    # 최고 기록을 넘으며 처음 지난 10층 단위
	for i in maxi(new_marks, 0):
		var rid := "%s:%d" % [Runes.KIND_ORDER[rules.rng.randi() % Runes.KIND_ORDER.size()], int(Remote.num("tower_rune_grade"))]
		if Runes.count(rid) == 0:
			_new_runes[rid] = true
		Runes.add(rid, 1)
		runes.append(rid)
	Save.tower_end(cleared, rules.tower_checkpoint_new)
	Save.tower_set_snapshot(rules.tower_snapshot)
	Rank.submit_tower(get_tree(), Save.tower_best(), rules.hero_id, Save.country())    # 탑 순위표 (주소가 있을 때)
	var record := cleared > old_best
	Sound.jingle(record)
	if view3d:
		view3d.sync(rules, 0.0)
	var lines := "%d층까지 올랐어요!%s\n이번에 깬 층 %d개   똥전 +%d" % [cleared, " 새 최고 기록!" if record else "", gained, coins]
	if not runes.is_empty():
		var names: Array = []
		for r in runes:
			names.append("%s(%s)" % [Runes.name_of(r), Runes.grade_name(r)])
		lines += "\n보상 룬: " + ", ".join(names)
	if rules.tower_checkpoint_new > 0 or Save.tower_start_floor() > 1:
		lines += "\n다음 도전은 %d층부터 시작해요" % Save.tower_start_floor()
	lines += "\n\n" + damage_text(rules.damage_report())
	var items := _items_box(runes)
	show_panel("무한의 탑 기록", LOSE_GAGS.pick_random() + "\n" + lines, [
		["탑 창으로", func() -> void: change_scene(TOWER_SCENE)],
		["캐릭터 강하게", func() -> void: get_tree().change_scene_to_file(HERO_SCENE)],
		["처음으로", go_title],
	], _death_portrait(_me_badge(), items != null), items)


func _raid_give_up() -> void:
	paused = false
	get_tree().paused = false
	clear_overlay()
	rules.hp = 0.0
	_finish_raid(false)


## 레이드는 멈추면 '다시 하기' 대신 '포기하기' (기회를 쓴 판이라 공짜로 다시 하지 못해요)
func toggle_pause() -> void:
	if rules == null or not (rules.raid or rules.tower or rules.odd != ""):
		super.toggle_pause()
		return
	if phase != Phase.PLAY or (not paused and not _can_pause()):
		return
	paused = not paused
	get_tree().paused = paused
	if paused:
		_on_paused()
		show_panel("멈춤", "잠깐 쉬어요.\n" + ("포기해도 괜찮아요, 황당 규칙은 몇 번이든 다시 해요." if rules.odd != "" else "포기하면 그 도전 기회는 돌아오지 않아요."), [
			["계속", toggle_pause],
			["포기하기", _tower_give_up if rules.tower else (_odd_give_up if rules.odd != "" else _raid_give_up)],
		])
	else:
		clear_overlay()


## 끝난 뒤 광고 보고 똥전 2배 (2026-11-30 사용자: "광고 보기 두배인데 실제 게임에선 50%네" -> 2배로)
## 광고 배수는 원격 설정 ad_coin_mult (기본 2.0 = 2배). 끝까지 본 경우에만 더 줘요.
func _watch_double_ad(earned: int) -> void:
	clear_overlay()
	Ads.show_rewarded(self, "double_coins", func(ok: bool) -> void:
		if ok:
			_ad_mult = Remote.num("ad_coin_mult")
			Save.record_survivor(_ad_bonus(earned), 0.0, false)
			_doubled = true
		_show_result())


## 광고를 보고 더 받는 똥전 (배수 2.0이면 한 판 똥전만큼 더 = 2배)
func _ad_bonus(earned: int) -> int:
	return int(round(earned * (_ad_mult - 1.0)))


func _ad_mult_text(m: float) -> String:
	return ("%d배" % int(m)) if is_equal_approx(m, roundf(m)) else ("%.1f배" % m)

var _ad_mult := 2.0

var _result := {}
var _ulv := {}    # 이번 판 사용자 레벨 결과 {gain, from, to, coins, info}
var _ulv_shown := false
var _codex_new := {"names": [], "coins": 0}    # 이번 판에 도감에 새로 적힌 똥
var _new_skins: Array = []    # 이번 판에 새로 얻은 똥 모양 스킨
var _new_stickers: Array = []    # 이번 판에 새로 붙은 무대 스티커
var _new_titles: Array = []    # 이번 판에 새로 얻은 칭호
var _doubled := false
var _new_runes := {}      # 이번 판에 처음 얻은 룬 (결과 창 NEW 표시)
var _new_outfits := {}    # 이번 판에 처음 얻은 옷


## 지금 난이도에서 열린 무대 수 (어려움은 어려움 기준)
func _open_stages() -> int:
	return Save.diff_stages_open()


func _finish(win: bool) -> void:
	phase = Phase.RESULT
	_touching = false
	_refresh_pause_button()
	god_button.visible = false
	var earned: int = rules.earned_coins()
	var best: bool = Save.record_survivor(earned, rules.time, win)
	_ulv = {}
	if not rules.raid:    # 사용자 레벨 경험치 (2026-12-06 아드님 제안)
		_ulv = UserLevel.add_xp(UserLevel.gain_of_run(rules.kills, rules.time, rules.hard, rules.hell))
	if not rules.raid:    # 칭호 미션 숫자 모으기 (레이드는 빼요)
		Daily.record_run_extra({"hard": rules.hard, "hero": rules.hero_id, "stage": rules.stage,
			"ranged": rules.ranged_kills, "runefull_clear": _runes_full and rules.boss_defeated})
		var charms_before := Charms.unlocked_ids()
		_new_titles = Titles.record_run({"farts": _fart_n, "kills": rules.kills, "bosses": _boss_n, "cleared": rules.boss_defeated,
			"taken": _taken, "time": rules.time, "storm": rules.storm_stage > 0})
		for cid in Charms.unlocked_ids():
			if not charms_before.has(cid):
				_new_titles.append(String(Charms.DATA[cid].name))
		_new_titles.append_array(Badges.check_new())    # 배지 (2026-12-13 수집)
		_new_skins = Skins.grant(rules.skins_got)    # 이번 판에 나온 스킨
		_new_stickers = Stickers.record_run({"stage": rules.stage, "hard": rules.hard, "hell": rules.hell, "cleared": rules.boss_defeated,
			"kills": rules.kills, "seen": rules.codex_seen})    # 무대 스티커 (2026-12-13 수집)
	_codex_new = Codex.record_run(rules.codex_seen, rules.raid)
	# 스킬별 한 판 최고 피해를 기록해요 (강화창에 보여줘요, 2026-11-29 사용자 "스킬강화창에 데미지들을 표현해줘")
	for k in rules.dmg_by:
		var dk := "dbest_%s_%s" % [rules.hero_id, String(k)]
		if float(rules.dmg_by[k]) > float(Save.get_value(dk, 0, "survivor")):
			Save.set_value(dk, int(rules.dmg_by[k]), "survivor")
	var entry := {"time": rules.time, "level": rules.level, "kills": rules.kills, "cleared": win,
		"name": Save.nickname(), "country": Save.country(), "hero": rules.hero_id, "stage": rules.stage, "hard": rules.hard, "hell": rules.hell,
		"date": Time.get_date_string_from_system()}
	Save.add_survivor_rank(entry)
	Rank.submit(get_tree(), rules.stage, rules.time, rules.hero_id, Save.country(), rules.diff())    # 서버 순위표 (주소가 있을 때)
	if not Rank.enabled() and not rules.hell:    # 구글 순위표에는 지옥 판이 없어요 (서버 순위표만)
		Leaderboard.submit(rules.stage, rules.time, rules.hero_id, Save.country(), rules.hard)    # 세계 순위표 ([제안], 구글 연동 때만)
	var place: int = Save.board_place(entry)
	Sound.jingle(win or place == 1)
	if view3d:
		view3d.sync(rules, 0.0)
	_result = {"win": win, "earned": earned, "best": best, "place": place}
	if Gags.on() and view3d:
		# 영웅마다 우스운 쓰러짐을 잠깐 보여 주고 결과 창을 띄워요
		view3d.gag_lose()
		await get_tree().create_timer(1.5).timeout
		if phase != Phase.RESULT or not is_inside_tree():
			return
	_show_result()


func _show_result() -> void:
	var win: bool = _result.win
	var earned: int = _result.earned
	var best: bool = _result.best
	var place: int = _result.place
	var got := earned + (_ad_bonus(earned) if _doubled else 0)
	var head := "버틴 시간 %s   레벨 %d   물리친 적 %d" % [time_text(rules.time), rules.level, rules.kills]
	if place > 0:
		head += "\n순위 %d위!%s" % [place, " 새 기록!" if best else ""]
	if rules.hell:
		head = "[지옥 난이도]\n" + head
	elif rules.hard:
		head = "[어려움 난이도]\n" + head
	var items_box := _items_box()
	var title := "무한 모드에서 쓰러졌어요!" if win else "쓰러졌어요!"
	# 새로 얻은 것은 개수만 한 줄로 (2026-12-13 "복잡해, 내가 뭘 먹은겨?" "간단히 보이게")
	var got_new: Array = []
	if not _codex_new.names.is_empty():
		got_new.append("도감 %d (똥전 +%d)" % [_codex_new.names.size(), int(_codex_new.coins)])
	if not _new_stickers.is_empty():
		got_new.append("스티커 %d" % _new_stickers.size())
	if not _new_titles.is_empty() and Titles.on():
		got_new.append("칭호·부적·배지 %d" % _new_titles.size())
	if not _new_skins.is_empty():
		got_new.append("스킨 %d" % _new_skins.size())
	if not got_new.is_empty():
		head += "\n새로 얻음: " + " · ".join(got_new)
	var ulv_line := LevelUI.result_text(_ulv)
	if ulv_line != "":
		head += "\n" + ulv_line
	# 자세한 건 아래로 스크롤해서 보게 뒤로 보내요
	var nudge := _upgrade_nudge()
	if nudge != "":
		head = nudge + "\n\n" + head
	var lines := head + "\n\n" + damage_text(rules.damage_report())
	lines += "\n\n" + rank_text(place, rules.stage, 3, rules.diff())
	if Gags.on():
		var ts: Array = Gags.titles({"farts": _fart_n, "kills": rules.kills, "taken": _taken, "time": rules.time,
			"level": rules.level, "cleared": rules.boss_defeated})
		lines += "\n\n칭호: " + " / ".join(ts)
	lines += "\n" + LOSE_GAGS.pick_random()
	if not win:
		lines += "\n팁: 멈추지 말고 빙글빙글 돌면서 구슬을 모아요"
	if items_box != null:    # 아이템 칸이 들어가니 빈 줄을 줄여 단추가 화면 안에 들어오게 해요
		lines = lines.replace("\n\n", "\n")
	var buttons: Array = []
	if earned > 0 and not _doubled and Ads.available():
		buttons.append(["광고 보고 똥전 %s 받기" % _ad_mult_text(Remote.num("ad_coin_mult")), _watch_double_ad.bind(earned)])
	show_panel(title, lines, buttons + [
		["다시 하기", restart],
		["캐릭터 강하게", func() -> void: get_tree().change_scene_to_file(HERO_SCENE)],
		["장 고르기", go_select],
		["처음으로", go_title],
	], _result_top(got, items_box != null), items_box, true)
	if not _ulv_shown:    # 레벨이 올랐으면 축하 연출 (한 번만)
		_ulv_shown = true
		LevelUI.celebrate(overlay_root, _ulv)


## 첫 강화 안내 (2026-12-29): 처음 몇 판은 번 똥전으로 뭘 하는지 몰라서 그냥 다시 하기만 눌러요.
## 캐릭터 Lv가 낮고 다음 강화를 살 만큼 모았으면 결과 창 맨 위에 한 줄로 알려 줘요.
func _upgrade_nudge() -> String:
	if rules.raid or rules.tower:
		return ""
	var lv: int = Save.hero_level(rules.hero_id)
	if lv > 3:
		return ""
	var cost: int = Rules.hero_lv_cost(lv)
	if Save.survivor_coins() < cost:
		return ""
	return "똥전 %d개 모았어요! '캐릭터 강하게'에서\n똥전으로 영웅을 더 세게 만들 수 있어요." % Save.survivor_coins()


## 결과 창 위쪽: 쓰러진 그림 + 번 똥전을 크게 (2026-12-13 "똥전 얼마 벌었는지 눈에 띄게")
func _result_top(got: int, small: bool) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.add_child(_death_portrait(_me_badge(), small))
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.92, 0.55)
	sb.border_color = Color(0.85, 0.55, 0.1)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	pc.add_child(v)
	var big := Label.new()
	big.text = "똥전 +%s%s" % [big_num(got), ("  광고 %s!" % _ad_mult_text(_ad_mult)) if _doubled else ""]
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(big, 54, Color(0.55, 0.3, 0.0), Color.WHITE, 6)
	v.add_child(big)
	var tot := Label.new()
	tot.text = "모은 똥전 %s" % big_num(Save.survivor_coins())
	tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(tot, 28, Cute.COCOA)
	v.add_child(tot)
	col.add_child(pc)
	return col


## 이번 판에 주운 아이템 칸 (아이콘·개수·NEW, 없으면 null)
func _items_box(extra_runes: Array = []) -> Control:
	var list := ResultItems.entries(rules.runes_got + extra_runes, rules.outfits_got, rules.eaten, _new_runes, _new_outfits)
	return ResultItems.make(list, 250.0, minf(700.0, screen_size().x - 60.0))


## 쓰러진 영웅 그림 (지친 사망 모션, 위쪽에 국기·이름을 같이 얹어요)
func _death_portrait(badge: Control = null, small := false) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	if badge:
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(badge)
	var v := DeathPortrait.make(rules.hero_id, Vector2(300, 210) if small else Vector2(480, 340), rules.muscle_lv)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(v)
	if rules.hero_id == "ddonggun":
		col.add_child(_muscle_badge())
	return col


## 똥건 "오늘의 몸매" (2026-12-29): 이번 판에 어디를 많이 썼는지 이름과 부위별 단계
func _muscle_badge() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var l := Label.new()
	l.name = "MuscleTitle"
	l.text = "오늘의 몸매: %s" % rules.muscle_title()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(l, 32, Color(0.75, 0.3, 0.05), Color.WHITE, 5)
	v.add_child(l)
	var m: Dictionary = rules.muscle_lv
	var d := Label.new()
	d.text = "팔 %d  다리 %d  배 %d  머리 %d" % [int(m.arm), int(m.leg), int(m.belly), int(m.head)]
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(d, 25, Cute.COCOA)
	v.add_child(d)
	return v


## 내 국기와 이름 (결과 창 위쪽)
func _me_badge() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var f := FlagIcon.new(Save.country())
	f.custom_minimum_size = Vector2(60, 40)
	row.add_child(f)
	var l := Label.new()
	l.text = Save.nickname()
	Cute.style_label(l, 32, Cute.COCOA)
	row.add_child(l)
	return row


## 스킬마다 준 피해 (많은 순서로 5개, 2026-11-29 사용자: "어느 스킬 데미지를 얼마나 줬는지")
static func damage_text(report: Array) -> String:
	var total := 0.0
	for r in report:
		total += float(r[1])
	var out: Array = ["스킬별 피해 (모두 %s)" % big_num(total)]
	for i in mini(report.size(), 5):
		out.append("%d. %s  %s  (%d%%)" % [i + 1, String(report[i][0]), big_num(float(report[i][1])), roundi(100.0 * float(report[i][1]) / maxf(total, 1.0))])
	if report.is_empty():
		out.append("아직 아무도 못 때렸어요")
	return "\n".join(out)


## 12345 → 12,345
static func big_num(v: float) -> String:
	var t := str(roundi(v))
	var out := ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return t + out


## 이 무대 순위표 (5위까지, 캐릭터마다 한 줄, 이번 판은 ▶ 표시)
static func rank_text(place: int, stage := 0, top := 5, diff := 0) -> String:
	var out: Array = ["%s%s 순위표" % [String(Rules.STAGES[stage].name), [" (어려움)", " (지옥)"][diff - 1] if diff > 0 else ""]]
	var ranks: Array = Save.survivor_board(stage, diff >= 1, diff == 2)
	for i in mini(ranks.size(), top):
		var r: Dictionary = ranks[i]
		out.append("%s%d위  %s  %s  %s%s" % ["▶ " if i + 1 == place else "", i + 1, String(Rules.HEROES[String(r.hero)].name), time_text(float(r.time)), String(r.get("name", Save.nickname())), "  ★" if r.get("cleared", false) else ""])
	return "\n".join(out)


func go_select() -> void:
	change_scene(SELECT_SCENE)


## 변기 물 내림을 쓰면 화면 오른쪽에 커다란 변기 레버가 철컥 내려가요 (2026-11-29 사용자 아이디어)
func _flush_lever() -> void:
	if hud_root == null or hud_root.has_node("FlushLever"):
		return
	var lv := FlushLever.new()
	lv.name = "FlushLever"
	var ex := ScreenMode.extra(get_tree())
	lv.position = Vector2(720 - 150, 430) + Vector2(ex.x, ex.y * 0.5)
	lv.size = Vector2(140, 170)
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(lv)
	_sfx("swing", 0.6, -8.0, 0.3)
	var tw := lv.create_tween()
	tw.tween_property(lv, "modulate:a", 1.0, 0.08).from(0.0)
	tw.tween_property(lv, "pull", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.45)
	tw.tween_property(lv, "modulate:a", 0.0, 0.25)
	tw.tween_callback(lv.queue_free)


class FlushLever extends Control:
	var pull := 0.0:
		set(v):
			pull = v
			queue_redraw()

	func _draw() -> void:
		var ink := Color(0.08, 0.05, 0.06)
		# 변기 물통 (하얀 통 + 파란 물결)
		var tank := Rect2(Vector2(10, 40), Vector2(110, 120))
		draw_rect(tank.grow(5), ink)
		draw_rect(tank, Color(0.97, 0.97, 1.0))
		draw_rect(Rect2(Vector2(18, 120), Vector2(94, 32)), Color(0.45, 0.75, 1.0, 0.4 + pull * 0.5))
		# 레버: 손잡이가 위에서 아래로 철컥
		var pivot := Vector2(110, 62)
		var tip := pivot + Vector2(-70, 0).rotated(lerpf(0.5, -0.9, pull))
		draw_line(pivot, tip, ink, 18.0)
		draw_line(pivot, tip, Color(0.75, 0.78, 0.85), 11.0)
		draw_circle(tip, 14.0, ink)
		draw_circle(tip, 10.0, Color(0.95, 0.75, 0.25))
		draw_circle(pivot, 10.0, ink)
		draw_circle(pivot, 6.0, Color(0.75, 0.78, 0.85))
		if pull > 0.6:
			var f := preload("res://assets/fonts/Jua-Regular.ttf")
			draw_string_outline(f, Vector2(4, 32), "쏴아~", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, ink)
			draw_string(f, Vector2(4, 32), "쏴아~", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.5, 0.85, 1.0))


## 끌기 받침 (손가락을 댄 곳에 동그라미가 생겨요)
class Joystick extends Control:
	var on := false
	var origin := Vector2.ZERO
	var finger := Vector2.ZERO

	func set_state(o: bool, a: Vector2, b: Vector2) -> void:
		if o != on or a != origin or b != finger:
			on = o
			origin = a
			finger = b
			queue_redraw()

	func _draw() -> void:
		if not on:
			return
		# 화면 가장자리에서 받침이 잘리지 않게, 그림만 안쪽으로 밀어요 (움직임 계산은 그대로)
		var m := 90.0 + 8.0
		var sz := get_viewport_rect().size if get_viewport() else Vector2(720, 1280)
		var shown := Vector2(clampf(origin.x, m, maxf(m, sz.x - m)), clampf(origin.y, m, maxf(m, sz.y - m)))
		var f := finger + (shown - origin)
		draw_circle(shown, 90.0, Color(1, 1, 1, 0.14))
		draw_arc(shown, 90.0, 0, TAU, 48, Color(1, 1, 1, 0.5), 4.0)
		draw_circle(f, 38.0, Color(1, 0.85, 0.4, 0.55))


## 보스가 옷을 떨어뜨렸어요: 바로 옷장에 들어가요
func _on_outfit(id: String) -> void:
	if not Save.grant_equip(id):
		if Rules.legend_dup_max(id) > 0 and Save.add_equip_dup(id, Rules.legend_dup_max(id)):    # 같은 전설 옷을 또 얻으면 겹침 +1
			Sound.play("win", 1.2, 0.0)
			impact(CENTER + Vector2(0, -200), "%s ★%d!" % [String(Rules.EQUIP[id].name), Save.equip_dup(id)], Rules.OUTFIT_GRADES[4].color.lightened(0.15), 1.7)
			if view3d:
				view3d.on_rune_pillar(rules.hero, Rules.OUTFIT_GRADES[4].color, false)
		return
	_new_outfits[id] = true
	var g := Rules.outfit_grade(id)
	var gcol: Color = Rules.OUTFIT_GRADES[g].color
	var text := "새 옷 획득! [%s] %s" % [String(Rules.OUTFIT_GRADES[g].name), String(Rules.EQUIP[id].name)]
	Sound.play("win", 1.0 + g * 0.05, -2.0 + g)
	impact(CENTER + Vector2(0, -200), text, gcol.lightened(0.15), 1.6 + g * 0.15)
	if view3d:
		view3d.on_rune_pillar(rules.hero, gcol, false)


## 룬을 주웠어요: 주머니에 바로 넣고, 등급이 높을수록 크게 (전설은 황금빛 기둥 + 큰 소리)
func _on_rune(rid: String, pos: Vector2) -> void:
	if Runes.count(rid) == 0:
		_new_runes[rid] = true
	Runes.pick_up(rid)
	var g := Runes.grade_of(rid)
	var col := Runes.color_of(rid)
	var text := "룬 획득! %s %s%s" % [Runes.grade_name(rid), Runes.name_of(rid), " (%s)" % ("지옥 전용" if Runes.is_hell(rid) else "어려움 전용") if Runes.is_hard(rid) else ""]
	if g == Runes.LEGEND:
		Sound.play("win", 1.0, 0.0)
		Sound.play("roar", 1.3, -6.0)
		impact(CENTER + Vector2(0, -200), "룬 획득! 전설 " + Runes.name_of(rid), col, 2.4)
		shake(6.0)
		if view3d:
			view3d.on_rune_pillar(pos, col, true)
	else:
		Sound.play("power", 1.2 + g * 0.1, -4.0 + g)
		if g >= 2:
			impact(CENTER + Vector2(0, -200), text, col, 1.2 + g * 0.2)
		elif view3d:
			view3d.comic(CENTER + Vector2(0, -150), text, col.lightened(0.2), 0.8)
		if view3d:
			view3d.on_rune_pillar(pos, col, false)
