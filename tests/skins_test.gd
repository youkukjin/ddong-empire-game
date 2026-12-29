extends "res://tests/test_base.gd"
## 똥 모양 스킨 확인 (2026-12-13 수집 6/6)
const Skins := preload("res://scripts/skins.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")


func _run() -> void:
	Save.path = "user://skins_test.cfg"
	DirAccess.remove_absolute(Save.path)
	check(Skins.LIST.size() == 20, "스킨 20개 (색 12 + 장식 6 + 황당 도장 색 2)")
	var ids := {}
	for s in Skins.LIST:
		ids[s.id] = true
	check(ids.size() == 20, "id 겹침 없음")
	check(Skins.equipped("kid", "color") == "" and Skins.body_color("kid").a == 0.0, "처음엔 아무것도 안 끼워요")
	Skins.toggle("kid", "c_pink")
	check(Skins.equipped("kid", "color") == "", "못 가진 스킨은 못 껴요")
	var names := Skins.grant(["c_pink", "d_halo", "c_pink", "nothing"])
	check(names.size() == 2 and Skins.owned("c_pink") and Skins.owned_count() == 2, "얻기: 중복·없는 id는 무시")
	Skins.toggle("kid", "c_pink")
	Skins.toggle("kid", "d_halo")
	check(Skins.equipped("kid", "color") == "c_pink" and Skins.equipped("kid", "deco") == "d_halo", "색 하나·장식 하나")
	check(Skins.body_color("kid").is_equal_approx(Color(0.95, 0.55, 0.65)) and Skins.deco_shape("kid") == "halo", "색·장식 값")
	check(Skins.equipped("runny", "color") == "", "영웅마다 따로")
	check(Skins.color_fx("kid").is_empty() == false and is_equal_approx(float(Skins.color_fx("kid").regen), 0.25), "딸기 몸 색 = 체력 회복 효과")
	var r0 := Rules.new(1)
	r0.set_hero("kid")
	var base_regen := float(r0.bonus.regen)
	r0.apply_skin_fx(Skins.color_fx("kid"))
	check(float(r0.bonus.regen) > base_regen, "몸 색 효과가 판에 더해져요")
	var n_fx := 0
	for s2 in Skins.LIST:
		if String(s2.kind) == "color":
			check(s2.has("fx") and Skins.fx_text(s2) != "", "몸 색마다 효과 글: " + String(s2.id))
			n_fx += 1
	check(n_fx == 14, "몸 색 14가지(황당 도장 2가지 포함) 모두 효과")
	r0.apply_skin_fx({"coin": 0.06})
	check(r0.coll_coin > 1.05, "똥전 효과는 배수에 곱해요")
	Skins.toggle("kid", "c_pink")
	check(Skins.equipped("kid", "color") == "" and Skins.color_fx("kid").is_empty(), "다시 누르면 벗어요, 효과도 없어져요")
	Skins.toggle("prince", "c_pink")
	check(Skins.equipped("prince", "color") == "", "금똥왕은 스킨 없음")
	# 드랍
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mids := 0
	var finals := {}
	for i in 4000:
		var g := Skins.roll("mid", [], rng)
		if g != "":
			mids += 1
			check(int(Skins.get_skin(g).grade) <= 1, "중간 보스는 일반·희귀만")
	check(mids > 120 and mids < 380, "중간 보스 6%% 안팎 (%d/4000)" % mids)
	for i in 3000:
		var g := Skins.roll("final", [], rng)
		if g != "":
			finals[int(Skins.get_skin(g).grade)] = true
	check(finals.has(1) and finals.has(2) and not finals.has(3), "마지막 보스는 희귀·영웅 (전설 없음)")
	var all: Array = []
	for s in Skins.LIST:
		all.append(String(s.id))
	check(Skins.roll("high", all, rng) == "", "다 가졌으면 안 나와요")
	var left := all.duplicate()
	left.erase("c_gold")
	var got_gold := false
	for i in 6000:
		if Skins.roll("high", left, rng) == "c_gold":
			got_gold = true
	check(got_gold, "6무대부터 마지막 보스는 전설도 나와요")
	# 규칙 연결: 보스 처치로 skins_got 에 쌓여요
	var r := Rules.new(5)
	r.set_hero("kid")
	for i in 300:
		r._skin_drop({"boss": true, "kind": "bat"})
	check(not r.skins_got.is_empty() and r.skins_got.size() == r.skins_got.duplicate().size(), "보스를 잡으면 스킨이 쌓여요")
	var uniq := {}
	for g in r.skins_got:
		uniq[g] = true
	check(uniq.size() == r.skins_got.size(), "같은 스킨은 한 판에 두 번 안 나와요")
	check(Skins.odds_lines().size() == 3, "확률 공개 글 3줄")
	DirAccess.remove_absolute(Save.path)
