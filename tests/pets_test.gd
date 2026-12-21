extends "res://tests/test_base.gd"
## 펫 확인 (2026-12-19)
const Pets := preload("res://scripts/pets.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const PetModels := preload("res://scripts/view3d/pet_models.gd")


func _run() -> void:
	Save.path = "user://pets_test.cfg"
	DirAccess.remove_absolute(Save.path)
	check(Pets.LIST.size() == 8, "펫 8종")
	var ids := {}
	for p in Pets.LIST:
		ids[p.id] = true
		check(not PetModels.make(String(p.id)).get_children().is_empty(), "3D 모양 있음: " + String(p.id))
		check(Pets.fx_text(p, 1) != "", "효과 글: " + String(p.id))
	check(ids.size() == 8, "id 겹침 없음")
	check(Pets.equipped() == "" and Pets.fx().is_empty(), "처음엔 펫 없음")
	Pets.toggle("fly")
	check(Pets.equipped() == "", "못 가진 펫은 못 껴요")
	# 확률: 등급 55/30/12/3 에 가깝게
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cnt := [0, 0, 0, 0]
	var n := 20000
	for i in n:
		cnt[int(Pets.get_pet(Pets.roll(rng)).grade)] += 1
	var w: Array = Pets.GRADE_W
	for g in 4:
		check(absf(float(cnt[g]) / n * 100.0 - float(w[g])) < 1.5, "등급 %d 확률 %.1f%%" % [g, float(cnt[g]) / n * 100.0])
	check(Pets.odds_lines().size() == 4, "확률 줄 4개 (등급마다)")
	# 얻기
	var r := Pets.grant("fly")
	check(bool(r.new) and r.lv == 1 and Pets.equipped() == "fly", "처음 얻으면 Lv1, 첫 펫은 바로 껴요")
	r = Pets.grant("fly")
	check(not bool(r.new) and r.lv == 2 and Pets.level("fly") == 2, "중복이면 Lv+1")
	Pets.grant("bee")
	check(Pets.equipped() == "fly", "두 번째 펫은 자동으로 안 껴요")
	Pets.toggle("bee")
	check(Pets.equipped() == "bee", "바꾸기")
	Pets.toggle("bee")
	check(Pets.equipped() == "", "한 번 더 누르면 빼요")
	Pets.toggle("fly")
	var f1 := float(Pets.fx("fly").speed)
	check(is_equal_approx(f1, 0.04 * 1.25 * Remote_mult()), "Lv2 효과는 1.25배")
	for i in 5:
		Pets.grant("fly")
	check(Pets.level("fly") == Pets.MAX_LV, "최고 Lv 5")
	Save.set_value("coins", 100, "survivor")
	r = Pets.grant("fly")
	check(int(r.refund) == 300 and Save.survivor_coins() == 400 and Pets.level("fly") == 5, "최고 Lv 중복은 똥전 환급")
	# 똥전·광고 뽑기
	Save.set_value("coins", 599, "survivor")
	check(Pets.pull_paid(rng).is_empty() and Save.survivor_coins() == 599, "똥전 모자라면 안 뽑혀요")
	Save.set_value("coins", 1000, "survivor")
	var pr := Pets.pull_paid(rng)
	check(not pr.is_empty() and Save.survivor_coins() <= 400 + 300, "똥전 600 쓰고 뽑아요")
	check(Pets.ad_left() == 1, "광고 뽑기 하루 1번 남음")
	check(not Pets.pull_ad(rng).is_empty() and Pets.ad_left() == 0, "광고 뽑기 한 번")
	check(Pets.pull_ad(rng).is_empty(), "오늘은 더 못 해요")
	# 판에 더해지는지
	var r0 := Rules.new(1)
	r0.set_hero("kid")
	var base_speed := float(r0.bonus.speed)
	r0.apply_skin_fx(Pets.fx("fly"))
	check(float(r0.bonus.speed) > base_speed, "펫 효과가 판에 더해져요")
	var ph := Pets.get_pet("phoenix")
	check(ph.fx.has("crit") and ph.fx.has("regen"), "불꽃 똥새는 치명타·회복 효과")


func Remote_mult() -> float:
	return load("res://scripts/remote_config.gd").num("pet_fx_mult")
