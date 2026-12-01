extends "res://tests/test_base.gd"
## 혼자 하는 레이드 자동 확인: 보스·예고·내려찍기·승패·비용·횟수
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote.reset()
	check(Remote.num("raid_boss_hp") == 30000.0 and Remote.num("raid_cost") == 10000.0 and Remote.num("raid_reward") == 15000.0 and int(Remote.num("raid_daily_limit")) == 3, "레이드 기본 숫자")
	check(FileAccess.file_exists("res://config/remote_config.json") and Remote.parse(FileAccess.get_file_as_string("res://config/remote_config.json")) != null, "설정 파일 통과")
	# 저장: 비용·횟수
	Save.set_value("coins", 12000, "survivor")
	check(Save.raid_begin(10000) and Save.survivor_coins() == 2000 and Save.raid_tries_today() == 1, "시작하면 비용이 나가고 횟수가 올라요")
	check(not Save.raid_begin(10000) and Save.survivor_coins() == 2000 and Save.raid_tries_today() == 1, "똥전이 모자라면 아무것도 안 바뀌어요")
	Save.raid_end(true, 15000, 1.0)
	check(Save.survivor_coins() == 17000 and Save.raid_clears() == 1, "클리어하면 보상")
	Save.raid_end(false, 15000, 0.4)
	check(Save.survivor_coins() == 17000 and is_equal_approx(Save.raid_best(), 1.0), "실패하면 보상 없음")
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
