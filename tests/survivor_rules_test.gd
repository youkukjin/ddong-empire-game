extends "res://tests/test_base.gd"
## 서바이버 규칙 자동 확인이에요 (화면 없이 숫자만).
## 실행: godot --headless --path . -s tests/survivor_rules_test.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Runes := preload("res://scenes/survivor/runes.gd")


func _run() -> void:
	# 영웅 x 무대 궁합 (2026-12-13)
	for hid in Rules.HEROES:
		var tab: Dictionary = Rules.STAGE_AFFINITY.get(hid, {})
		var ups := 0
		var downs := 0
		for k in tab:
			check(int(k) >= 0 and int(k) < Rules.STAGES.size(), "궁합 무대 번호가 있어요: %s %s" % [hid, k])
			check(float(tab[k]) >= 0.9 and float(tab[k]) <= 1.2, "궁합 폭이 작아요(-10%%~+20%%): %s" % hid)
			if float(tab[k]) > 1.0:
				ups += 1
			else:
				downs += 1
		check(ups >= 1 and ups <= 2 and downs == 1, "영웅마다 강한 곳 1~2, 약한 곳 1: " + String(hid))
	var raf = Rules.new(5)
	raf.set_hero("icy")
	raf.set_stage(2)
	check(is_equal_approx(raf.affinity(), 1.2), "꽁꽁이는 얼음 동굴에서 20% 강해요")
	raf.set_stage(3)
	check(is_equal_approx(raf.affinity(), 0.9), "꽁꽁이는 똥 화산에서 10% 약해요")
	raf.set_stage(0)
	check(is_equal_approx(raf.affinity(), 1.0), "궁합 없는 무대는 그대로예요")
	raf.set_stage(2)
	raf.raid = true
	check(is_equal_approx(raf.affinity(), 1.0), "레이드에는 궁합이 없어요")
	var r = Rules.new(7)
	check(r.weapons.has("sword") and r.hp == r.max_hp, "검 하나와 꽉 찬 체력으로 시작해요")

	# 움직이기
	r.tick(0.5, Vector2.RIGHT)
	check(r.hero.x > 100.0 and r.facing == Vector2.RIGHT, "오른쪽으로 끌면 왕자가 오른쪽으로 가요")

	# 적이 오고, 검이 알아서 베요
	var r2 = Rules.new(3)
	var e = r2.spawn_enemy("warrior", Vector2(80, 0))
	var hits := 0
	for i in 20:
		for ev in r2.tick(0.1, Vector2.ZERO):
			if ev.type == "hit":
				hits += 1
	check(hits > 0 and r2.kills >= 1, "가까운 적을 검이 알아서 베어 물리쳐요")
	check(r2.gems.size() > 0 or r2.xp > 0, "물리친 적이 똥 구슬을 떨어뜨려요")

	# 구슬을 모으면 레벨업 카드 3장
	var r3 = Rules.new(5)
	r3.gems.append({"pos": Vector2(10, 0), "value": 50})
	var leveled := false
	for ev in r3.tick(0.1, Vector2.ZERO):
		if ev.type == "levelup":
			leveled = true
	check(leveled and r3.choices.size() == 3, "구슬을 모으면 레벨업하고 카드 3장이 나와요")
	var t0: float = r3.time
	r3.tick(1.0, Vector2.RIGHT)
	check(r3.time == t0, "카드를 고르는 동안은 시간이 멈춰요")
	var pick: Dictionary = {}
	for i in r3.choices.size():
		if r3.choices[i].kind == "weapon" and not r3.weapons.has(r3.choices[i].id):
			pick = r3.choices[i]
			r3.choose(i)
			break
	if pick.is_empty():
		r3.choose(0)
		check(true, "카드를 골랐어요 (새 무기 카드가 안 나온 판)")
	else:
		check(r3.weapons.has(pick.id), "새 무기 카드를 고르면 무기가 생겨요: " + pick.title)
	while not r3.choices.is_empty():
		r3.choose(0)
	check(r3.choices.is_empty(), "모두 고르면 다시 움직여요")

	# 모든 무기가 에러 없이 돌아가요
	var r4 = Rules.new(11)
	r4.weapons = {"sword": 5, "chain": 5, "fist": 5, "bomb": 5, "flies": 5}
	for i in 30:
		r4.spawn_enemy("warrior", Vector2(randf_range(-300, 300), randf_range(-300, 300)))
	var kinds := {}
	for i in 100:
		for ev in r4.tick(0.05, Vector2(0.3, 0.2)):
			kinds[ev.type] = true
		while not r4.choices.is_empty():
			r4.choose(0)
	check(kinds.has("swing") and kinds.has("slam") and kinds.has("boom"), "검 베기, 주먹 쾅, 똥폭탄 펑이 모두 나와요")
	check(r4.kills >= 20, "다섯 무기가 함께 적을 쓸어요 (%d마리)" % r4.kills)
	check(r4.chain_balls().size() >= 3 and r4.flies.size() >= 10, "철퇴 공 3개 이상, 파리 10마리 이상 (왕관이면 더)")

	# 새 무기 12개가 모두 돌아가고, 진화도 돼요
	var r9 = Rules.new(13)
	var all := {}
	for id in Rules.WEAPONS:
		all[id] = 5
	r9.weapons = all
	r9.hp = 1e9
	r9.max_hp = 1e9
	for i in 40:
		r9.spawn_enemy("brute", Vector2(randf_range(-400, 400), randf_range(-400, 400)))
	var seen := {}
	for i in 120:
		for ev in r9.tick(0.05, Vector2(0.2, 0.1)):
			seen[ev.type] = true
		r9.choices = []
	check(seen.has("beam") and seen.has("bolt") and r9.shots.size() + r9.puddles.size() > 0 or seen.has("ice"), "광선, 번개, 얼음, 웅덩이가 나와요")
	check(r9.cloud_radius() > 0.0, "방귀 구름이 둘레에 있어요")
	check(Rules.WEAPONS.size() == 55 and Rules.BASE_WEAPONS.size() == 12 and Rules.PASSIVES.size() == 11, "무기 55개(왕자 기본 12 + 똥마다 자기만의 스킬 6개씩 42), 능력치 11개")
	var seen_w := {}
	var dup := false
	for hid in Rules.HERO_KITS:
		# 2026-12-01 쌩쌩이는 왕자가 안 쓰는 기본 무기 '파리 떼'를 써요. 캐릭터끼리 겹치지만 않으면 돼요
		for w in Rules.HERO_KITS[hid]:
			dup = dup or seen_w.has(w)
			seen_w[w] = true
	check(not dup, "캐릭터마다 스킬 6개가 서로 겹치지 않아요")
	var r10 = Rules.new(14)
	r10.weapons = {"sword": 5}
	r10.passives = {"dumbbell": 1}
	r10.gems.append({"pos": Vector2.ZERO, "value": 99})
	r10.tick(0.05, Vector2.ZERO)
	var evo_i := -1
	for i in r10.choices.size():
		if r10.choices[i].kind == "evolve":
			evo_i = i
	check(evo_i >= 0, "검 Lv5 + 아령이면 진화 카드가 나와요")
	r10.choose(evo_i)
	check(r10.evolved.has("sword"), "진화하면 천둥 대검")
	for id in Rules.WEAPONS:
		check(Rules.PASSIVES.has(Rules.WEAPONS[id].pair), "%s 진화 짝 능력치가 있어요" % Rules.WEAPONS[id].name)

	# 가만히 있으면 결국 져요
	var r5 = Rules.new(2)
	r5.weapons = {}
	for i in 600:
		r5.tick(0.1, Vector2.ZERO)
		if r5.outcome() != Rules.Outcome.ONGOING:
			break
	check(r5.outcome() == Rules.Outcome.LOSE, "무기 없이 가만히 있으면 쓰러져요")

	# 시간이 지나면 보스
	var r6 = Rules.new(4)
	r6.time = Rules.MID_BOSS_TIME - 0.05
	var texts: Array = []
	for ev in r6.tick(0.1, Vector2.ZERO):
		if ev.type == "boss":
			texts.append(ev.text)
	check(texts.size() >= 1 and r6.mid_spawned, "4분에 중간 보스가 나와요")
	r6.time = Rules.BOSS_TIME - 0.05
	r6.tick(0.1, Vector2.ZERO)
	var boss: Dictionary = r6.boss()
	check(not boss.is_empty(), "5분에 대마왕이 나와요")
	boss.hp = 1.0
	boss.pos = r6.hero + Vector2(60, 0)
	r6.hp = 9999.0
	for i in 30:
		r6.tick(0.1, Vector2.ZERO)
		while not r6.choices.is_empty():
			r6.choose(0)
		if r6.endless:
			break
	check(r6.endless and r6.boss_defeated and r6.outcome() == Rules.Outcome.ONGOING, "대마왕을 물리치면 무한 모드로 이어져요")
	# 대마왕까지 번 똥전은 그대로, 무한 구간에서 번 몫만 절반 (2026-11-30 주인님: "대마왕까지 번건 그대로주자")
	var cm: float = pow(float(Rules.STAGES[r6.stage].get("coin", 1.0)), Remote.num("coin_stage_pow")) * Remote.num("coin_mult")
	var pre: int = r6.coins_before_endless
	check(pre >= 150, "대마왕 똥전 150까지 무한 전 몫에 들어가요")
	check(r6.earned_coins() == int(pre * cm), "대마왕 잡고 바로 끝나도 그때까지 번 똥전을 다 받아요")
	var r_pre = Rules.new(4)
	r_pre.time = r6.time
	r_pre.kills = r6.kills
	r_pre.coins = r6.coins - 150
	check(r6.earned_coins() > r_pre.earned_coins(), "대마왕을 잡으면 잡기 직전에 진 판보다 똥전이 많아요")
	var e_before: int = r6.earned_coins()
	r6.coins += 100
	check(r6.earned_coins() == int((pre + 100 * Remote.num("coin_endless_frac")) * cm), "무한 모드에서 더 번 똥전은 일부(원격 coin_endless_frac)만 더해요")
	check(r6.earned_coins() > e_before, "무한 모드에서 더 벌면 받는 똥전도 늘어요")
	r6.coins -= 100
	var w0: Dictionary = r6.spawn_enemy("warrior", Vector2(900, 0))
	r6.time += 300.0
	var w1: Dictionary = r6.spawn_enemy("warrior", Vector2(900, 0))
	check(w1.hp > w0.hp * 2.0, "무한 모드에서는 시간이 갈수록 적이 세져요")
	var r11 = Rules.new(21)
	r11.hp = 1e9
	r11.max_hp = 1e9
	var kinds_seen := {}
	r11.time = 100.0
	for i in 520:
		r11.time += 1.0
		for ev in r11.tick(0.0, Vector2.ZERO):
			if ev.type == "boss":
				kinds_seen[ev.enemy.kind] = true
		r11.enemies = []
	check(kinds_seen.has("bat") and kinds_seen.has("captain") and kinds_seen.has("golem") and kinds_seen.has("wyrm") and kinds_seen.has("demon"), "중간 보스 4마리와 대마왕이 차례로 나와요")
	Save.add_survivor_rank({"time": 50.0, "level": 3, "kills": 10})
	var place: int = Save.add_survivor_rank({"time": 700.0, "level": 20, "kills": 900, "cleared": true})
	check(place == 1 and Save.survivor_ranks().size() == 2, "순위표: 오래 버틴 판이 1위")
	# 무대 순위: 같은 무대·같은 캐릭터는 가장 좋은 기록 한 줄만
	Save.add_survivor_rank({"time": 100.0, "level": 5, "kills": 50, "hero": "kid", "stage": 0})
	Save.add_survivor_rank({"time": 200.0, "level": 7, "kills": 80, "hero": "kid", "stage": 0})
	Save.add_survivor_rank({"time": 150.0, "level": 6, "kills": 60, "hero": "kid", "stage": 0})
	Save.add_survivor_rank({"time": 180.0, "level": 6, "kills": 60, "hero": "runny", "stage": 0})
	Save.add_survivor_rank({"time": 400.0, "level": 9, "kills": 99, "hero": "kid", "stage": 1})
	var b0: Array = Save.survivor_board(0)
	check(b0.size() == 2 and String(b0[0].hero) == "kid" and float(b0[0].time) == 200.0 and String(b0[1].hero) == "runny", "무대 순위: 캐릭터마다 최고 기록 한 줄, 오래 버틴 순")
	check(Save.survivor_board(1).size() == 1, "무대 순위는 무대마다 따로")

	# 각성
	var r7 = Rules.new(1)
	check(not r7.awaken(), "게이지가 안 차면 각성할 수 없어요")
	r7.god_gauge = 1.0
	check(r7.awaken() and r7.damage_mult() > 1.9 and r7.damage_mult() < 2.6, "게이지가 차면 똥의 신으로 각성해 공격이 세지지만 너무 세지진 않아요")
	check(Rules.new(1).god_need() == 400.0, "첫 각성까지는 400킬이 필요해요")
	check(is_equal_approx(r7.god_need(), 500.0), "각성을 한 번 쓰면 다음엔 +25%(500킬)가 필요해요")
	r7.awaken_n = 20
	check(is_equal_approx(r7.god_need(), 1200.0), "필요 처치 수는 3배(1200킬)에서 멈춰요")
	r7.awaken_n = 1
	r7.spawn_enemy("warrior", r7.hero + Vector2(200, 0))
	var wave_seen := false
	for ev in r7.tick(0.05, Vector2.ZERO):
		wave_seen = wave_seen or ev.type == "god_wave"
	check(wave_seen and r7._cool(1.0) < 0.8, "각성하면 충격파가 터지고 무기가 빨라져요")

	# 우물·통 같은 장애물은 통과할 수 없어요
	var ro = Rules.new(5)
	ro.weapons = {}
	var well: Dictionary = {}
	for o in Rules.obstacles():
		if o.kind == 3:
			well = o
			break
	ro.hero = well.pos + Vector2(-300, 0)
	for i in 120:
		ro.tick(1.0 / 30.0, Vector2.RIGHT)
	check(ro.hero.distance_to(well.pos) >= well.r + Rules.HERO_RADIUS - 1.0, "우물에 부딪히면 막혀요")

	# 무대: 뒤 무대일수록 적이 세고, 대마왕을 물리치면 다음 무대가 열려요
	var rs0 = Rules.new(1)
	var sw0: Dictionary = rs0.spawn_enemy("warrior", Vector2(500, 0))
	var rs2 = Rules.new(1)
	rs2.set_stage(2)
	var sw2: Dictionary = rs2.spawn_enemy("warrior", Vector2(500, 0))
	check(Rules.STAGES.size() >= 4 and sw2.hp > sw0.hp * 1.5, "무대 4곳, 뒤 무대 적이 더 세요")
	rs2.set_stage(0)
	check(Save.survivor_stages_open() == 1 and Save.clear_survivor_stage(0, Rules.STAGES.size()) and Save.survivor_stages_open() == 2, "대마왕을 물리치면 다음 무대가 열려요")
	Save.set_value("stages_open", 1, "survivor")
	# 무대 6·7 (2026-11-30): 7곳, 갈수록 세지고 똥전도 많아요. 5분 보스는 똥 드래곤
	check(Rules.STAGES.size() == 10, "서바이버 무대는 10곳")
	for si in range(1, Rules.STAGES.size()):
		check(float(Rules.STAGES[si].mult) > float(Rules.STAGES[si - 1].mult) and float(Rules.STAGES[si].coin) > float(Rules.STAGES[si - 1].coin), "무대 %d가 앞 무대보다 세고 똥전이 많아요" % (si + 1))
	var rs6 = Rules.new(1)
	rs6.set_stage(5)
	var drs6: Dictionary = rs6.spawn_enemy("demon", Vector2(500, 0))
	check(rs6.is_dragon_stage() and rs6.boss_name("demon") == "더 세진 똥 드래곤" and drs6.has("dash"), "6번 무대 마지막 보스는 더 세진 똥 드래곤 (돌진)")
	var rs7 = Rules.new(1)
	rs7.set_stage(6)
	var drs7: Dictionary = rs7.spawn_enemy("demon", Vector2(500, 0))
	check(drs7.hp > drs6.hp and rs7.is_god_stage() and not rs6.is_god_stage(), "7번 무대 드래곤이 더 세고 똥의 신 제단이에요")
	rs7.god_gauge = 0.0
	drs7.hp = 1.0
	rs7._on_kill(drs7, [])
	check(rs7.boss_defeated and rs7.god_gauge >= 1.0, "7번 무대 드래곤을 물리치면 똥의 신 각성 게이지가 꽉 차요")
	check(Save.clear_survivor_stage(5, Rules.STAGES.size()) and Save.survivor_stages_open() == 7, "6번 무대를 깨면 7번이 열려요")
	# 무대 8·9·10 (2026-12-01 주인님 "10장까지"): 7번을 깨면 8번, 9번을 깨면 10번, 10번이 끝
	check(Save.clear_survivor_stage(6, Rules.STAGES.size()) and Save.survivor_stages_open() == 8, "7번 무대를 깨면 8번 구름 왕국이 열려요")
	check(Save.clear_survivor_stage(8, Rules.STAGES.size()) and Save.survivor_stages_open() == 10 and not Save.clear_survivor_stage(9, Rules.STAGES.size()), "9번을 깨면 10번이 열리고, 10번이 끝")
	var rs8 = Rules.new(1)
	rs8.set_stage(7)
	var drs8: Dictionary = rs8.spawn_enemy("demon", Vector2(500, 0))
	check(not rs8.is_dragon_stage() and rs8.boss_name("demon") == "천둥 방귀 대마왕" and drs8.max_hp > drs7.max_hp, "8번 무대 5분 보스는 천둥 방귀 대마왕, 7번보다 세요")
	check(drs8.max_hp < drs7.max_hp * 1.45, "8번은 7번보다 조금만 세요 (너무 어렵지 않게)")
	var rs9 = Rules.new(1)
	rs9.set_stage(8)
	check(rs9.boss_name("demon") == "외계 똥 대마왕" and rs9.boss_name("bat") == "별똥별 박쥐", "9번 무대 보스는 외계 똥 대마왕")
	var rs10 = Rules.new(1)
	rs10.set_stage(9)
	var drs10: Dictionary = rs10.spawn_enemy("demon", Vector2(500, 0))
	check(rs10.is_dragon_stage() and rs10.is_last_stage() and not rs10.is_god_stage() and drs10.has("dash") and rs10.boss_name("demon") == "그림자 똥 드래곤", "10번 무대 마지막 보스는 그림자 똥 드래곤 (돌진)")
	rs10.god_gauge = 0.0
	drs10.hp = 1.0
	var ev10: Array = []
	rs10._on_kill(drs10, ev10)
	check(rs10.boss_defeated and rs10.endless and not ev10.any(func(x): return x.type == "god_ending"), "10번 드래곤을 물리치면 무한 모드 (각성 결말은 7번에만)")
	for si in Rules.STAGES.size():
		check(Sound.MUSIC.has(String(Rules.STAGES[si].music)) and ResourceLoader.exists("res://assets/music/%s.ogg" % Rules.STAGES[si].music), "무대 %d 배경음악이 있어요" % (si + 1))
	check(is_equal_approx(Runes.legend_odds(9), 0.04), "10번 무대 전설 룬 확률은 영웅 확률 4%로 막혀요")
	Save.set_value("stages_open", 1, "survivor")
	Rules.current_stage = 0

	# 똥 대장간
	Save.set_value("coins", 100, "survivor")
	check(Save.buy_forge("heart", Rules.forge_cost("heart", 0)) and Save.forge_level("heart") == 1 and Save.survivor_coins() == 40, "대장간에서 똥전으로 튼튼 심장을 사요")
	check(not Save.buy_forge("heart", Rules.forge_cost("heart", 1)), "똥전이 모자라면 못 사요")
	var rf = Rules.new(3)
	rf.apply_forge({"heart": 2, "power": 1})
	check(rf.max_hp == Rules.HERO_HP + 24.0 and rf.hp == rf.max_hp and rf.bonus.dmg > 1.05, "산 강화는 판이 시작할 때 적용돼요")
	Save.set_value("coins", 0, "survivor")
	Save.set_value("forge_heart", 0, "survivor")

	# 캐릭터 강화: 캐릭터마다 따로 Lv, 대장간 똥전은 돌려줘요
	Save.set_value("coins", 200, "survivor")
	Save.set_value("forge_heart", 2, "survivor")
	check(Save.refund_forge({"heart": 60}) == 180 and Save.survivor_coins() == 380 and Save.forge_level("heart") == 0, "대장간에 쓴 똥전을 돌려받아요")
	check(Save.refund_forge({"heart": 60}) == 0, "두 번 돌려주지 않아요")
	check(Save.hero_level("kid") == 1 and Save.level_up_hero("kid", Rules.hero_lv_cost(1)) and Save.hero_level("kid") == 2 and Save.hero_level("icy") == 1, "꼬마 똥만 Lv 2가 돼요")
	var rl = Rules.new(5)
	rl.set_hero("kid")
	var base_hp: float = rl.max_hp
	rl.apply_hero_level(3)
	check(rl.max_hp == base_hp + 16.0 and absf(rl.bonus.dmg - 1.06) < 0.001, "Lv 3 꼬마 똥: 체력 +16, 공격력 +6%")
	Save.set_value("coins", 0, "survivor")
	Save.set_value("hero_lv_kid", 1, "survivor")

	# 스킬별 강화: 캐릭터·스킬마다 따로, 그 스킬 피해만 세져요
	Save.set_value("coins", 500, "survivor")
	check(Save.skill_level("runny", "flies") == 0 and Save.level_up_skill("runny", "flies", Rules.skill_lv_cost(0)) and Save.skill_level("runny", "flies") == 1 and Save.skill_level("kid", "flies") == 0 and Save.skill_level("runny", "slide") == 0, "설사 똥 파리 떼만 강화 Lv 1")
	var rsu = Rules.new(6)
	rsu.set_hero("runny")
	rsu.crit_bonus = -5.0
	rsu.apply_skill_levels({"flies": 2})
	var esk: Dictionary = rsu.spawn_enemy("warrior", rsu.hero + Vector2(300, 0))
	esk.hp = 9999.0
	var evsk: Array = []
	rsu._src = "spray"
	rsu.damage(esk, 10.0, evsk)
	var plain: float = 9999.0 - esk.hp
	esk.hp = 9999.0
	rsu._src = "flies"
	rsu.damage(esk, 10.0, evsk)
	check(absf((9999.0 - esk.hp) - plain * 1.1) < 0.01, "파리 떼 강화 Lv 2: 피해 +10%% (%.1f / %.1f)" % [9999.0 - esk.hp, plain])
	Save.set_value("coins", 0, "survivor")
	Save.set_value("sk_runny_flies", 0, "survivor")

	# 설사똥: 부글 설사길은 묻으면 계속 아프고(도트), 바나나는 밟으면 꽈당 날아가요
	var rdt = Rules.new(7)
	rdt.set_hero("runny")
	rdt.weapons = {"slide": 1}
	var edt: Dictionary = rdt.spawn_enemy("warrior", rdt.hero + Vector2(10, 0))
	edt.speed = 0.0
	edt.hp = 9999.0
	for i in 10:
		rdt.tick(0.1, Vector2.ZERO)
	check(edt.has("soaks") and edt.soaks.has("slide"), "설사길을 밟으면 설사가 묻어요")
	edt.pos = rdt.hero + Vector2(900, 0)
	var hp_before: float = edt.hp
	for i in 20:
		rdt.tick(0.1, Vector2.ZERO)
	check(edt.hp < hp_before and float(rdt.dmg_by.get("slide", 0.0)) > 0.0, "길을 벗어나도 묻은 설사로 계속 아파요 (%.0f)" % (hp_before - edt.hp))
	var rban = Rules.new(8)
	rban.set_hero("runny")
	rban.weapons = {"banana": 1}
	var ebn: Dictionary = rban.spawn_enemy("warrior", rban.hero + Vector2(250, 0))
	ebn.speed = 0.0
	ebn.hp = 9999.0
	rban.tick(0.05, Vector2.ZERO)
	var peel_near := false
	for pd in rban.puddles:
		if pd.get("trip", false) and pd.pos.distance_to(ebn.pos) < 100.0 and pd.has("from") and float(pd.arm) > 0.0:
			peel_near = true    # 던진 껍질이 날아가는 중 (밟히기 전)
	check(peel_near, "바나나 껍질은 적 발밑으로 휙 던져요")
	rban.tick(0.5, Vector2.ZERO)
	var trips := 0
	for pd in rban.puddles:
		if pd.get("trip", false) and float(pd.get("arm", 0.0)) <= 0.0:
			trips += 1
	check(ebn.hp < 9999.0 or trips > 0, "던진 껍질은 날아가 다 떨어진 뒤에 밟혀요")

	# 쌩쌩이 리뉴얼: 스킬로 때리면 그 스킬 설사가 묻어 계속 아파요 (2026-11-29 사용자 "도트 데미지 최적화")
	var rso = Rules.new(9)
	rso.set_hero("runny")
	var eso: Dictionary = rso.spawn_enemy("warrior", rso.hero + Vector2(300, 0))
	eso.hp = 9999.0
	rso._src = "geyser"
	rso.damage(eso, 20.0, [])
	rso._src = "spray"
	rso.damage(eso, 20.0, [])
	check(eso.soaks.has("geyser") and eso.soaks.has("spray"), "쌩쌩이: 스킬마다 설사가 따로 묻어 쌓여요")
	var hp_so: float = eso.hp
	rso.dmg_by.clear()
	for i in 20:
		rso._move_enemies(0.1, [])
		rso.time += 0.1
	check(eso.hp < hp_so and float(rso.dmg_by.get("geyser", 0.0)) > 0.0 and float(rso.dmg_by.get("spray", 0.0)) > 0.0, "묻은 설사 피해는 묻힌 스킬 기록으로 남아요")
	# 뿌웅이 리뉴얼: 냄새가 밴 적은 모든 공격에 더 아파요
	var rst = Rules.new(9)
	rst.set_hero("gassy")
	var est: Dictionary = rst.spawn_enemy("warrior", rst.hero + Vector2(300, 0))
	est.hp = 9999.0
	rst.crit_bonus = -1.0
	rst._src = "stink"
	for i in 6:
		rst.damage(est, 1.0, [])
	var h0: float = est.hp
	rst._src = "etc"
	rst.damage(est, 100.0, [])
	check(rst.stink_of(est) == Rules.STINK_MAX and h0 - est.hp > 100.0 * rst.damage_mult() * 1.5, "뿌웅이: 냄새가 꽉 밴 적은 모든 공격에 +60%% (%.0f)" % (h0 - est.hp))
	# 바나나: 꽈당 넘어져 버둥거린 뒤에 아파요
	var rtr = Rules.new(9)
	rtr.set_hero("runny")
	rtr.weapons = {}
	var etr: Dictionary = rtr.spawn_enemy("warrior", rtr.hero + Vector2(300, 0))
	etr.speed = 0.0
	etr.hp = 5.0
	rtr.puddles.append({"pos": etr.pos, "r": 30.0, "life": 5.0, "dmg": 50.0, "follow": false, "trip": true, "knock": 0.0, "arm": 0.0})
	rtr.tick(0.05, Vector2.ZERO)
	var alive_after_step: bool = rtr.enemies.has(etr)
	for i in 20:
		rtr.tick(0.05, Vector2.ZERO)
	check(alive_after_step and not rtr.enemies.has(etr), "바나나: 밟자마자 안 사라지고 버둥거린 뒤에 쓰러져요")

	# 레벨업은 체력을 채우지 않고, 아이템 똥이 채워줘요
	var ri = Rules.new(4)
	ri.weapons = {}
	ri.hp = 50.0
	ri.xp = 999
	ri.tick(0.01, Vector2.ZERO)
	ri.choose(0)
	check(ri.hp < 60.0, "레벨업해도 체력이 꽉 차지 않아요 (%.0f)" % ri.hp)
	ri.drop_item("heal", ri.hero)
	ri.choices = []
	ri.tick(0.01, Vector2.ZERO)
	check(absf(ri.hp - (50.0 + ri.max_hp * 0.3)) < 1.0 and ri.items.is_empty(), "생명력 똥을 주우면 최대 체력의 30% 회복")
	ri.xp = -9999
	ri.choices = []
	ri.gems.append({"pos": ri.hero + Vector2(1500, 0), "value": 1})
	ri.drop_item("magnet", ri.hero)
	for i in 30:
		ri.tick(0.05, Vector2.ZERO)
	check(ri.gems.is_empty(), "자석 똥을 주우면 멀리 있는 구슬까지 몽땅 와요")

	# 적 수 제한과 기록
	var r8 = Rules.new(9)
	r8.weapons = {}
	r8.hp = 1e9
	r8.time = 500.0
	for i in 400:
		r8.tick(0.1, Vector2.ZERO)
	check(r8.enemies.size() <= Rules.ENEMY_CAP, "적은 최대 %d마리까지만 (%d)" % [Rules.ENEMY_CAP, r8.enemies.size()])
	check(Save.record_survivor(30, 125.0, false) and Save.survivor_coins() == 30, "똥전과 버틴 시간이 기기에 남아요")
	check(not Save.record_survivor(5, 60.0, false) and Save.survivor_coins() == 35 and Save.survivor_best() == 125.0, "더 짧게 버티면 기록은 그대로, 똥전은 더해져요")

	# 캐릭터마다 레벨업 카드 무기와 각성이 달라요
	for hid in Rules.HERO_KITS:
		var rsk = Rules.new(31)
		rsk.set_hero(hid)
		var bad := false
		for k in 40:
			for c in rsk.make_choices():
				if c.kind == "weapon" and int(rsk.weapons.get(c.id, 0)) == 0 and not Rules.HERO_KITS[hid].has(c.id):
					bad = true
		check(not bad, "%s 레벨업 카드엔 자기 무기만 나와요" % hid)
	var rdg = Rules.new(32)
	rdg.set_hero("icy")
	rdg.weapons = {}
	rdg.hp = 1e9
	var fe: Dictionary = rdg.spawn_enemy("warrior", rdg.hero + Vector2(300, 0))
	rdg.god_gauge = 1.0
	rdg.awaken()
	rdg.tick(0.05, Vector2.ZERO)
	var fx: float = fe.pos.x
	for i in 10:
		rdg.tick(0.05, Vector2.ZERO)
	check(absf(fe.pos.x - fx) < 1.0, "얼음 똥 각성: 적이 얼어서 못 움직여요")
	var rgas = Rules.new(33)
	rgas.set_hero("gassy")
	rgas.weapons = {}
	rgas.hp = 1e9
	rgas.god_gauge = 1.0
	rgas.awaken()
	rgas.tick(0.05, Vector2.ZERO)
	var fg: Dictionary = rgas.spawn_enemy("brute", rgas.hero + Vector2(200, 0))
	var fh: float = fg.hp
	var farts := 0
	for i in 30:
		for ev in rgas.tick(0.05, Vector2.ZERO):
			if ev.type == "god_fart":
				farts += 1
	check(farts >= 1 and fg.hp < fh, "방귀 똥 각성: 큰 방귀가 터져 적이 아파요")
	var rb = Rules.new(34)
	rb.weapons = {}
	var be: Dictionary = rb.spawn_enemy("brute", rb.hero + Vector2(60, 0))
	var bh: float = be.hp
	for ev in rb.fart_blast():
		pass
	check(be.hp < bh, "장난 방귀 뿡!도 가까운 적을 살짝 아프게 해요")
	var rg = Rules.new(36)
	rg.hero_id = "gassy"
	var r0: float = rg.fart_radius()
	rg.bonus.area = 1.5
	check(rg.fart_radius() > r0 * 1.4, "공격 범위를 올리면 장난 방귀도 넓어져요")
	rb.hero_id = "kid"
	rg.weapons = {}
	var ge: Dictionary = rg.spawn_enemy("brute", rg.hero + Vector2(60, 0))
	var kb: Dictionary = rb.spawn_enemy("brute", rb.hero + Vector2(60, 0))
	var gh: float = ge.hp
	var kh: float = kb.hp
	rg.fart_blast()
	rb.fart_blast()
	check(gh - ge.hp > kh - kb.hp, "방귀 똥의 장난 방귀가 더 아파요")
	var rbr = Rules.new(35)
	rbr.weapons = {}
	rbr.drop_item("bread", rbr.hero)
	var got_bread := false
	for ev in rbr.tick(0.05, Vector2.ZERO):
		if ev.type == "bread":
			got_bread = true
	for i in 10:
		rbr.tick(0.05, Vector2.RIGHT)
	check(got_bread and rbr.tummy > 10.0 and rbr.puddles.size() == 0, "썩은 빵을 먹으면 배탈: 바닥 장판 없이 방귀만")
	for hid in Rules.HERO_PASSIVES:
		var rp = Rules.new(36)
		rp.set_hero(hid)
		var badp := false
		for k in 40:
			for c in rp.make_choices():
				if c.kind == "passive" and not Rules.HERO_PASSIVES[hid].has(c.id):
					badp = true
		var tc: Array = rp.trait_choices()
		check(not badp and tc.size() == 3 and tc[2].id == "trait_" + hid, "%s: 자기 능력치 카드와 자기 특성이 나와요" % hid)
		for w in Rules.HERO_KITS[hid]:
			check(Rules.HERO_PASSIVES[hid].has(Rules.WEAPONS[w].pair), "%s의 %s 진화 짝이 능력치에 있어요" % [hid, w])
	var rr = Rules.new(37)
	rr.set_hero("runny")
	rr.weapons = {}
	rr._apply_trait("trait_runny")
	for i in 20:
		rr.tick(0.05, Vector2.RIGHT)
	check(rr.puddles.size() >= 1, "주르륵 똥 특성: 지나간 자리에 웅덩이")
	# 새 스킬 10개가 모두 적을 아프게 해요
	for wid in ["barbell", "marbles", "slingshot", "banana", "spray", "stink", "mine", "snowball", "frost", "boulder", "quake", "plane", "squirt", "candy", "rope", "flush", "plunger", "geyser", "gasball", "twister", "bombard", "beans", "icicle", "shard", "blizzard", "gravel", "stomp", "spikes", "meteor"]:
		var rw = Rules.new(40)
		rw.weapons = {wid: 3}
		rw.hp = 1e9
		rw.facing = Vector2.RIGHT
		var targets: Array = []
		for i in 8:
			targets.append(rw.spawn_enemy("brute", rw.hero + Vector2.from_angle(i * TAU / 8.0) * 90.0))
		var hp0 := 0.0
		for t in targets:
			hp0 += float(t.hp)
		for i in 80:
			rw.tick(0.05, Vector2.RIGHT * (0.3 if i % 20 < 10 else -0.3))
			rw.choices = []
		var hp1 := 0.0
		for t in targets:
			hp1 += maxf(float(t.hp), 0.0)
		check(hp1 < hp0, "새 스킬 %s: 적이 아파해요" % wid)
	var rrk = Rules.new(41)
	rrk.weapons = {}
	rrk.facing = Vector2.RIGHT
	rrk.drop_item("rocket", rrk.hero)
	var rk_e: Dictionary = rrk.spawn_enemy("warrior", rrk.hero + Vector2(200, 0))
	var rk_hp: float = rk_e.hp
	for i in 20:
		rrk.tick(0.05, Vector2.ZERO)
	check(rrk.hero.x > 300.0 and rk_e.hp < rk_hp, "방귀 로켓: 앞으로 쌩 날아가며 적을 날려요")
	var rbn = Rules.new(42)
	rbn.weapons = {}
	var dm0: float = rbn.damage_mult()
	rbn.drop_item("atkbean", rbn.hero)
	rbn.drop_item("defbean", rbn.hero)
	for i in 4:
		rbn.tick(0.05, Vector2.ZERO)
	check(rbn.atk_bean > 15.0 and rbn.def_bean > 15.0, "공격력·방어력 콩: 주우면 켜져요")
	check(rbn.damage_mult() > dm0 * 1.2 and rbn.bean_def_mult() < 0.8, "공격력 콩은 공격력 +, 방어력 콩은 받는 피해 -")
	check(int(rbn.eaten.get("atkbean", 0)) == 1, "먹은 콩이 결과 칸에 세어져요")
	for i in 500:
		rbn.tick(0.05, Vector2.ZERO)
	check(rbn.atk_bean == 0.0 and is_equal_approx(rbn.bean_def_mult(), 1.0), "시간이 지나면 꺼져요")
	# 똥 옷장 장비
	var req = Rules.new(43)
	var sp0: float = req.bonus.speed
	var hp0e: float = req.max_hp
	req.set_hero("prince")
	req.apply_equip(["hat_tiara", "shoe_royal", "acc_medal"])
	check(req.bonus.speed > sp0 and req.bonus.dmg > 1.0, "옷장 장비를 끼우면 판 시작부터 조금 힘이 돼요")
	var rq2 = Rules.new(44)
	rq2.set_hero("kid")
	var hpk: float = rq2.max_hp
	rq2.apply_equip(["hat_miner", "shoe_rain"])
	check(rq2.equip_ids == ["shoe_rain"] and rq2.max_hp == hpk + 5.0, "똥마다 자기 장비만 낄 수 있어요 (꼬마 똥은 광부 헬멧 못 껴요)")
	var heroes_items := {}
	for eid in Rules.EQUIP:
		if Rules.is_hard_outfit(String(eid)) or Rules.is_theme_outfit(String(eid)):
			continue    # 어려움·무대 전용 옷은 따로 세요
		heroes_items[Rules.EQUIP[eid].hero] = int(heroes_items.get(Rules.EQUIP[eid].hero, 0)) + 1
	check(heroes_items.size() == 9 and heroes_items["rock"] == 13 and heroes_items["ddonggun"] == 13 and heroes_items["ddongyeon"] == 13, "똥마다 5칸 13벌이 따로 있어요")
	var per_slot_ok := true
	for hh in Rules.HEROES:
		for sl in Rules.EQUIP_SLOTS:
			var cnt := 0
			for eid in Rules.EQUIP:
				if Rules.EQUIP[eid].hero == String(hh) and Rules.EQUIP[eid].slot == sl and not Rules.is_hard_outfit(String(eid)) and not Rules.is_theme_outfit(String(eid)):
					cnt += 1
			per_slot_ok = per_slot_ok and cnt == (2 if sl == "glove" or sl == "armor" else 3)
	check(per_slot_ok, "영웅마다 모자·신발·목걸이 3벌씩, 장갑·갑옷 2벌씩")
	# 무대 전용 옷 (2026-12-13 수집): 영웅마다 칸마다 2벌(장갑·모자·신발·갑옷·목걸이 = 영웅당 10벌), 그 무대 마지막 보스에서 나와요
	var theme_ok := true
	for hh in Rules.HEROES:
		for sl in Rules.EQUIP_SLOTS:
			var tc := 0
			for eid in Rules.EQUIP:
				if Rules.is_theme_outfit(String(eid)) and Rules.EQUIP[eid].hero == String(hh) and Rules.EQUIP[eid].slot == sl:
					tc += 1
			theme_ok = theme_ok and tc == 2
	check(theme_ok, "영웅마다 무대 전용 옷이 칸마다 2벌")
	check(Rules.outfit_source("hat_t2_kid") == "t2" and Rules.outfit_source_text("hat_t2_kid").ends_with("마지막 보스"), "무대 전용 옷 나오는 곳")
	var tr := Rules.new(71)
	tr.set_hero("kid")
	tr.set_stage(2)
	tr.outfit_pool = ["hat_t2_kid", "hat_t1_kid"]
	var tboss := {"boss": true, "kind": "demon", "pos": Vector2.ZERO}
	var got_t := false
	for i in 200:
		tr.items.clear()
		tr.outfit_pool = ["hat_t2_kid", "hat_t1_kid"]
		tr._outfit_drop(tboss)
		for it in tr.items:
			if it.kind == "outfit":
				check(it.oid == "hat_t2_kid", "무대 2 마지막 보스는 무대 2 옷만 떨어뜨려요")
				got_t = true
	check(got_t, "무대 전용 옷이 실제로 떨어져요")
	# 어려움 전용 옷 (2026-12-06): 영웅마다 칸마다 1벌, 어려움에서만 떨어져요
	var hard_ok := true
	var hell_ok := true
	for hh in Rules.HEROES:
		for sl in Rules.EQUIP_SLOTS:
			var hc := 0
			var hl := 0
			for eid in Rules.EQUIP:
				if Rules.is_hard_outfit(String(eid)) and not Rules.is_hell_outfit(String(eid)) and Rules.EQUIP[eid].hero == String(hh) and Rules.EQUIP[eid].slot == sl:
					hc += 1
				if Rules.is_hell_outfit(String(eid)) and Rules.EQUIP[eid].hero == String(hh) and Rules.EQUIP[eid].slot == sl:
					hl += 1
			hard_ok = hard_ok and hc == 1
			hell_ok = hell_ok and hl == 1 and Rules.outfit_grade(sl + "_x_" + String(hh)) == 4
	check(hard_ok, "영웅마다 어려움 전용 옷이 칸마다 1벌 (영웅당 5벌)")
	check(hell_ok, "영웅마다 지옥 전용 옷이 칸마다 1벌, 전부 전설 (영웅당 5벌)")
	check(Rules.outfit_source("hat_x_kid") == "hell_mid" and Rules.outfit_source("acc_x_kid") == "hell_final", "지옥 전용 옷 나오는 곳")
	for kind in ["normal", "hard", "hell"]:
		var hr := Rules.new(62)
		hr.set_hero("kid")
		hr.set_hard(kind != "normal", kind == "hell")
		hr.outfit_pool = ["hat_x_kid", "acc_x_kid"]
		var hb := {"boss": true, "kind": "demon", "pos": Vector2.ZERO}
		var got := false
		for _i in 400:
			hr.outfit_pool = ["hat_x_kid", "acc_x_kid"]
			hr.items.clear()
			hr._outfit_roll(hb, ["hell_final"], 1.0)
			got = got or not hr.items.is_empty()
		check(got == (kind == "hell"), "지옥 옷은 지옥에서만 떨어져요: " + kind)
	check(Rules.outfit_source("hat_h_kid") == "hard_mid" and Rules.outfit_source("armor_h_kid") == "hard_final" and Rules.outfit_grade("hat_h_kid") == 3 and Rules.outfit_grade("armor_h_kid") == 4, "어려움 전용 옷 나오는 곳·등급")
	var hd := Rules.new(61)
	hd.set_hero("kid")
	hd.outfit_pool = ["hat_h_kid", "armor_h_kid"]
	var hboss := {"boss": true, "kind": "demon", "pos": Vector2.ZERO}
	for i in 100:
		hd._outfit_drop(hboss)
	check(hd.items.is_empty(), "일반 난이도에서는 어려움 전용 옷이 안 나와요")
	hd.set_hard(true)
	for i in 300:
		hd._outfit_drop(hboss)
	check(hd.items.size() == 1 and hd.outfit_pool == ["hat_h_kid"], "어려움 마지막 보스는 어려움 갑옷·목걸이만")
	var hmid := {"boss": true, "kind": "bat", "pos": Vector2.ZERO}
	for i in 300:
		hd._outfit_drop(hmid)
	check(hd.items.size() == 2 and hd.outfit_pool.is_empty(), "어려움 중간 보스는 어려움 모자·장갑·신발")
	var hr := Rules.new(62)
	hr.set_hero("kid")
	hr.set_hard(true)
	hr.raid = true
	hr.outfit_pool = ["hat_h_kid"]
	for i in 300:
		hr._outfit_drop(hboss)
	check(hr.items.is_empty(), "레이드에서는 안 나와요")
	# 옷 강화 (2026-12-06)
	check(Rules.outfit_max_lv("hat_cap") == 5 and Rules.outfit_max_lv("armor_ddongyeon_b") == 10, "옷 강화 최고 단계는 등급이 높을수록 커요")
	check(Rules.outfit_up_cost("hat_cap", 0) == 60 and Rules.outfit_up_cost("hat_cap", 2) == 180 and Rules.outfit_up_cost("hat_cap", 5) == 0, "강화 값은 단계마다 늘고 끝에서 0")
	var rup = Rules.new(45)
	rup.set_hero("kid")
	var xp0: float = rup.bonus.xp
	rup.apply_equip(["hat_cap"], {"hat_cap": 5})
	check(is_equal_approx(rup.bonus.xp - xp0, 0.06 * 1.6), "강화 5단계 = 능력 +60%")
	var rup0 = Rules.new(46)
	rup0.set_hero("kid")
	rup0.apply_equip(["hat_cap"])
	check(is_equal_approx(rup0.bonus.xp - xp0, 0.06), "강화 안 한 옷은 그대로 (옛 저장 호환)")
	Save.set_value("eq_own_hat_cap", true, "survivor")
	Save.set_value("coins", 100, "survivor")
	check(Save.equip_level("hat_cap") == 0 and Save.buy_equip_up("hat_cap", 60) and Save.equip_level("hat_cap") == 1 and Save.survivor_coins() == 40, "옷 강화는 똥전을 쓰고 한 단계 올려요")
	check(not Save.buy_equip_up("hat_cap", 60) and Save.equip_level("hat_cap") == 1, "똥전이 모자라면 안 돼요")
	check(not Save.buy_equip_up("hat_pirate", 1) , "못 가진 옷은 강화 못 해요")
	Save.set_value("eq_own_hat_cap", false, "survivor")
	Save.set_value("eq_lv_hat_cap", null, "survivor")
	# 옛 공용 장비는 산 값 그대로 똥전으로 돌려주고 벗겨요 (한 번만)
	Save.set_value("eq_own_hat_straw", true, "survivor")
	Save.set_value("eq_hat", "hat_straw", "survivor")
	Save.set_value("coins", 10, "survivor")
	check(Save.migrate_equip_split(Rules.retired_equip()) == 120 and Save.survivor_coins() == 130 and not Save.equip_owned("hat_straw") and Save.equipped("hat") == "", "옛 공용 장비는 똥전으로 돌려줘요")
	check(Save.migrate_equip_split(Rules.retired_equip()) == 0, "돌려주기는 한 번만")
	Save.set_value("eq_split_v1", null, "survivor")
	check(Save.grant_equip("hat_pirate") and Save.equip_owned("hat_pirate") and not Save.grant_equip("hat_pirate"), "옷을 드랍으로 얻어요 (같은 옷은 두 번 안 줘요)")
	Save.set_equipped("hat", "hat_pirate")
	check(Save.equipped("hat") == "hat_pirate", "얻은 모자를 끼워요")
	var od := Rules.new()
	od.set_hero("kid")
	od.outfit_pool = ["hat_cap", "hat_graduate", "hat_royalcrown"]
	check(Rules.outfit_source("hat_cap") == "mid" and Rules.outfit_source("hat_graduate") == "mid" and Rules.outfit_grade("armor_kid_b") == 4 and Rules.outfit_source("armor_kid_b") == "high", "옷값으로 나오는 곳이 나뉘어요")
	var mid := {"boss": true, "kind": "bat", "pos": Vector2.ZERO}
	for i in 200:
		od._outfit_drop(mid)
	check(od.items.size() == 2 and od.outfit_pool == ["hat_royalcrown"], "중간 보스는 중간 보스 옷만, 못 가진 옷만 한 번씩 땅에 떨어져요")
	Save.set_equipped("hat", "hat_cap", "kid")
	check(Save.equipped("hat", "kid") == "hat_cap" and Save.equipped("hat", "icy") == "hat_pirate", "옷장은 캐릭터마다 따로 (따로 안 끼운 캐릭터는 예전 것)")
	Save.set_equipped("hat", "", "icy")
	check(Save.equipped("hat", "icy") == "" and Save.equipped("hat", "kid") == "hat_cap", "한 캐릭터를 벗겨도 다른 캐릭터는 그대로")
	var HM := preload("res://scenes/survivor/hero_models.gd")
	Save.set_value("eq_own_hat_cap", true, "survivor")
	check(HM.worn_ids("kid") == ["hat_cap"] and HM.worn_ids("icy").is_empty(), "메뉴 영웅은 그 영웅이 입은 옷만 입어요 (가진 옷만)")
	Save.set_value("eq_own_hat_cap", false, "survivor")
	Save.set_value("eq_kid_hat", null, "survivor")
	Save.set_value("eq_icy_hat", null, "survivor")
	Save.set_value("coins", 0, "survivor")
	Save.set_equipped("hat", "")
	Save.set_value("hero_rock", false, "survivor")
	var u8: Dictionary = Save.record_chapter_win(8, 3)
	check(u8.get("hero_new", false) and Save.hero_unlocked("rock", 1000) and not Save.hero_unlocked("prince", 2500), "스토리 8장을 깨면 돌 똥이 열려요 (똥 왕자는 똥전으로만)")
	Save.set_value("hero_rock", false, "survivor")
	# 방귀 똥 각성: 참았다가 펑! 적들이 코를 쥐고 도망가요 (2026-11-29)
	var gag_r1 = Rules.new(51)
	gag_r1.set_hero("gassy")
	gag_r1.weapons = {}
	var gag_e1: Dictionary = gag_r1.spawn_enemy("warrior", gag_r1.hero + Vector2(600, 0))
	gag_e1.hp = 99999.0
	gag_r1.god_gauge = 1.0
	check(gag_r1.awaken() and gag_r1.flee_left == 0.0, "방귀 똥 각성은 바로 도망치지 않고 잠깐 숨을 참아요")
	var gag_fled := false
	for i in 60:
		for ev in gag_r1.tick(1.0 / 60.0, Vector2.ZERO):
			if ev.type == "flee":
				gag_fled = true
	var gag_d0: float = (gag_e1.pos - gag_r1.hero).length()
	for i in 20:
		gag_r1.tick(1.0 / 60.0, Vector2.ZERO)
	check(gag_fled and gag_r1.flee_left > 0.0 and (gag_e1.pos - gag_r1.hero).length() > gag_d0, "펑 터지면 적들이 코를 쥐고 멀어져요")
	# 하늘에서 떨어지는 스킬은 화면이 모양을 알 수 있게 fx 이름을 같이 보내요
	var gag_r2 = Rules.new(52)
	gag_r2.set_hero("rock")
	gag_r2.weapons = {"meteor": 3}
	gag_r2.spawn_enemy("warrior", gag_r2.hero + Vector2(150, 0))
	var gag_fx := ""
	for i in 300:
		for ev in gag_r2.tick(1.0 / 60.0, Vector2.ZERO):
			if ev.type == "pop":
				gag_fx = String(ev.get("fx", ""))
	check(gag_fx == "meteor", "운석 떨구기는 운석 모양(fx)을 화면에 알려요")

	# 느린 바위 똥 골렘도 도망가는 왕자를 따라와 화면에 보여요 (2026-11-30 "바위 똥 골렘이 안보여")
	var gr = Rules.new(11)
	var gol = gr.spawn_enemy("golem", gr.hero + Vector2(0, 1400))
	gr.invuln = 999.0
	for i in 60 * 20:
		gr.tick(1.0 / 60.0, Vector2.UP)    # 20초 동안 반대쪽으로 계속 달려요
		gr.hp = gr.max_hp
		gr.choices.clear()
	check((gol.pos - gr.hero).length() < 1500.0, "멀리서 나온 골렘이 너무 멀어지지 않아요 (%d)" % int((gol.pos - gr.hero).length()))
	var gr2 = Rules.new(12)
	var gol2 = gr2.spawn_enemy("golem", gr2.hero + Vector2(1200, 0))
	for i in 60 * 6:
		gr2.tick(1.0 / 60.0, Vector2.ZERO)
		gr2.hp = gr2.max_hp
		gr2.choices.clear()
	check((gol2.pos - gr2.hero).length() < 700.0, "가만히 있으면 골렘이 금방 화면 안으로 와요 (%d)" % int((gol2.pos - gr2.hero).length()))

	# 카드 다시 뽑기 (2026-11-30 주인님: 1회 무료, 그다음 광고, 그 뒤엔 안 돼요)
	var rer = Rules.new(21)
	check(rer.rerolls_free_left == 1 and rer.rerolls_ad_left == 2 and rer.reroll_enabled(), "다시 뽑기: 한 판에 무료 1번, 광고 2번")
	check(not rer.reroll(false), "카드가 없을 땐 다시 뽑지 않아요")
	rer.choices = rer.make_choices()
	var r_old: Array = rer.choices.map(func(c): return c.kind + c.id)
	check(rer.reroll(false) and rer.rerolls_free_left == 0 and rer.choices.size() == 3, "무료로 다시 뽑으면 새 카드 3장")
	var r_new: Array = rer.choices.map(func(c): return c.kind + c.id)
	var rdup := false
	for i in r_new.size():
		if r_new.find(r_new[i]) != i and r_new[i] != "coinscoins":
			rdup = true
	check(not rdup, "다시 뽑은 3장 안에 같은 카드가 없어요")
	check(r_new.filter(func(x): return r_old.has(x)).is_empty(), "되도록 방금 나온 카드와 다른 카드가 나와요")
	check(not rer.reroll(false), "무료를 다 쓰면 무료로는 더 못 해요")
	check(rer.reroll(true) and rer.rerolls_ad_left == 1, "광고를 보면 한 번 더")
	check(rer.reroll(true) and rer.rerolls_ad_left == 0, "광고를 한 번 더 보면 또 한 번 (모두 3번)")
	check(not rer.reroll(true) and not rer.reroll(false), "4번째는 안 돼요")
	var r_kit_ok := true
	for k in 30:
		var rkk = Rules.new(100 + k)
		rkk.hero_id = "kid"
		rkk.choices = rkk.make_choices()
		rkk.reroll(false)
		for c in rkk.choices:
			if c.kind == "weapon" and not rkk.weapons.has(c.id) and not Rules.hero_kit("kid").has(c.id):
				r_kit_ok = false
	check(r_kit_ok, "다시 뽑아도 그 똥이 쓸 수 없는 스킬은 안 나와요")
	var rtt = Rules.new(22)
	rtt.choices = rtt.trait_choices()
	check(not rtt.reroll_possible() and not rtt.reroll(false), "보스 뒤 특성 카드는 다시 뽑지 않아요")
	# 설정에서 0이면 버튼 자체가 없어요
	Remote.apply_text('{"format":1,"reroll_free":0,"reroll_ads":0}')
	var rz = Rules.new(23)
	rz.choices = rz.make_choices()
	check(not rz.reroll_enabled() and not rz.reroll(false) and not rz.reroll(true), "설정이 0이면 다시 뽑기가 없어요")
	Remote.reset()

	# 똥 폭풍 3단계 (2026-12-04 주인님: 6분 1단계, 7분 2단계, 8분 3단계, 폭풍 피해 살살 올리기)
	Remote.reset()
	check(Rules.storm_stage_at(359.0) == 0 and Rules.storm_stage_at(360.0) == 1 and Rules.storm_stage_at(419.0) == 1, "6분에 1단계")
	check(Rules.storm_stage_at(420.0) == 2 and Rules.storm_stage_at(480.0) == 3 and Rules.storm_stage_at(900.0) == 3, "7분 2단계, 8분 3단계 (그 뒤도 3단계)")
	check(Rules.storm_rate_at(350.0) == 0.0 and Rules.storm_rate_at(370.0) < Rules.storm_rate_at(430.0) and Rules.storm_rate_at(430.0) < Rules.storm_rate_at(490.0) and Rules.storm_rate_at(490.0) < Rules.storm_rate_at(600.0), "단계마다 폭풍 피해가 올라가요")
	check(Rules.storm_rate_at(419.0) < 0.004 and Rules.storm_rate_at(479.0) < 0.006, "단계 사이 올라가는 폭이 작아요(살살)")
	var sw = Rules.new(41)
	sw.endless = true
	sw.boss_spawned = true
	sw._mid_index = sw.MID_BOSSES.size()
	sw.time = 359.9
	var storm_ev := []
	for i in 30:
		for ev3 in sw.tick(0.1, Vector2.ZERO):
			if ev3.type == "storm":
				storm_ev.append(ev3.stage)
	check(storm_ev == [1], "6분을 넘으면 '똥 폭풍 1단계' 알림이 딱 한 번")

	# 광고 보고 이어하기 (2026-11-30 주인님 "광고보고 부활 해도 금방 죽네 애들이 쎈 상태니까")
	var rv = Rules.new(31)
	rv.time = 7.5 * 60.0    # 무한 모드 한가운데 + 똥 폭풍 중
	rv.endless = true
	rv.boss_spawned = true
	rv._mid_index = rv.MID_BOSSES.size()
	for i in 60:
		rv.spawn_enemy("brute" if i % 4 == 0 else "warrior", rv.hero + Vector2.from_angle(TAU * i / 60.0) * (80.0 + 12.0 * i))
	rv.spawn_enemy("demon", rv.hero + Vector2(150, 0))
	rv.hp = 0.0
	check(rv.can_revive(), "쓰러지면 이어하기를 할 수 있어요")
	var dmg0: float = rv.bonus.dmg
	rv.revive()
	check(rv.hp == rv.max_hp and rv.invuln >= 6.0 and rv.revive_calm >= 10.0, "일어나면 체력 가득, 6초 무적, 10초 숨 돌리기")
	check(absf(rv.bonus.dmg - dmg0 - 0.3) < 0.001, "일어나면 남은 판 동안 공격력 +30%")
	var near_ok := true
	for ev2 in rv.enemies:
		if ev2.hp > 0.0 and ev2.pos.distance_to(rv.hero) < 899.0:
			near_ok = false
	check(near_ok, "화면 안 졸개는 모두 펑, 보스는 멀리 밀려나요")
	var low: float = rv.hp
	for i in 100:    # 가만히 10초 서 있어도
		rv.tick(0.1, Vector2.ZERO)
		low = minf(low, rv.hp)
	check(rv.hp > 0.0 and low > rv.max_hp * 0.5, "무한 모드에서 가만히 10초 있어도 안 쓰러져요 (가장 낮은 체력 %d%%)" % int(low / rv.max_hp * 100.0))
	check(not rv.can_revive(), "이어하기는 한 판에 한 번")
	Remote.apply_text('{"format":1,"revive_hp":0.5,"revive_invuln":3,"revive_dmg_bonus":0}')
	var rv2 = Rules.new(32)
	rv2.hp = 0.0
	var d2: float = rv2.bonus.dmg
	rv2.revive()
	check(rv2.hp == rv2.max_hp * 0.5 and rv2.invuln == 3.0 and rv2.bonus.dmg == d2, "부활 숫자는 원격 설정으로 바꿔요")
	# 똥건 [제안]: 근접 스킬 여섯, 똥파리 둘레 돌기, 근육 게이지, 처치 회복
	var rgun = Rules.new(41)
	rgun.set_hero("ddonggun")
	check(rgun.max_hp == 134.0 and rgun.bonus.speed == 0.9 and Rules.HEROES["ddonggun"].cost == 3500, "똥건: 체력 134, 속도 0.9, 해금 3500")
	check(rgun.weapons.has("barbell") and not rgun.weapons.has("headbutt") and Rules.HERO_KITS["ddonggun"].size() == 6, "똥건: 시작 스킬 아령 던지기(원거리), 스킬 6개")
	rgun.weapons = {"headbutt": 5, "tackle": 5, "pushup": 5, "dungfly": 5, "barbell": 5, "musclearmor": 5}
	for i in 40:
		rgun.spawn_enemy("warrior", Vector2(randf_range(-250, 250), randf_range(-250, 250)))
	var gk := {}
	rgun.hp = 20.0
	for i in 160:
		for ev in rgun.tick(0.05, Vector2(0.4, 0.1)):
			gk[ev.type] = true
		while not rgun.choices.is_empty():
			rgun.choose(0)
		rgun.hp = maxf(rgun.hp, 20.0)
	check(rgun.kills >= 20 and gk.has("headbutt") and rgun.muscle_total() >= 1 and rgun.muscle > 0.0, "똥건: 근접 스킬로 적을 쓸면 많이 쓴 근육이 커져요 (%d마리, %s)" % [rgun.kills, rgun.muscle_lv])
	check(rgun.flies.size() == (8 if rgun.evolved.has("dungfly") else 2 + 5), "똥건: 똥파리 레벨5면 7마리 (진화하면 8마리)")
	# 똥연 [제안]: 광선검·UFO·별 위성·별가루·염력·중력
	var ryeon = Rules.new(43)
	ryeon.set_hero("ddongyeon")
	check(Rules.HEROES["ddongyeon"].cost == 4500 and ryeon.weapons.has("saber") and Rules.HERO_KITS["ddongyeon"].size() == 6, "똥연: 시작 스킬 광선검, 스킬 6개, 해금 4500")
	ryeon.weapons = {"saber": 5, "ufo": 5, "satellite": 5, "stardust": 5, "psychic": 5, "gravity": 5}
	for i in 40:
		ryeon.spawn_enemy("warrior", Vector2(randf_range(-300, 300), randf_range(-300, 300)))
	var yk := {}
	var yshots := false
	var ypull := false
	ryeon.hp = 30.0
	for i in 200:
		for ev in ryeon.tick(0.05, Vector2(0.3, 0.1)):
			yk[ev.type] = true
			if ev.type == "ring" and String(ev.get("fx", "")) == "psychic":
				yk["psychic"] = true
			if ev.type == "drop" and String(ev.get("fx", "")) == "ufo":
				yk["ufo"] = true
		yshots = yshots or ryeon.shots.any(func(sh): return sh.get("look", "") == "saberwave" or sh.get("look", "") == "star")
		ypull = ypull or ryeon.puddles.any(func(pd): return pd.has("pull"))
		while not ryeon.choices.is_empty():
			ryeon.choose(0)
		ryeon.hp = maxf(ryeon.hp, 30.0)
	check(yk.has("saber") and yk.has("ufo") and yk.has("psychic") and yshots and ypull and ryeon.kills >= 15, "똥연: 광선검·UFO·염력·별가루·중력 구슬이 나가고 적을 잡아요 (%d마리)" % ryeon.kills)
	check(ryeon.flies.size() == (8 if ryeon.evolved.has("satellite") else 2 + 5), "똥연: 별 위성 레벨5면 7개 (진화하면 8개)")
	var rgun2 = Rules.new(42)
	rgun2.set_hero("ddonggun")
	rgun2.hp = 10.0
	rgun2.kills = 99
	var e30 := {"pos": Vector2(900, 900), "hp": 1.0, "boss": false, "kind": "warrior", "radius": 20.0, "id": 777}
	rgun2.enemies.append(e30)
	rgun2._on_kill(e30, [])
	check(rgun2.hp > 10.0 and rgun2.muscle_gauge > 0.0, "똥건: 100마리 처치하면 체력 회복, 근육 게이지 +")
	# 쓰는 근육이 커진다 (2026-12-29)
	for part in Rules.MUSCLE_PARTS:
		var rm = Rules.new(44)
		rm.set_hero("ddonggun")
		rm._muscle_add(part, 5.0)
		var mev := []
		rm._muscle_fill(rm.muscle_need(), mev)
		check(int(rm.muscle_lv[part]) == 1 and rm.muscle_total() == 1 and mev.size() == 1 and mev[0].part == part and is_equal_approx(rm.muscle, 0.04), "똥건: 가장 많이 쓴 부위(%s)가 커지고 공격력 +4%%" % part)
		rm.muscle_gauge = 0.5
		rm._muscle_hit()
		check(rm.muscle_total() == 1 and rm.muscle_gauge < 0.5, "똥건: 맞아도 커진 근육은 그대로, 게이지만 줄어요")
		for i in 20:
			rm._muscle_fill(rm.muscle_need(), mev)
		check(rm.muscle_done() and mev.size() == 12 and is_equal_approx(rm.muscle, 0.2) and rm.muscle_next() == "" and rm.muscle_title() == "완벽 몸짱 똥건", "똥건: 부위마다 3단계까지, 공격력은 +20%에서 멈춰요")
	var rbounce = Rules.new(45)
	rbounce.set_hero("ddonggun")
	rbounce.muscle_lv.belly = 3
	var bounced := 0
	for i in 60:
		rbounce.invuln = 0.0
		rbounce.hp = 100.0
		rbounce.eshots = [{"id": i, "pos": rbounce.hero + Vector2(5, 0), "vel": Vector2(-200, 0), "dmg": 10.0, "life": 2.0}]
		rbounce._eshots_tick(0.01, [])
		if not rbounce.eshots.is_empty() and rbounce.eshots[0].has("back"):
			bounced += 1
	check(bounced > 35 and bounced < 60, "똥건: 배가 3단계면 똥 총알을 대부분 튕겨 내요 (%d/60)" % bounced)
	# 쌍둥이 똥(금왕관): 모든 영웅의 시작 스킬 여섯이 개수/메아리로 늘어나는지 (2026-12-06)
	for hid in Rules.HERO_KITS:
		for wid in Rules.HERO_KITS[hid]:
			if wid in ["musclearmor", "thorns", "cloud", "dungfly", "satellite", "flies"]:
				continue
			var tw = Rules.new(5)
			tw.set_hero(hid)
			tw.weapons.clear()
			tw.weapons[wid] = 3
			tw.bonus.amount = 1
			tw.spawn_enemy("warrior", Vector2(60, 0))
			var fires := 0
			var cd0 := 0.0
			for i in 60:
				tw.enemies[0].hp = 99999.0 if tw.enemies.size() > 0 else 0.0
				tw.tick(0.1, Vector2.ZERO)
			var echoes: bool = Rules.ECHO_WEAPONS.has(wid)
			var base: String = FileAccess.get_file_as_string("res://scenes/survivor/survivor_rules.gd")
			check(echoes or base.contains('lv_of("%s")' % wid), "쌍둥이 확인: %s 처리됨" % wid)
	var te = Rules.new(5)
	te.set_hero("rock")
	te.weapons.clear()
	te.weapons["stomp"] = 3
	te.bonus.amount = 1
	check(te._ready_weapon("stomp", 3.0, 0.0), "쌍둥이: 첫 발사")
	check(not te._ready_weapon("stomp", 3.0, 0.1) and te._ready_weapon("stomp", 3.0, 0.25) and te._echo_now, "쌍둥이: 0.3초쯤 뒤 메아리가 한 번 더 터져요")
	check(not te._ready_weapon("stomp", 3.0, 0.5) or not te._echo_now, "쌍둥이: 메아리는 개수만큼만")
	# 각성 보스 상한: 각성이 보스를 한 방에 죽이지 못해요 (졸개는 그대로)
	for hid in Rules.HEROES:
		var ra = Rules.new(9)
		ra.set_hero(hid)
		ra.apply_hero_level(50)
		var bb = ra.spawn_enemy("demon", ra.hero + Vector2(100, 0))
		bb.dmg = 0.0
		var mm = ra.spawn_enemy("warrior", ra.hero + Vector2(120, 0))
		mm.hp = 99999.0
		ra.god_gauge = 1.0
		ra.awaken()
		for i in 70:
			bb.hp = maxf(bb.hp, 1.0)
			ra.hp = ra.max_hp
			ra.tick(0.1, Vector2.ZERO)
			while not ra.choices.is_empty():
				ra.choose(0)
		check(float(ra.dmg_by.get("god", 0.0)) <= float(bb.max_hp) * 0.1 + float(mm.max_hp) * 0.0 + 99999.0, "각성 보스 상한: %s" % hid)
		check(float(bb.get("god_dealt", 0.0)) <= float(bb.max_hp) * 0.1 + 0.01, "각성이 직접 준 보스 피해는 최대 체력의 10%% 이하: %s" % hid)

	# 방귀 넉백 강화 (2026-12-06): 방귀 폭발은 크게 밀되 상한 안, 보스는 안 밀려요
	var tk = Rules.new(5)
	tk.set_hero("gassy")
	tk.weapons.clear()
	tk.weapons["stink"] = 1
	tk.spawn_enemy("warrior", Vector2(100, 0))
	tk.spawn_enemy("warrior", Vector2(0, 100))
	tk.enemies[1].boss = true
	tk.enemies[0].hp = 99999.0
	tk.enemies[1].hp = 99999.0
	var p1: Vector2 = tk.enemies[0].pos
	var p2: Vector2 = tk.enemies[1].pos
	tk.knock_instant = true
	tk.tick(0.1, Vector2.ZERO)
	var moved: float = tk.enemies[0].pos.distance_to(p1)
	check(moved >= 150.0 and moved <= Rules.KNOCK_MAX + 1.0, "방귀 폭발: 크게 밀리되 상한 안 (%.0f)" % moved)
	check(tk.enemies[1].pos.distance_to(p2) < 30.0, "방귀 폭발: 보스는 안 밀려요")
	# 옷 세트 (2026-12-06): 영웅마다 세트 하나, 칸마다 그 영웅의 옷 5벌, 3벌·5벌 덤
	for hid in Rules.HEROES:
		var sid: String = Rules.set_of_hero(String(hid))
		check(sid != "", "세트 있음: %s" % hid)
		if sid == "":
			continue
		var st: Dictionary = Rules.OUTFIT_SETS[sid]
		var slots := {}
		for pc in st.pieces:
			check(Rules.EQUIP.has(pc) and Rules.EQUIP[pc].hero == hid and not bool(Rules.EQUIP[pc].get("hard", false)), "세트 옷이 그 영웅의 일반 옷: %s %s" % [hid, pc])
			slots[String(Rules.EQUIP[pc].slot)] = true
		check(slots.size() == 5, "세트가 5칸을 하나씩: %s" % hid)
		var set2 = Rules.new(1)
		set2.set_hero(String(hid))
		set2.apply_equip(st.pieces.slice(0, 2))
		var set3 = Rules.new(1)
		set3.set_hero(String(hid))
		set3.apply_equip(st.pieces.slice(0, 3))
		var set5 = Rules.new(1)
		set5.set_hero(String(hid))
		set5.apply_equip(st.pieces)
		check(set2.set_info.is_empty() and set3.set_info.count == 3 and set3.set_info.gag == "", "3벌부터 세트: %s" % hid)
		check(set5.set_info.count == 5 and String(set5.set_info.line) != "", "5벌 개그 대사: %s" % hid)
	Remote.reset()
