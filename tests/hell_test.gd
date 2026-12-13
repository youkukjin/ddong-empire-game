extends "res://tests/test_base.gd"
## 지옥 난이도: 해금·저장·적 수치·보상·전용 룬·순위표 구분 자동 확인 (2026-12-13)
## 실행: godot --headless --path . -s tests/hell_test.gd

const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const Rank := preload("res://scripts/rank.gd")
const Stamina := preload("res://scripts/stamina.gd")


func _run() -> void:
	Remote.cache_path = "user://test_hell.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	var n: int = Rules.STAGES.size()
	Save.set_value("normal_all_clear", true, "survivor")
	Save.set_value("hard_all_clear", false, "survivor")
	Save.set_value("board", {}, "survivor")
	Save.set_value("hard_stages_open", 1, "survivor")
	check(not Save.survivor_hell_open(), "처음엔 지옥이 잠겨 있어요")
	Save.set_survivor_hell(true)
	check(not Save.survivor_hell(), "잠겨 있으면 지옥을 못 골라요")
	for i in n - 1:
		Save.clear_hard_stage(i, n)
	check(not Save.survivor_hell_open(), "어려움 1~9번만 깨면 아직 잠겨 있어요")
	Save.clear_hard_stage(n - 1, n)
	check(Save.survivor_hell_open(), "어려움 10번을 깨면 지옥이 열려요")
	Save.set_survivor_hell(true)
	check(Save.survivor_hell() and Save.survivor_hard(), "지옥을 고르면 어려움 표시도 같이 켜져요")
	check(Save.hell_stages_open() == 1 and Save.diff_stages_open() == 1, "지옥 1장만 처음부터 열려 있어요")
	check(Save.clear_hell_stage(0, n) and Save.hell_stages_open() == 2, "지옥 1장을 깨면 2장이 열려요")
	check(Save.hard_stages_open() == n, "지옥 진행은 어려움과 따로")
	Save.set_survivor_hard(true)
	check(Save.survivor_hard() and not Save.survivor_hell(), "어려움을 고르면 지옥이 꺼져요")
	Save.set_survivor_hell(true)
	check(Remote.apply_text('{"format":1,"switches":{"hell_mode":false}}') and not Save.survivor_hell() and Save.survivor_hard(), "스위치를 끄면 어려움으로")
	Remote.reset()
	# 옛 기록으로도 열려요
	Save.set_value("hard_all_clear", false, "survivor")
	Save.set_value("board", {"h9|kid": {"hard": true, "cleared": true, "stage": 9, "time": 300.0, "hero": "kid"}}, "survivor")
	check(Save.survivor_hell_open(), "예전 어려움 10번 클리어 기록이 있으면 열려요")
	Save.set_value("board", {}, "survivor")
	# 적 수치
	var a := Rules.new()
	a.set_stage(2)
	var h := Rules.new()
	h.set_stage(2)
	h.set_hard(true)
	var l := Rules.new()
	l.set_stage(2)
	l.set_hard(true, true)
	check(l.hell and l.hard and l.diff() == 2 and h.diff() == 1 and a.diff() == 0, "난이도 번호 0/1/2")
	var ea: Dictionary = a.spawn_enemy("warrior", Vector2(900, 0))
	var eh: Dictionary = h.spawn_enemy("warrior", Vector2(900, 0))
	var el: Dictionary = l.spawn_enemy("warrior", Vector2(900, 0))
	check(is_equal_approx(float(el.hp) / float(ea.hp), Remote.num("hell_hp_mult")), "지옥 적 체력 배수")
	check(float(el.hp) > float(eh.hp) * 1.5, "지옥 적이 어려움보다 훨씬 세요")
	check(is_equal_approx(float(el.dmg) / float(ea.dmg), Remote.num("hell_dmg_mult")), "지옥 적 공격력 배수")
	a.coins = 100
	h.coins = 100
	l.coins = 100
	check(l.earned_coins() > h.earned_coins() * 1.5, "지옥 똥전이 더 많아요")
	var r := Rules.new()
	r.raid = true
	r.set_hard(true, true)
	check(not r.hard and not r.hell, "레이드는 지옥이 아니에요")
	# 지옥 전용 룬
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var normal := 0
	var hellrune := 0
	for i in 600:
		for it in Runes.plan_run(rng, ["a"], 3, 1.0, false, false):
			if Runes.is_hell(String(it.rid)):
				normal += 1
		for it2 in Runes.plan_run(rng, ["a"], 3, 1.0, true, true):
			if Runes.is_hell(String(it2.rid)):
				hellrune += 1
	check(normal == 0 and hellrune > 20, "지옥 전용 룬은 지옥에서만 나와요 (600판 %d개)" % hellrune)
	var rid := "split:3@"
	check(Runes.is_hell(rid) and Runes.is_hard(rid) and Runes.grade_of(rid) == 3, "지옥 룬 이름 분석")
	check(Runes.name_of(rid) == "마계 갈래 룬" and Runes.fx_of(rid).split > Runes.fx_of("split:3!").split, "지옥 룬 이름·값 (어려움 영웅 룬 6갈래보다 세요)")
	check(Runes.desc_of(rid).contains("지옥 전용"), "지옥 룬 설명")
	Save.set_value("coins", 0, "survivor")
	Runes.pick_up(rid)
	check(Runes.count(rid) == 1 and Runes.count("split:3!") == 0, "지옥 룬은 따로 세요")
	# 순위표 구분
	Save.set_value("board", {}, "survivor")
	Save.add_survivor_rank({"time": 100.0, "level": 3, "kills": 1, "hero": "kid", "stage": 0})
	Save.add_survivor_rank({"time": 50.0, "level": 3, "kills": 1, "hero": "kid", "stage": 0, "hard": true})
	Save.add_survivor_rank({"time": 40.0, "level": 3, "kills": 1, "hero": "kid", "stage": 0, "hard": true, "hell": true})
	check(Save.survivor_board(0).size() == 1 and Save.survivor_board(0, true).size() == 1 and Save.survivor_board(0, true, true).size() == 1, "난이도 셋이 따로 순위")
	check(is_equal_approx(float(Save.survivor_board(0, true, true)[0].time), 40.0), "지옥 기록은 지옥 보드에")
	check(Save.board_place({"time": 40.0, "hero": "kid", "stage": 0, "hard": true, "hell": true}) == 1, "지옥 내 순위")
	check(Rank._key(3, 2) == "3|2" and Rank.make_sig("d", 3, 2, 100) != Rank.make_sig("d", 3, 1, 100), "서버 순위표 난이도 2")
	check(Stamina.cost() >= 1, "스테미나 비용")
	Save.set_value("hard_all_clear", true, "survivor")
	Save.set_survivor_hell(true)
	check(Stamina.cost() == int(Remote.num("stamina_cost_hell")), "지옥 스테미나 비용")
	Remote.reset()
	DirAccess.remove_absolute(Remote.cache_path)
