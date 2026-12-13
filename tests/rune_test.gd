extends "res://tests/test_base.gd"
## 룬 시스템 확인 (확률·무대별 전설 확률·합치기·끼우기·전투 효과·떨어뜨리기·화면)
## 실행: godot --headless --path . -s tests/rune_test.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote.cache_path = "user://no_remote_cache.json"
	Remote.reset()

	# ---- 확률은 원격 설정에서. 전설은 무대마다 조금씩 올라요 (70판 보장은 없어요)
	var p := Runes.odds()
	check(p == [0.30, 0.12, 0.06, 0.04, 0.01], "기본 확률 30·12·6·4%%, 전설은 무대 1에서 1%%")
	var legs: Array = []
	for i in Rules.STAGES.size():
		legs.append(Runes.pct_text(Runes.legend_odds(i)))
	print("  무대별 전설 확률: ", legs)
	check(legs == ["1%", "1.5%", "2%", "2.5%", "3%", "3.5%", "4%", "4%", "4%", "4%"], "전설 확률이 무대마다 0.5%%씩 오르되 영웅 4%%를 못 넘어요")
	var cap_ok := true
	for i in 10:
		if Runes.legend_odds(i) > Remote.num("rune_p_epic") + 0.000001:
			cap_ok = false
	check(cap_ok, "전설 확률은 어느 무대에서도 영웅 확률 이하")
	check(is_equal_approx(float(Runes.odds(6)[4]), 0.04) and is_equal_approx(float(Runes.odds(6)[0]), 0.30), "odds(무대)는 전설만 무대에 맞춰요")
	check(Runes.pct_text(0.02) == "2%" and Runes.pct_text(0.125) == "12.5%", "확률 글자")
	var cfg := '{"format":1,"rune_p_epic":0.10,"rune_p_legend":0.05,"rune_p_legend_step":0.01,"switches":{"runes":true}}'
	check(Remote.apply_text(cfg) and is_equal_approx(Runes.odds()[4], 0.05) and is_equal_approx(Runes.legend_odds(3), 0.08), "원격 설정으로 전설 시작 확률과 무대마다 오르는 양을 바꿔요")
	check(is_equal_approx(Runes.legend_odds(9), 0.10), "원격 값을 올려도 전설은 영웅 확률(10%)까지만")
	Remote.reset()

	# ---- 1,000판 흉내: 보장 없이 확률대로만
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var kit: Array = Rules.kit_of("kid")
	var legends := [0, 0]
	var counts := [0, 0, 0, 0, 0]
	var too_many := false
	var legend_not_demon := false
	for st in [0, 6]:
		for i in 1000:
			var plan := Runes.plan_run(rng, kit, st)
			if plan.size() > 3 or plan.filter(func(r): return Runes.grade_of(r.rid) == Runes.LEGEND).size() > 1:
				too_many = true
			for r in plan:
				counts[Runes.grade_of(r.rid)] += 1
				if Runes.grade_of(r.rid) == Runes.LEGEND:
					legends[0 if st == 0 else 1] += 1
					legend_not_demon = legend_not_demon or r.carrier != "demon"
	print("  2000판: 등급별 ", counts, ", 전설 무대1 ", legends[0], "개 / 무대7 ", legends[1], "개")
	check(not too_many, "한 판에 많아야 3개, 전설은 1개")
	check(not legend_not_demon, "전설은 똥 대마왕이 들고 있어요")
	check(legends[0] >= 3 and legends[0] <= 20, "무대 1 전설은 100판에 1개쯤 (1000판에 %d개)" % legends[0])
	check(legends[1] >= 25 and legends[1] <= 60, "무대 7 전설은 25판에 1개쯤 (1000판에 %d개)" % legends[1])
	check(legends[1] > legends[0], "높은 무대일수록 전설이 잘 나와요")
	check(counts[0] > counts[1] and counts[1] > counts[2] and counts[2] > counts[3], "낮은 등급일수록 많이 나와요")
	# ---- 어려움 전용 룬 (2026-12-06): 희귀·영웅만, 어려움에서만, 아주 드물게
	var nh := 0
	var hh := 0
	var hcount := {2: 0, 3: 0}
	var over := false
	for i in 4000:
		for r in Runes.plan_run(rng, kit, 0, 1.0, false):
			nh += 1 if Runes.is_hard(r.rid) else 0
		var hp := Runes.plan_run(rng, kit, 0, 1.0, true)
		if hp.size() > 3:
			over = true
		for r in hp:
			if Runes.is_hard(r.rid):
				hh += 1
				hcount[Runes.grade_of(r.rid)] += 1
	print("  4000판 어려움 전용 룬: 일반난이도 ", nh, "개, 어려움 ", hh, "개 ", hcount)
	check(nh == 0, "일반 난이도에서는 어려움 전용 룬이 안 나와요")
	check(hh > 0 and hcount[2] > hcount[3] and float(hh) / 4000.0 < Remote.num("rune_p_rare"), "어려움 전용 룬은 일반 희귀 룬보다 훨씬 드물어요")
	check(not over, "어려움에서도 한 판 3개를 안 넘어요")
	check(Runes.is_hard("split:3!") and Runes.grade_of("split:3!") == 3 and Runes.kind_of("split:3!") == "split" and Runes.name_of("split:3!") == "지옥 갈래 룬" and not Runes.can_merge("split:3!"), "어려움 룬 이름·등급·합치기 불가")
	check(float(Runes.fx_of("split:3!").split) == float(Runes.scaled("split", 6)) and float(Runes.fx_of("split:2!").split) > float(Runes.fx_of("split:2").split), "어려움 룬은 같은 등급 일반 룬보다 세요")
	Save.set_value("rune_split_3h", 2, "survivor")
	check(Runes.count("split:3!") == 2 and Runes.owned()[0][0] == "split:3!", "어려움 룬도 주머니에 저장돼요")
	Save.set_value("rune_split_3h", 0, "survivor")
	check(not Remote.NUMBERS.has("rune_pity"), "70판 전설 보장 설정은 없어졌어요")

	# ---- 합치기
	DirAccess.remove_absolute(Save.path)
	Runes.add("split:0", 3)
	check(Runes.merge("split:0") and Runes.count("split:0") == 0 and Runes.count("split:1") == 1, "같은 룬 3개 → 한 등급 위 1개")
	Runes.add("echo:3", 3)
	check(not Runes.merge("echo:3"), "영웅은 더 합치지 못해요 (전설은 합쳐서 못 만들어요)")
	check(not Runes.merge("split:1"), "3개가 안 되면 못 합쳐요")

	# ---- 끼우기
	Runes.add("pierce:2", 2)
	Runes.add("L:plane:0", 1)
	Runes.add("L:candy:1", 1)
	check(Runes.slots("kid", "plane") == 0, "룬 칸은 Lv10 전엔 0개")
	check(Runes.block_reason("kid", "plane", 0, "pierce:2") != "", "첫째 칸은 Lv10 전엔 잠겨 있어요")
	Save.set_value("sk_kid_plane", 10, "survivor")
	check(Runes.slots("kid", "plane") == 1, "스킬 강화 Lv10이면 칸 1개")
	Save.set_value("sk_kid_plane", 20, "survivor")
	check(Runes.slots("kid", "plane") == 1, "Lv20이면 칸 1개 (칸은 Lv10·30·50)")
	Save.set_value("sk_kid_plane", 30, "survivor")
	check(Runes.slots("kid", "plane") == 2, "Lv30이면 칸 2개")
	Save.set_value("sk_kid_plane", 50, "survivor")
	check(Runes.slots("kid", "plane") == 3, "Lv50이면 칸 3개")
	Save.set_value("sk_kid_plane", 5, "survivor")
	Save.set_value("sk_rune_kid_plane_0", "split:0", "survivor")
	check(Runes.is_open("kid", "plane", 0), "옛 저장에 끼운 룬 칸은 Lv가 낮아도 열려 있어요")
	Save.set_value("sk_rune_kid_plane_0", "", "survivor")
	Save.set_value("sk_kid_plane", 30, "survivor")
	check(Runes.equip("kid", "plane", 0, "pierce:2") and Runes.count("pierce:2") == 1, "끼우면 주머니에서 빠져요")
	check(not Runes.equip("kid", "plane", 1, "pierce:2"), "같은 룬을 한 스킬에 두 개는 못 끼워요")
	check(not Runes.equip("kid", "marbles", 0, "L:plane:0"), "전설 룬은 그 스킬에만")
	check(Runes.equip("kid", "plane", 1, "L:plane:0"), "전설 룬은 그 스킬 칸에 끼워요")
	check(not Runes.equip("kid", "candy", 0, "L:candy:1"), "전설 룬은 한 캐릭터에 하나만")
	Runes.unequip("kid", "plane", 0)
	check(Runes.count("pierce:2") == 2 and Runes.equipped("kid", "plane", 0) == "", "빼면 주머니로 돌아와요")
	var fx := Runes.fx_for_hero("kid")
	check(fx.has("plane") and float(fx.plane.dmg) >= 0.3 * Remote.num("rune_power_mult") - 0.001, "판에서 쓰는 효과에 전설 룬이 들어가요")
	check(Runes.power_pct("kid", "plane") == 50, "끼운 전설 룬이 전투력 +50%%")
	for rid in ["split:0", "pierce:3", "sticky:1", "echo:2", "giant:3", "chain:0", "magnet:2", "frost:3", "L:meteor:2"]:
		check(Runes.desc_of(rid) != "" and not Runes.fx_of(rid).is_empty(), "%s: %s" % [Runes.name_of(rid), Runes.desc_of(rid)])
	var all_legend := 0
	for s in Runes.LEGENDS:
		for k in 3:
			if not Runes.fx_of("L:%s:%d" % [s, k]).is_empty():
				all_legend += 1
	check(all_legend == Runes.LEGENDS.size() * 3, "전설 룬 %d가지 모두 효과가 있어요" % all_legend)
	var kits_ok := true
	for h in Rules.HERO_KITS:
		for s in Rules.HERO_KITS[h]:
			if not Runes.LEGENDS.has(s):
				kits_ok = false
	check(kits_ok, "모든 캐릭터 스킬에 전설 룬이 3가지씩")

	# ---- 전투 효과
	check(_shots_with({}) * 3 == _shots_with({"plane": {"split": 3.0}}), "갈래 룬: 종이비행기가 세 갈래로 날아가요")
	check(_pierce_with({"plane": {"pierce": 2.0}}) == _pierce_with({}) + 2, "관통 룬: 더 뚫어요")
	check(_event_with({"rope": {"echo": 0.5}}, "rope", "echo"), "메아리 룬: 조금 뒤 한 번 더 때려요")
	check(_event_with({"rope": {"chain": 3.0}}, "rope", "zap"), "연쇄 룬: 번개처럼 튀어요")
	check(_event_with({"rope": {"magnet": 60.0}}, "rope", "pull"), "자석 룬: 적을 끌어당겨요")
	check(_ring_with({"rope": {"giant": 1.6}}) > _ring_with({}) * 1.5, "거대 룬: 공격이 커져요")
	check(_slowed_with({"rope": {"slow": 0.5, "slow_t": 3.0}}), "끈적 룬: 맞은 적이 느려져요")
	check(_split_bolts({"rope": {"split": 3.0}}), "갈래 룬: 날아가지 않는 스킬은 맞은 곳에서 갈라져 날아가요")

	# ---- 떨어뜨리기와 줍기
	var r = Rules.new(5)
	r.set_hero("kid")
	r.rune_plan = [{"rid": "giant:1", "carrier": "enemy", "at_kills": 1, "done": false}, {"rid": "L:plane:2", "carrier": "demon", "at_kills": 0, "done": false}]
	var e = r.spawn_enemy("warrior", Vector2(250, 0))
	e.hp = 0.0
	r.tick(0.05, Vector2.ZERO)
	check(r.items.any(func(it): return it.kind == "rune" and it.rid == "giant:1"), "룬을 들고 있던 적이 쓰러지면 룬이 떨어져요")
	check(not r.items.any(func(it): return it.kind == "rune" and it.rid == "L:plane:2"), "전설은 대마왕만 떨어뜨려요")
	var picked := false
	for i in 40:
		for ev in r.tick(0.05, Vector2.ZERO):
			if ev.type == "rune":
				picked = true
	check(picked and r.runes_got == ["giant:1"], "가까이 가면 룬이 날아와 주워져요")

	# ---- 화면
	DirAccess.remove_absolute(Save.path)
	Runes.cheat_fill("kid")
	Save.set_value("coins", 99999, "survivor")
	Save.set_value("sk_kid_plane", 10, "survivor")    # 첫째 룬 칸은 Lv10에 열려요
	var sel = await open_scene("res://scenes/survivor/hero_select.tscn")
	sel._open_skills("kid")
	await frames(2)
	var box: Node = sel._panel.get_child(1)
	check(box.get_node_or_null("Rune_plane_0") != null, "스킬 강화 창에 룬 칸이 있어요")
	sel._open_rune_slot("plane", 0)
	await frames(2)
	var pick: Node = sel.get_node_or_null("RuneUI_pick")
	check(pick != null, "룬 칸을 누르면 끼울 룬이 나와요")
	var eq: Button = pick.find_child("Equip_split_3", true, false)
	eq.pressed.emit()
	await frames(2)
	check(Runes.equipped("kid", "plane", 0) == "split:3" and (box.get_node("Rune_plane_0") as Button).text == "갈래", "끼우면 칸에 룬 이름이 보여요")
	sel._open_skills("kid")
	(sel._panel.get_child(1).find_child("Btn_룬확률", true, false) as Button).pressed.emit()
	await frames(2)
	var odds: Node = sel.get_node_or_null("RuneUI_odds")
	check(odds != null and (odds.find_child("Odds_4", true, false).find_child("Pct", true, false) as Label).text == "1~4%", "룬 확률 창에 전설 1~4%%가 보여요")
	check(odds.find_child("Pity", true, false) == null, "전설 기운(70판 보장) 칸은 없어요")
	var l7: Label = odds.find_child("Legend_6", true, false)
	check(l7 != null and l7.text.ends_with("4%"), "무대마다 전설 확률이 보여요 (무대 7: 4%%)")
	# 설명 상자까지 스크롤 없이 창 안에 다 보여요
	var info_box: Control = odds.find_child("Info", true, false)
	var scroll: ScrollContainer = odds.find_child("Info", true, false).get_parent().get_parent()
	await frames(2)
	check(info_box.get_global_rect().end.y <= scroll.get_global_rect().end.y + 1.0, "룬 확률 창 설명글이 잘리지 않아요 (%d / %d)" % [info_box.get_global_rect().end.y, scroll.get_global_rect().end.y])
	var it: Label = odds.find_child("InfoText", true, false)
	var need := it.get_line_count() * it.get_line_height() + 4
	check(need <= it.size.y and it.get_global_rect().end.y <= info_box.get_global_rect().end.y + 1.0, "설명글 줄이 상자 밖으로 넘치지 않아요 (%d줄, %d / %d)" % [it.get_line_count(), need, it.size.y])

	# ---- 2026-12-01 쌩쌩이 바나나 → 파리 떼: 강화 Lv·끼운 룬·바나나 전설 룬이 파리 떼로 한 번 옮겨져요
	check(Rules.HERO_KITS.runny.has("flies") and not Rules.HERO_KITS.runny.has("banana") and Runes.LEGENDS.has("flies"), "쌩쌩이 스킬에 바나나 대신 파리 떼")
	Save.set_value("mig_banana_flies", 0, "survivor")
	Save.set_value("sk_runny_banana", 11, "survivor")
	Save.set_value("sk_runny_flies", 0, "survivor")
	Save.set_value("sk_rune_runny_banana_0", "L:banana:1", "survivor")
	Save.set_value("sk_rune_runny_banana_1", "", "survivor")
	Save.set_value("sk_rune_runny_flies_0", "", "survivor")
	Save.set_value("sk_rune_runny_flies_1", "", "survivor")
	Save.set_value("rune_L_banana_2", 2, "survivor")
	Save.set_value("rune_L_flies_2", 0, "survivor")
	Runes.migrate_banana_to_flies()
	check(Save.skill_level("runny", "flies") == 11 and Save.skill_level("runny", "banana") == 0, "바나나 강화 Lv이 파리 떼로 옮겨져요")
	check(Runes.equipped("runny", "flies", 0) == "L:flies:1" and Runes.equipped("runny", "banana", 0) == "", "끼운 바나나 전설 룬은 파리 떼 전설 룬으로")
	check(Runes.count("L:flies:2") == 2 and Runes.count("L:banana:2") == 0, "주머니의 바나나 전설 룬도 파리 떼 것으로")
	Save.set_value("sk_runny_banana", 3, "survivor")
	Runes.migrate_banana_to_flies()
	check(Save.skill_level("runny", "flies") == 11, "옮기기는 한 번만")
	for k in ["sk_runny_banana", "sk_runny_flies", "sk_rune_runny_flies_0", "rune_L_flies_2", "mig_banana_flies"]:
		Save.set_value(k, "" if k.begins_with("sk_rune") else 0, "survivor")
	# 쌩쌩이 파리 떼: 문 피해가 파리 떼로 기록되고 설사가 묻어요
	var rf = Rules.new(12)
	rf.set_hero("runny")
	rf.weapons = {"flies": 3}
	var ef = rf.spawn_enemy("warrior", rf.hero + Vector2(150, 0))
	ef.speed = 0.0
	ef.hp = 9999.0
	for i2 in 40:
		rf.tick(0.05, Vector2.ZERO)
	check(float(rf.dmg_by.get("flies", 0.0)) > 0.0 and ef.has("soaks") and ef.soaks.has("flies"), "파리 떼가 물면 파리 떼 피해로 남고 설사가 묻어요 (%.0f)" % float(rf.dmg_by.get("flies", 0.0)))


