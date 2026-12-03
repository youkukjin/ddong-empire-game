extends "res://tests/test_base.gd"
## 균형 표 확인 (2026-12-03): 통특성이 너무 높지 않고, 무대가 올라갈수록 똥전이 늘어나는지.
## 숫자를 고칠 땐 tests/balance_sim.gd 로 다시 재고 docs/BALANCE.md 표도 같이 고쳐요.
## 실행: godot --headless --path . -s tests/balance_test.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")


func _run() -> void:
	var prev := 0.0
	var prev_mult := 0.0
	for i in Rules.STAGES.size():
		var c := float(Rules.STAGES[i].coin)
		var m := float(Rules.STAGES[i].mult)
		check(c > prev, "무대 %d 똥전 배수 %.2f 는 앞 무대보다 커요" % [i + 1, c])
		check(m > prev_mult, "무대 %d 적 배수 %.2f 는 앞 무대보다 커요" % [i + 1, m])
		prev = c
		prev_mult = m
	check(float(Rules.STAGES[0].coin) <= 1.0, "무대 1 똥전 배수는 1 이하")
	# 한 무대 올라갈 때 똥전은 급하게 뛰지 않아요 (앞 무대의 1.35배 이하)
	for i in range(1, Rules.STAGES.size()):
		check(float(Rules.STAGES[i].coin) <= float(Rules.STAGES[i - 1].coin) * 1.35, "무대 %d 똥전 증가는 35%% 이하" % (i + 1))
	for hid in Rules.HEROES:
		check(Rules.HERO_INNATE.has(hid) and Rules.HERO_POWER.has(hid), "%s: 통특성·기본 피해 보정 표에 있어요" % hid)
		var inn: Dictionary = Rules.HERO_INNATE[hid]
		for k in inn:
			check(float(inn[k]) <= 0.15, "%s 통특성 %s %.2f 는 15%% 이하" % [hid, k, inn[k]])
		var pw := float(Rules.HERO_POWER[hid])
		check(pw >= 0.4 and pw <= 2.0, "%s 기본 피해 보정 %.2f 는 0.4~2.0" % [hid, pw])
	# 특성 카드도 한 장에 공격력 +15% 이하
	var r := Rules.new(1)
	r.set_hero("kid")
	var before: float = r.bonus.dmg
	r._apply_trait("trait_atk")
	check(r.bonus.dmg - before <= 0.151, "매운 똥은 공격력 +15% 이하")
