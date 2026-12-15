extends "res://tests/test_base.gd"
## 다른 영웅 옷·룬 줍기 + 같은 전설 룬/옷을 또 얻으면 레벨업 (2026-12-15)
## 실행: godot --headless --path . -s tests/other_drop_test.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote.cache_path = "user://no_remote_cache.json"
	Remote.reset()
	# 룬: 같은 전설 룬을 또 얻으면 별이 늘고 효과가 더해져요, 최고에서 멈춰요
	var rid := "L:marbles:0"
	Save.set_value("rune_L_marbles_0", 0, "survivor")
	Runes.add(rid, 1)
	check(Runes.legend_stars(rid) == 0, "처음엔 별 없음")
	var d1: float = Runes.fx_of(rid).dmg
	Runes.add(rid, 1)
	check(Runes.legend_stars(rid) == 1 and Runes.fx_of(rid).dmg > d1, "또 얻으면 별 1, 피해가 더 커져요")
	Runes.add(rid, 2)
	check(Runes.legend_stars(rid) == 3 and Runes.fx_of(rid).pierce > 4.0 * 0.9 - 0.01 + 0.99, "별 3에서 뚫기 +1")
	Runes.add(rid, 30)
	check(Runes.legend_stars(rid) == Runes.legend_max_stars() and Runes.legend_max_stars() == 15, "별 15개(노란·보라·무지개)에서 멈춰요")
	var ti: Array = preload("res://scripts/star_badge.gd").tier_of(Runes.legend_stars(rid))
	check(ti[0] == 2 and ti[1] == 5, "15개 = 무지개 별 5/5")
	Save.set_value("rune_L_plane_1", 0, "survivor")
	Runes.pick_up("L:plane:1")
	check(Runes.count("L:plane:1") == 1 and Runes.legend_stars("L:plane:1") == 0, "처음 주우면 1개, 별 없음")
	Runes.pick_up("L:plane:1")
	check(Runes.legend_stars("L:plane:1") == 2, "또 주우면 별 +2 (rune_dup_copies)")
	# 룬: 다른 영웅 스킬 전설도 나와요
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	Remote.apply_text('{"format":1,"rune_p_legend":1.0,"rune_p_epic":1.0,"rune_other_p":1.0,"rune_max":5}')
	var kit: Array = Rules.kit_of("kid")
	var other := 0
	for i in 60:
		for r in Runes.plan_run(rng, kit, 0):
			if String(r.rid).begins_with("L:") and not kit.has(String(r.rid).get_slice(":", 1)):
				other += 1
	check(other > 0, "다른 영웅 스킬의 전설 룬도 계획에 들어와요")
	Remote.reset()
	# 옷: 전설 옷만 겹침, 능력치가 커져요
	var leg := ""
	var com := ""
	for id in Rules.EQUIP:
		if Rules.outfit_grade(String(id)) == 4 and leg == "":
			leg = String(id)
		if Rules.outfit_grade(String(id)) == 0 and com == "":
			com = String(id)
	check(Rules.dup_max(leg) == 15 and Rules.dup_max(com) == 0, "전설 옷만 별 15개까지")
	# ★ 효과는 칸마다 달라요
	var seen := {}
	for sid in Rules.EQUIP_SLOTS:
		var fxs: Array = Rules.STAR_FX[sid]
		check(fxs.size() == 5, "%s 칸 ★ 효과 5개" % sid)
		seen[str(fxs)] = true
	check(seen.size() == 5, "칸마다 ★ 효과가 서로 달라요")
	Remote.apply_text('{"format":1,"outfit_dup_min_grade":0}')    # 등급 제한을 풀어 아무 옷으로 확인
	var s_hat := _legend_of("hat")
	var s_arm := _legend_of("armor")
	var r2 := Rules.new()
	r2.hero_id = String(Rules.EQUIP[s_hat].hero)
	r2.apply_equip([s_hat], {}, {s_hat: 3})
	var base := Rules.new()
	base.hero_id = r2.hero_id
	base.apply_equip([s_hat])
	check(r2.bonus.xp > base.bonus.xp, "모자 ★은 경험치를 올려요")
	var r3 := Rules.new()
	r3.hero_id = String(Rules.EQUIP[s_arm].hero)
	r3.apply_equip([s_arm], {}, {s_arm: 4})
	var b3 := Rules.new()
	b3.hero_id = r3.hero_id
	b3.apply_equip([s_arm])
	var kid_hat: String = ""
	for id in Rules.EQUIP:
		if Rules.EQUIP[id].hero == "kid" and Rules.EQUIP[id].slot == "hat" and not bool(Rules.EQUIP[id].get("retired", false)) and not Rules.is_hard_outfit(String(id)) and not Rules.is_hell_outfit(String(id)):
			kid_hat = String(id)
	var kd := Rules.new()
	kd.hero_id = "kid"
	kd.apply_equip([kid_hat], {}, {kid_hat: 3})
	var kb := Rules.new()
	kb.hero_id = "kid"
	kb.apply_equip([kid_hat])
	check(preload("res://scripts/star_badge.gd").hero_boost("kid") > preload("res://scripts/star_badge.gd").hero_boost("rock") and kd.bonus.xp - kb.bonus.xp > 0.1, "약한 쪼꼬미는 별 효과가 더 커요 (경험치 %.3f)" % (kd.bonus.xp - kb.bonus.xp))
	check(r3.star_revive and not b3.star_revive, "갑옷 ★4는 공짜 부활을 줘요")
	r3.hp = 0.0
	check(r3.use_star_revive() and r3.hp > 0.0 and not r3.star_revive and not r3.revived, "공짜 부활은 한 번, 광고 부활은 그대로")
	# 옷: 다른 영웅 옷이 떨어져요
	var hero_id := "kid"
	var mine := ""
	var theirs := ""
	for id in Rules.EQUIP:
		if Rules.outfit_source(String(id)) == "mid" and not Rules.is_hard_outfit(String(id)) and not Rules.is_hell_outfit(String(id)):
			if Rules.EQUIP[id].hero == hero_id and mine == "":
				mine = String(id)
			elif Rules.EQUIP[id].hero != hero_id and theirs == "":
				theirs = String(id)
	Remote.apply_text('{"format":1,"outfit_p_mid":1.0,"outfit_other_p":1.0}')
	var r := Rules.new()
	r.rng.seed = 3
	r.outfit_pool = [mine]
	r.outfit_pool_other = [theirs]
	r._outfit_roll({"pos": Vector2.ZERO}, ["mid"], 1.0)
	check(r.items.size() == 1 and String(r.items[0].oid) == theirs, "다른 영웅 옷이 떨어져요")
	Remote.reset()


func _legend_of(slot: String) -> String:
	for id in Rules.EQUIP:
		if String(Rules.EQUIP[id].hero) != "" and Rules.EQUIP[id].slot == slot and not bool(Rules.EQUIP[id].get("retired", false)) and not Rules.is_hard_outfit(String(id)) and not Rules.is_hell_outfit(String(id)):
			return String(id)
	return ""
