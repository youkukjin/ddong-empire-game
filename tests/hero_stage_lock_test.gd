extends "res://tests/test_base.gd"
## 영웅 해금 = 무대 클리어 + 똥전 (원격 스위치 hero_stage_lock) 자동 확인
## 실행: godot --headless --path . -s tests/hero_stage_lock_test.gd

const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")


func _run() -> void:
	Remote.cache_path = "user://test_hero_stage.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	Save.set_value("hero_gassy", false, "survivor")
	Save.set_value("stages_open", 1, "survivor")
	check(Rules.hero_need_stage("gassy") == 0 and Rules.hero_stage_ok("gassy", Save.survivor_stages_open()), "스위치 꺼짐(기본): 무대 조건 없음")
	check(Remote.apply_text('{"format":1,"switches":{"hero_stage_lock":true},"hero_stage":{"icy":3}}'), "설정 적용")
	check(Rules.hero_need_stage("gassy") == 2 and not Rules.hero_stage_ok("gassy", Save.survivor_stages_open()), "켜면 뿌웅이는 무대 2 클리어 필요")
	check(Rules.hero_need_stage("icy") == 3, "원격 값이 기본값을 덮어요")
	check(Rules.hero_need_stage("kid") == 0, "처음부터 열린 영웅은 조건 없음")
	Save.set_value("stages_open", 3, "survivor")
	check(Rules.hero_stage_ok("gassy", Save.survivor_stages_open()) and not Rules.hero_stage_ok("icy", Save.survivor_stages_open()), "무대 2 클리어 → 뿌웅이만 가능")
	Save.set_value("stages_open", 1, "survivor")
	Save.set_value("hero_icy", true, "survivor")
	check(Rules.hero_stage_ok("icy", 1, Save.hero_unlocked("icy", 650)), "이미 연 영웅은 그대로 열려 있어요")
	Save.set_value("hero_icy", false, "survivor")
	Remote.reset()
	DirAccess.remove_absolute(Remote.cache_path)
