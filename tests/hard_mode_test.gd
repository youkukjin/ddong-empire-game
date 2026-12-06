extends "res://tests/test_base.gd"
## 어려움 난이도: 해금·저장·적 수치·보상·순위표 구분 자동 확인
## 실행: godot --headless --path . -s tests/hard_mode_test.gd

const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")


func _run() -> void:
	Remote.cache_path = "user://test_hard.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	var n: int = Rules.STAGES.size()
	Save.set_value("normal_all_clear", false, "survivor")
	Save.set_value("stages_open", 1, "survivor")
	check(not Save.survivor_hard_open(), "처음엔 어려움이 잠겨 있어요")
	Save.set_survivor_hard(true)
	check(not Save.survivor_hard(), "잠겨 있으면 어려움을 못 골라요")
	for i in n - 1:
		Save.clear_survivor_stage(i, n)
	check(Save.survivor_stages_open() == n and not Save.survivor_hard_open(), "1~9번을 깨도 10번 전엔 잠겨 있어요")
	check(not Save.clear_survivor_stage(n - 1, n) and Save.survivor_hard_open(), "10번을 깨면 어려움이 열려요 (저장됨)")
	Save.set_survivor_hard(true)
	check(Save.survivor_hard(), "열리면 어려움을 고를 수 있어요")
	Save.set_value("board", {}, "survivor")
	Save.set_value("hard_stages_open", 1, "survivor")
	check(Save.hard_stages_open() == 1, "어려움 1장만 처음부터 열려 있어요")
	check(Save.clear_hard_stage(0, n) and Save.hard_stages_open() == 2, "어려움 1장을 깨면 2장이 열려요")
	check(not Save.clear_hard_stage(0, n) and Save.hard_stages_open() == 2, "같은 무대를 또 깨도 그대로")
	check(Save.clear_hard_stage(1, n) and Save.hard_stages_open() == 3 and Save.survivor_stages_open() == n, "어려움 진행은 일반과 따로")
	Save.set_value("hard_stages_open", 1, "survivor")
	Save.set_value("board", {"h4|kid": {"hard": true, "cleared": true, "stage": 4, "time": 300.0, "hero": "kid"}}, "survivor")
	check(Save.hard_stages_open() == 6, "예전 어려움 클리어 기록이 있으면 그 다음 무대까지 열려요")
	check(not Save.clear_hard_stage(n - 1, n), "10번은 더 열 무대가 없어요")
	Save.set_value("board", {}, "survivor")
	Save.set_value("hard_stages_open", 1, "survivor")
	check(Remote.apply_text('{"format":1,"switches":{"hard_mode":false}}') and not Save.survivor_hard(), "스위치를 끄면 모두 일반")
	Remote.reset()
	# 적 수치
	var a := Rules.new()
	a.set_stage(2)
	var b := Rules.new()
	b.set_stage(2)
	b.set_hard(true)
	var ea: Dictionary = a.spawn_enemy("warrior", Vector2(900, 0))
	var eb: Dictionary = b.spawn_enemy("warrior", Vector2(900, 0))
	check(is_equal_approx(float(eb.hp) / float(ea.hp), Remote.num("hard_hp_mult")), "어려움 적 체력 배수")
	check(is_equal_approx(float(eb.dmg) / float(ea.dmg), Remote.num("hard_dmg_mult")), "어려움 적 공격력 배수")
	b.coins = 100
	a.coins = 100
	check(b.earned_coins() > a.earned_coins() * 1.9, "어려움 똥전이 더 많아요")
	var r := Rules.new()
	r.raid = true
	r.set_hard(true)
	check(not r.hard, "레이드는 어려움이 아니에요")
	# 룬 확률 (최대 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var normal := 0
	var hardn := 0
	for i in 400:
		normal += Runes.plan_run(rng, ["a"], 3, 1.0).size()
		hardn += Runes.plan_run(rng, ["a"], 3, 3.0).size()
	check(hardn > normal, "어려움은 룬이 더 잘 나와요")
	# 순위표 구분
	Save.set_value("board", {}, "survivor")
	Save.add_survivor_rank({"time": 100.0, "level": 3, "kills": 1, "hero": "kid", "stage": 0})
	Save.add_survivor_rank({"time": 50.0, "level": 3, "kills": 1, "hero": "kid", "stage": 0, "hard": true})
	check(Save.survivor_board(0).size() == 1 and Save.survivor_board(0, true).size() == 1, "난이도마다 따로 순위")
	check(is_equal_approx(float(Save.survivor_board(0, true)[0].time), 50.0), "어려움 기록은 어려움 보드에")
	check(Save.board_place({"time": 50.0, "hero": "kid", "stage": 0, "hard": true}) == 1, "어려움 내 순위")
	# 구글 올리기: 어려움 ID 비면 건너뜀
	check(Leaderboard_ids_ok(), "어려움 순위표 ID는 10칸")
	Remote.reset()
	DirAccess.remove_absolute(Remote.cache_path)


func Leaderboard_ids_ok() -> bool:
	var L := preload("res://scripts/leaderboard.gd")
	var C := preload("res://scripts/cloud_config.gd")
	return C.BOARD_IDS_HARD.size() == 10 and not L.available(0, true)
