extends "res://tests/test_base.gd"
## 수집 보유 효과 확인 (2026-12-14): 모은 만큼 보너스, 완성 보너스, 끄기, 판 규칙에 반영
const CB := preload("res://scripts/collection_bonus.gd")
const Codex := preload("res://scripts/codex.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")


func _run() -> void:
	Save.path = "user://cb_test.cfg"
	DirAccess.remove_absolute(Save.path)
	check(is_equal_approx(CB.atk_mult(), 1.0) and is_equal_approx(CB.hurt_mult(), 1.0) and is_equal_approx(CB.coin_mult(), 1.0) and is_equal_approx(CB.xp_mult(), 1.0), "처음엔 보너스 없음")
	Codex.record_run({"m_warrior": 2, "b0_bat": 2, "b0_golem": 1}, false)
	check(is_equal_approx(CB.atk_mult(), 1.003), "도감 3칸 공격 +0.3%")
	for e in Codex.entries():
		Save.set_value(String(e.id), 2, "codex")
	check(is_equal_approx(CB.of("codex"), 57 * 0.001 + 0.03), "도감 다 모으면 완성 보너스")
	var r := Rules.new()
	r.set_hero("kid")
	check(r.user_atk > 1.08 and is_equal_approx(r.coll_coin, 1.0), "판 규칙에 공격 반영, 똥전은 그대로")
	check(CB.lines().size() == 4, "합계 줄 4개")
	check(CB.pct_text(0.087) == "+8.7%" and CB.pct_text(0.03) == "+3%", "퍼센트 글")
	DirAccess.remove_absolute(Save.path)
