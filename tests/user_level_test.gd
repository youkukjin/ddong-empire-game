extends "res://tests/test_base.gd"
## 사용자 레벨 확인: 경험치→레벨, 똥전 지급, 공격·방어 배수, 최고 레벨, 옛 기록 보정, 결과 창 글.
## 실행: godot --headless --path . -s tests/user_level_test.gd
const UserLevel := preload("res://scripts/user_level.gd")
const Remote := preload("res://scripts/remote_config.gd")
const LevelUI := preload("res://scenes/title/level_ui.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")


const CollBonus := preload("res://scripts/collection_bonus.gd")


func _run() -> void:
	Remote.cache_path = "user://test_remote_ulv.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	check(UserLevel.level() == 0 and is_equal_approx(UserLevel.atk_mult(), 1.0) and is_equal_approx(UserLevel.hurt_mult(), 1.0), "처음엔 0레벨, 보너스 없음")
	check(UserLevel.need(1) == 40 and UserLevel.need(2) == 80 and UserLevel.need(7) == 2560 and UserLevel.need(8) == 4000 and UserLevel.need(50) == 4000, "필요 경험치 40, 80, ... 2560, 이후 4000 고정")
	var g := UserLevel.gain_of_run(600, 300.0)
	check(g > 100 and g < 200, "5분 600마리 한 판 경험치 %d" % g)
	var r := UserLevel.add_xp(39)
	check(r.to == 0 and r.coins == 0, "39면 아직 0레벨")
	r = UserLevel.add_xp(1)
	check(r.from == 0 and r.to == 1 and r.coins == 100 and Save.survivor_coins() == 100, "40이 되면 1레벨, 똥전 100")
	check(is_equal_approx(UserLevel.atk_mult(), 1.01) and is_equal_approx(UserLevel.hurt_mult(), 1.0 / 1.01), "1레벨: 공격 +1%, 받는 피해 1/1.01")
	r = UserLevel.add_xp(1000000)
	check(r.to == 100 and UserLevel.level() == 100 and r.coins == 99 * 100, "한꺼번에 올라도 레벨마다 똥전, 최고 100")
	check(is_equal_approx(UserLevel.atk_mult(), 2.0) and is_equal_approx(UserLevel.hurt_mult(), 0.5), "100레벨: 공격 x2, 받는 피해 x0.5")
	check(int(UserLevel.info().need) == 0, "최고 레벨은 바가 가득")
	var rules = Rules.new()
	rules.set_hero("prince")
	check(is_equal_approx(rules.user_atk, 2.0 * CollBonus.atk_mult()) and is_equal_approx(rules.user_hurt, 0.5 * CollBonus.hurt_mult()), "한 판 시작에 보너스를 읽어요")
	check(LevelUI.result_text({"gain": 120, "from": 4, "to": 5, "coins": 100, "info": {"level": 5, "into": 20, "need": 100}}).contains("Lv.4 → Lv.5"), "결과 창에 레벨업 글")
	# 옛 기록 보정
	DirAccess.remove_absolute(Save.path)
	Save.set_value("runs", 50, "titles")
	check(UserLevel.total_xp() == 250 and UserLevel.level() >= 1 and UserLevel.level() <= 3, "50판 한 옛 기록은 경험치 250(Lv.%d)까지만" % UserLevel.level())
	check(UserLevel.total_xp() == 250, "보정은 한 번만")
