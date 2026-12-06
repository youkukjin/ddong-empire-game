extends "res://tests/test_base.gd"
## 혼자 하는 레이드 자동 확인: 보스·예고·내려찍기·승패·비용·횟수
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote.reset()
	check(Remote.num("raid_boss_hp") == 30000.0 and int(Remote.num("raid_daily_limit")) == 3, "레이드 기본 숫자")
	check(FileAccess.file_exists("res://config/remote_config.json") and Remote.parse(FileAccess.get_file_as_string("res://config/remote_config.json")) != null, "설정 파일 통과")
	# 저장: 하루 횟수 (첫 도전 무료, 나머지는 광고)
	check(Remote.num("raid_free") == 1.0 and Remote.num("raid_reward_grade") == 1.0, "무료 1번, 보상 고급 룬")
	check(Save.raid_tries_today() == 0, "오늘 처음이면 0번")
	Save.raid_begin()
	check(Save.raid_tries_today() == 1, "시작하면 횟수가 올라요")
	check(Save.raid_tries_today("octo") == 0, "다른 보스 횟수는 따로 0번")
	Save.raid_begin("octo")
	check(Save.raid_tries_today("octo") == 1 and Save.raid_tries_today() == 1, "보스마다 따로 올라요")
	Save.raid_end(true, 1.0)
	check(Save.raid_clears() == 1 and is_equal_approx(Save.raid_best(), 1.0), "클리어 기록")
	Save.raid_end(false, 0.4)
	check(is_equal_approx(Save.raid_best(), 1.0) and Save.raid_clears() == 1, "실패는 기록만 (최고 유지)")
	# 규칙
	var r := Rules.new(5)
	r.set_stage(Rules.RAID_STAGE)
	r.set_hero("icy")
	r.start_raid()
	var warned := false
	var slammed := false
	var t := 0.0
	var hp0 := r.max_hp
	while t < 70.0:
		for ev in r.tick(0.05, Vector2.ZERO):
			if ev.type == "raid_warn":
				warned = true
			if ev.type == "raid_slam":
				slammed = true
		r.hp = maxf(r.hp, 1.0)
		while not r.choices.is_empty():
			r.choose(0)
		t += 0.05
	var b := r.raid_boss()
	check(not b.is_empty() and b.max_hp == 30000.0 and b.kind == "mutant" and b.boss, "보스는 체력 30000 하나")
	check(warned and slammed and r.raid_slams == 1, "60초에 예고 뒤 한 번 쾅")
	check(r.outcome() == Rules.Outcome.ONGOING and not r.can_revive() and r.earned_coins() == 0, "레이드는 부활·똥전 없음")
	b.hp = 0.0
	r.tick(0.05, Vector2.ZERO)
	check(r.outcome() == Rules.Outcome.WIN, "보스를 잡으면 클리어")
	# 시간 초과
	var r2 := Rules.new(6)
	r2.set_stage(Rules.RAID_STAGE)
	r2.start_raid()
	r2.time = 299.99
	r2.hp = 1e9
	r2.max_hp = 1e9
	r2.tick(0.05, Vector2.ZERO)
	check(r2.outcome() == Rules.Outcome.LOSE, "시간이 끝나면 실패")
	# 내려찍기: 서 있으면 맞고, 피하면 안 맞아요
	var r3 := Rules.new(7)
	r3.set_stage(Rules.RAID_STAGE)
	r3.start_raid()
	r3.tick(0.05, Vector2.ZERO)
	r3.raid_warn_pos = r3.hero
	r3.raid_warn_left = 0.01
	var h := r3.hp
	r3.invuln = 0.0
	r3.tick(0.05, Vector2.ZERO)
	check(r3.hp < h - 39.0, "동그라미 안에 있으면 크게 아파요")
	var r4 := Rules.new(8)
	r4.set_stage(Rules.RAID_STAGE)
	r4.start_raid()
	r4.tick(0.05, Vector2.ZERO)
	r4.raid_warn_pos = r4.hero + Vector2(900, 0)
	r4.raid_warn_left = 0.01
	r4.invuln = 0.0
	h = r4.hp
	r4.tick(0.05, Vector2.ZERO)
	check(r4.hp >= h - 5.0, "피하면 안 맞아요")
	var rn := Rules.new(9)
	check(not rn.raid and hp0 > 0.0, "평소 판은 레이드 아님")
	# 두 번째 보스: 먹물 똥문어 (먹물 동그라미 5개 동시, 간격 20초)
	check(Remote.num("raid2_boss_hp") == 34000.0 and Remote.num("raid2_reward_grade") == 2.0, "문어 기본 숫자 (체력 34000, 희귀 룬)")
	Remote.apply_text(FileAccess.get_file_as_string("res://config/remote_config.json"))
	check(Remote.raid_name("octo", "x") == "먹물 똥문어" and Remote.raid_name("none", "기본") == "기본", "보스 이름은 원격 설정")
	Remote.reset()
	var o := Rules.new(10)
	o.set_stage(Rules.RAID_STAGE)
	o.start_raid("octo")
	var rings := 0
	var slams := 0
	var t2 := 0.0
	while t2 < 24.0:
		for ev in o.tick(0.05, Vector2.ZERO):
			if ev.type == "raid_warn":
				rings += 1
			if ev.type == "raid_slam":
				slams += 1
		o.hp = maxf(o.hp, 1.0)
		while not o.choices.is_empty():
			o.choose(0)
		t2 += 0.05
	var ob := o.raid_boss()
	check(not ob.is_empty() and ob.kind == "octo" and ob.max_hp == 34000.0, "문어 보스 체력 34000")
	check(rings == 5 and slams == 5 and o.raid_slams == 1, "20초에 먹물 동그라미 5개가 한꺼번에 예고·쾅")
	ob.hp = 0.0
	o.tick(0.05, Vector2.ZERO)
	check(o.outcome() == Rules.Outcome.WIN, "문어를 잡으면 클리어")
	var o2 := Rules.new(11)
	o2.set_stage(Rules.RAID_STAGE)
	o2.start_raid("octo")
	o2.tick(0.05, Vector2.ZERO)
	o2.raid_rings = [o2.hero + Vector2(900, 0), o2.hero + Vector2(0, 900)]
	o2.raid_warn_left = 0.01
	o2.invuln = 0.0
	var h2 := o2.hp
	o2.tick(0.05, Vector2.ZERO)
	check(o2.hp >= h2 - 5.0, "문어: 동그라미 밖이면 안 맞아요")
	o2.raid_rings = [o2.hero + Vector2(60, 0)]
	o2.raid_warn_left = 0.01
	o2.invuln = 0.0
	h2 = o2.hp
	o2.tick(0.05, Vector2.ZERO)
	check(o2.hp < h2 - 20.0, "문어: 동그라미 안이면 아파요")
	Save.raid_end(false, 0.3, "octo")
	check(is_equal_approx(Save.raid_best("octo"), 0.3) and is_equal_approx(Save.raid_best(), 1.0), "보스별 최고 기록 따로")