func _new(fx: Dictionary, hid := "kid") -> Object:
	var r = Rules.new(9)
	r.set_hero(hid)
	r.weapons = {}
	r.apply_runes(fx)
	return r


func _shots_with(fx: Dictionary) -> int:
	var r = _new(fx)
	r.weapons = {"plane": 1}
	r.spawn_enemy("warrior", Vector2(500, 0))
	r.tick(0.05, Vector2.ZERO)
	return r.shots.size()


func _pierce_with(fx: Dictionary) -> int:
	var r = _new(fx)
	r.weapons = {"plane": 1}
	r.spawn_enemy("warrior", Vector2(500, 0))
	r.tick(0.05, Vector2.ZERO)
	return int(r.shots[0].pierce) if not r.shots.is_empty() else -1


func _event_with(fx: Dictionary, w: String, kind: String) -> bool:
	var r = _new(fx)
	r.weapons = {w: 3}
	for i in 8:
		var e = r.spawn_enemy("warrior", Vector2(60 + i * 20, 30 - i * 8))
		e.hp = 9999.0
	for i in 40:
		for ev in r.tick(0.05, Vector2.ZERO):
			if ev.type == kind:
				return true
	return false


func _ring_with(fx: Dictionary) -> float:
	var r = _new(fx)
	r.weapons = {"rope": 1}
	r.spawn_enemy("warrior", Vector2(100, 0))
	for i in 60:
		for ev in r.tick(0.05, Vector2.ZERO):
			if ev.type == "ring":
				return float(ev.r)
	return 0.0


func _slowed_with(fx: Dictionary) -> bool:
	var r = _new(fx)
	r.weapons = {"rope": 1}
	var e = r.spawn_enemy("warrior", Vector2(100, 0))
	e.hp = 9999.0
	for i in 60:
		r.tick(0.05, Vector2.ZERO)
		if float(e.get("slow", 1.0)) <= 0.55 and float(e.get("slow_until", 0.0)) > r.time + 1.0:
			return true
	return false


func _split_bolts(fx: Dictionary) -> bool:
	var r = _new(fx)
	r.weapons = {"rope": 1}
	for i in 4:
		var e = r.spawn_enemy("warrior", Vector2(100 + i * 60, 0))
		e.hp = 9999.0
	for i in 60:
		for ev in r.tick(0.05, Vector2.ZERO):
			if ev.type == "shot_hit" and ev.src == "rope":
				return true
	return false
