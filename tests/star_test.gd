extends "res://tests/test_base.gd"
## 레벨 확장(스킬 50·캐릭터 100)과 초월(스킬 ★1~5, 캐릭터 ★1~3) 자동 확인
## 실행: godot --headless --path . -s tests/star_test.gd

const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")


func _run() -> void:
	Remote.cache_path = "user://test_star.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	check(Rules.SKILL_LV_MAX == 50 and Rules.HERO_LV_MAX == 100, "스킬 최고 50, 캐릭터 최고 100")
	check(Rules.skill_lv_cost(29) == Rules._lv_cost(29) and Rules.skill_lv_cost(30) > Rules._lv_cost(30) * 1.9, "스킬 Lv30부터 비싸져요")
	check(Rules.hero_lv_cost(49) == Rules._lv_cost(49) and Rules.hero_lv_cost(50) > Rules._lv_cost(50) * 2.9, "캐릭터 Lv50부터 비싸져요")
	check(Rules.hero_lv_cost(99) > Rules.hero_lv_cost(51) * 2.0, "갈수록 더 가팔라요")
	for l in [29, 30, 40, 49]:
		print("스킬 Lv%d→%d: %d" % [l, l + 1, Rules.skill_lv_cost(l)])
	for l in [49, 50, 60, 75, 99]:
		print("캐릭터 Lv%d→%d: %d" % [l, l + 1, Rules.hero_lv_cost(l)])
	check(Rules.skill_star_cost(0) == 5000 and Rules.skill_star_cost(4) == 25000, "스킬 초월 ★1 5,000 ~ ★5 25,000")
	check(Rules.hero_star_cost(0) == 30000 and Rules.hero_star_cost(2) == 80000, "캐릭터 초월 3만/5만/8만")
	# 저장
	Save.set_value("coins", 100000, "survivor")
	check(Save.skill_star("kid", "marbles") == 0 and Save.star_up_skill("kid", "marbles", 5000), "스킬 초월 ★1")
	check(Save.skill_star("kid", "marbles") == 1 and Save.survivor_coins() == 95000, "똥전이 빠져요")
	check(Save.star_up_hero("kid", 30000) and Save.hero_star("kid") == 1, "캐릭터 초월 ★1")
	Save.set_value("coins", 100, "survivor")
	check(not Save.star_up_skill("kid", "marbles", 5000), "똥전이 모자라면 안 돼요")
	# 효과
	var base := Rules.skill_power("marbles", 50, 0)
	check(Rules.skill_power("marbles", 50, 5) == int(round(base * 1.2)), "★5 = 전투력 +20%")
	var r := Rules.new()
	r.set_hero("kid")
	var hp0 := r.max_hp
	var dm0 := r.damage_mult()
	r.apply_hero_star(3)
	check(is_equal_approx(r.max_hp, hp0 * 1.09) and is_equal_approx(r.damage_mult(), dm0 * 1.09), "캐릭터 ★3 = 체력·공격 +9%")
	r.apply_skill_levels({"marbles": 0}, {"marbles": 3})
	r._src = "marbles"
	check(r._ar() > Rules.new().bonus.area * 1.1, "스킬 ★3 = 범위 +15%")
