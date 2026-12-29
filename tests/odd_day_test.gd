extends "res://tests/test_base.gd"
## 오늘의 황당 규칙 확인: 요일마다 규칙, 시간 버티면 성공, 도장은 하루 한 번, 도장 보상, 규칙별 효과.
## 실행: godot --headless --path . -s tests/odd_day_test.gd

const OddDay := preload("res://scripts/odd_day.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Skins := preload("res://scripts/skins.gd")


func _run() -> void:
	Remote.cache_path = "user://test_remote_odd.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	var seen := {}
	for wd in 7:
		seen[OddDay.rule_for_weekday(wd)] = true
	check(seen.size() == 7, "요일마다 다른 규칙 7개")
	OddDay.fake_today = "2026-12-29"
	check(not OddDay.done_today() and OddDay.stamps() == 0, "처음엔 도장 0")
	var coins0 := Save.survivor_coins()
	var r := OddDay.clear("rain")
	check(r.first and r.stamps == 1 and Save.survivor_coins() == coins0 + int(Remote.num("odd_coins")), "첫 성공: 도장 1, 똥전")
	r = OddDay.clear("rain")
	check(not r.first and OddDay.stamps() == 1 and OddDay.cleared_times("rain") == 2, "같은 날 또 해도 도장은 한 번")
	for i in range(2, 8):
		OddDay.fake_today = "2027-01-%02d" % i
		r = OddDay.clear("slippery")
	check(OddDay.stamps() == 7 and Skins.owned("c_rainbow"), "도장 7개: 무지개 똥을 받아요")
	check(OddDay.reward_taken(3) and OddDay.reward_taken(7) and not OddDay.reward_taken(14), "받은 도장 보상이 기록돼요")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var drops := 0
	for i in 400:
		var g := Skins.roll("final", [], rng)
		if g == "c_rainbow" or g == "c_clown":
			drops += 1
	check(drops == 0, "도장 보상 똥은 보스에게서 안 나와요")

	# 판 규칙
	var base := Rules.new(1)
	base.set_stage(Rules.ODD_STAGE)
	base.set_hero("kid")
	var base_area: float = base.bonus.area
	for id in OddDay.ORDER:
		var ru := Rules.new(3)
		ru.set_stage(Rules.ODD_STAGE)
		ru.set_hero("kid")
		ru.start_odd(id)
		for i in 600:
			ru.tick(0.1, Vector2(1, 0))
		check(ru.hp > 0.0 or ru.time > 1.0, "%s: 판이 돌아가요" % id)
		check(not ru.enemies.any(func(e): return e.boss), "%s: 보스는 없어요" % id)
	var k := Rules.new(1)
	k.set_stage(Rules.ODD_STAGE)
	k.set_hero("kid")
	k.start_odd("kingfart")
	check(is_equal_approx(k.bonus.area, base_area * 3.0), "왕방귀 날: 범위 3배")
	var sl := Rules.new(1)
	sl.set_stage(Rules.ODD_STAGE)
	sl.set_hero("kid")
	sl.start_odd("slippery")
	sl.hp = 1e9
	sl.max_hp = 1e9
	sl.tick(0.1, Vector2(1, 0))
	var x1: float = sl.hero.x
	sl.tick(0.1, Vector2.ZERO)
	check(sl.hero.x > x1, "미끌미끌 날: 손을 떼도 미끄러져 가요")
	var rn := Rules.new(1)
	rn.set_stage(Rules.ODD_STAGE)
	rn.set_hero("kid")
	rn.start_odd("rain")
	rn.hp = 1e9
	rn.max_hp = 1e9
	for i in 100:
		rn.tick(0.1, Vector2.ZERO)
	check(rn.items.size() >= 3 or rn.time > 9.0, "똥비 날: 아이템이 떨어져요")
	var w := Rules.new(1)
	w.set_stage(Rules.ODD_STAGE)
	w.set_hero("kid")
	w.start_odd("sweep")
	w.hp = 1e9
	w.max_hp = 1e9
	while w.time < OddDay.secs() + 1.0:
		w.tick(0.5, Vector2.ZERO)
		if w.outcome() == Rules.Outcome.WIN:
			break
	check(w.outcome() == Rules.Outcome.WIN, "시간을 버티면 성공")
