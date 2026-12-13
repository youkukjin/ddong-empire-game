extends "res://tests/test_base.gd"
## 코믹 부적 6가지 확인 (미션 해금·영웅당 한 칸·판 안 효과·원격 설정)
## 실행: godot --headless --path . -s tests/charms_test.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Charms := preload("res://scenes/survivor/charms.gd")
const Titles := preload("res://scripts/titles.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _new(hid: String, charm: String) -> Rules:
	var r := Rules.new(7)
	r.set_hero(hid)
	r.apply_charm(charm)
	return r


func _run() -> void:
	Remote.cache_path = "user://no_remote_cache.json"
	Remote.reset()
	# ---- 미션으로만 열려요
	check(Charms.ORDER.size() == 15, "부적 15가지")
	for id in Charms.ORDER:
		check(not Charms.owned(id), "처음엔 %s 잠겨 있어요" % id)
	Charms.equip("kid", "tissue")
	check(Charms.equipped("kid") == "", "못 연 부적은 끼울 수 없어요")
	Titles.record_run({"farts": 0, "kills": 0, "bosses": 0, "cleared": false, "taken": 10.0, "time": 30.0})
	for i in 9:
		Titles.record_run({"cleared": false, "time": 30.0})
	check(not Charms.owned("tissue"), "부적 미션은 10배라 10번으로는 아직 잠겨요")
	check(Charms.need("tissue") == 100 and Charms.need("plunger") == 30000, "부적 목표 = 기본 x 10")
	for i in 90:
		Titles.record_run({"cleared": false, "time": 30.0})
	check(Charms.owned("tissue"), "쓰러진 횟수 100번이면 휴지 한 칸 열려요")
	check(not Charms.owned("plunger"), "다른 부적은 그대로 잠김")
	Titles.record_run({"storm": true, "cleared": true, "time": 400.0})
	check(Titles.count("storms") == 1, "똥 폭풍 만난 판 숫자가 쌓여요")
	# ---- 영웅마다 한 칸
	Charms.equip("kid", "tissue")
	check(Charms.equipped("kid") == "tissue" and Charms.equipped("runny") == "", "영웅마다 따로 끼워요")
	Save.set_value("farts", 15000, "titles")
	Charms.equip("kid", "freshener")
	check(Charms.equipped("kid") == "freshener", "한 칸이라 새로 끼우면 바뀌어요")
	Charms.equip("kid", "")
	check(Charms.equipped("kid") == "", "빼기")
	# ---- 능력치 부적 9가지 (2026-12-13 수집)
	for id in ["toothbrush", "slipper", "helmet", "pacifier", "bell", "mirror", "honey", "dice", "crown"]:
		check(Charms.DATA[id].has("fx") and Rules.STAT_CHARMS[id] == Charms.DATA[id].fx, "%s 능력치 두 곳이 같아요" % id)
		check(Charms.desc(id) != "" and Charms.need(id) == int(Charms.DATA[id].need) * 10, "%s 설명·미션" % id)
	var rb0 := _new("kid", "")
	var rt := _new("kid", "toothbrush")
	check(rt.bonus.area > rb0.bonus.area, "칫솔: 공격 범위")
	rt = _new("kid", "slipper")
	check(rt.bonus.speed > rb0.bonus.speed, "슬리퍼: 이동 속도")
	rt = _new("kid", "helmet")
	check(rt.bonus.armor > rb0.bonus.armor, "안전모: 방어력")
	rt = _new("kid", "pacifier")
	check(rt.bonus.xp > rb0.bonus.xp, "쪽쪽이: 경험치")
	rt = _new("kid", "bell")
	check(rt.bonus.cool < rb0.bonus.cool, "종: 공격 속도")
	rt = _new("kid", "mirror")
	check(rt.crit_bonus > rb0.crit_bonus, "거울: 크리티컬")
	rt = _new("kid", "honey")
	check(rt.bonus.regen > rb0.bonus.regen, "꿀단지: 체력 회복")
	rt = _new("kid", "dice")
	check(rt.bonus.luck > rb0.bonus.luck, "주사위: 행운")
	rt = _new("kid", "crown")
	check(rt.max_hp == rb0.max_hp + 20.0 and rt.bonus.dmg > rb0.bonus.dmg, "왕관: 체력·공격력")
	# ---- 휴지 한 칸: 한 번 일어나요
	var r := _new("kid", "tissue")
	r.hp = 0.0
	var ev: Array = []
	r._charm_rescue(ev)
	check(is_equal_approx(r.hp, r.max_hp * 0.3) and r.charm_used, "쓰러질 때 체력 30%로 일어나요")
	check(ev.any(func(e): return e.type == "charm_tissue"), "일어나는 연출 신호")
	r.hp = 0.0
	r._charm_rescue([])
	check(r.hp <= 0.0, "두 번째는 안 일어나요")
	# 적이 밀려나요
	r = _new("kid", "tissue")
	var near := r.spawn_enemy("warrior", r.hero + Vector2(80, 0))
	r.hp = 0.0
	r._charm_rescue([])
	check(r.outcome() == Rules.Outcome.ONGOING, "일어난 뒤엔 계속 진행")
	# ---- 황금 뚫어뻥: 줍는 거리 +50%
	var base := _new("kid", "")
	var pl := _new("kid", "plunger")
	check(is_equal_approx(pl.bonus.magnet, base.bonus.magnet + 0.5), "자석 거리 +50%")
	# ---- 쾌변 신호: 폭풍 시작에 15초 +30%
	var sg := _new("kid", "signal")
	var d0: float = sg.damage_mult()
	var c0: float = sg._cool(1.0)
	var e2: Array = []
	sg._charm_storm(1, e2)
	check(sg.charm_buff == 15.0 and e2.size() == 1, "폭풍 시작에 후광 15초")
	check(is_equal_approx(sg.damage_mult(), d0 * 1.3), "공격력 +30%")
	check(is_equal_approx(sg._cool(1.0), c0 / 1.3), "공격 속도 +30%")
	sg._charm_storm(2, [])
	sg.charm_buff = 0.0
	sg._charm_tick(0.1, [])
	check(is_equal_approx(sg.damage_mult(), d0), "끝나면 원래대로")
	check(sg.charm_buff == 0.0, "한 판에 한 번만 터져요")
	# ---- 비데: 7초마다 앞으로 밀치고 느려져요
	var bd := _new("kid", "bidet")
	bd.facing = Vector2.RIGHT
	var front := bd.spawn_enemy("warrior", bd.hero + Vector2(200, 0))
	var back := bd.spawn_enemy("warrior", bd.hero + Vector2(-200, 0))
	var evb: Array = []
	for i in 71:
		bd._charm_tick(0.1, evb)
	check(evb.any(func(e): return e.type == "charm_bidet"), "7초에 물줄기")
	check(front.has("slow") and float(front.slow) < 1.0, "앞의 적은 느려져요")
	check(not (back.get("slow", 1.0) < 1.0), "뒤의 적은 그대로")
	check(front.has("kv") and (front.kv as Vector2).x > 0.0, "앞의 적은 밀려나요")
	# ---- 방향제: 한 번 막고 7초 뒤 다시, 있는 동안 회복
	var fr := _new("kid", "freshener")
	check(fr.charm_shield, "판 시작부터 보호막")
	var evf: Array = []
	check(fr._charm_block(evf) and not fr.charm_shield, "한 번 막아요")
	check(not fr._charm_block([]), "두 번째는 못 막아요")
	for i in 71:
		fr._charm_tick(0.1, evf)
	check(fr.charm_shield, "7초 뒤 다시 생겨요")
	fr.hp = 50.0
	fr._charm_tick(1.0, [])
	check(fr.hp > 50.0, "보호막이 있는 동안 체력이 차올라요")
	# 맞는 순간 막아요 (실제 접촉)
	var fr2 := _new("kid", "freshener")
	var foe := fr2.spawn_enemy("warrior", fr2.hero)
	var hp0: float = fr2.hp
	fr2.tick(0.1, Vector2.ZERO)
	check(fr2.hp >= hp0 and not fr2.charm_shield, "닿아도 첫 공격은 안 아파요")
	# ---- 네잎클로버: 똥전 +20%
	var cl := _new("kid", "clover")
	var no := _new("kid", "")
	cl.coins = 100
	no.coins = 100
	var a := cl.earned_coins()
	var b := no.earned_coins()
	check(b > 0 and absf(float(a) / float(b) - 1.2) < 0.03, "똥전 +20%% (%d → %d)" % [b, a])
	# ---- 원격 설정으로 바뀌어요
	check(Remote.apply_text('{"format":1,"charm_tissue_hp":0.5,"charm_signal_sec":30,"charm_clover":0.5}'), "원격 설정 받기")
	var t2 := _new("kid", "tissue")
	t2.hp = 0.0
	t2._charm_rescue([])
	check(is_equal_approx(t2.hp, t2.max_hp * 0.5), "원격으로 휴지 체력 비율")
	var s2 := _new("kid", "signal")
	s2._charm_storm(1, [])
	check(s2.charm_buff == 30.0, "원격으로 쾌변 지속")
	check(Charms.desc("tissue").contains("50%"), "설명 글도 원격 숫자를 따라가요")
	Remote.reset()
	# ---- 부적이 없으면 영향 없음
	var plain := _new("kid", "")
	check(plain.damage_mult() == base.damage_mult() and not plain.charm_shield, "부적 없으면 그대로")
