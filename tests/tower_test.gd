extends "res://tests/test_base.gd"
## 무한의 탑 확인: 층 오르기, 보스 층, 체크포인트, 끝없이 세지기, 저장·횟수, 창이 열리는지
## 실행: godot --headless --path . -s tests/tower_test.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _new_rules(first: int) -> Rules:
	var r := Rules.new(7)
	r.set_stage(Rules.TOWER_STAGE)
	r.set_hero("kid")
	r.start_tower(first)
	while not r.choices.is_empty():    # 미리 올려 준 레벨의 카드를 다 골라요
		r.choose(0)
	return r


func _run() -> void:
	_streak_check()
	_storm_check()
	var r := _new_rules(1)
	check(r.tower and r.tower_floor == 1, "1층에서 시작")
	var secs := Remote.num("tower_floor_sec")
	var t := 0.0
	while t < secs + 1.0:
		r.hp = r.max_hp
		r.tick(0.1, Vector2.ZERO)
		t += 0.1
		while not r.choices.is_empty():
			r.choose(0)
	check(r.tower_floor == 2, "버티면 다음 층 (지금 %d층)" % r.tower_floor)
	# 5층: 중간 보스가 나오고 잡아야 올라가요
	var r5 := _new_rules(5)
	r5.hp = r5.max_hp
	r5.tick(0.1, Vector2.ZERO)
	check(r5.tower_boss_alive(), "5층은 보스가 나와요")
	for i in 40:
		r5.hp = r5.max_hp
		r5.tick(0.1, Vector2.ZERO)
	check(r5.tower_floor == 5, "보스를 못 잡으면 5층에 머물러요")
	for e in r5.enemies:
		if e.boss:
			e.hp = 0.0
	r5.tick(0.1, Vector2.ZERO)
	r5.tick(0.1, Vector2.ZERO)
	check(r5.tower_floor == 6, "보스를 잡으면 6층 (지금 %d층)" % r5.tower_floor)
	# 10층: 대마왕, 깨면 체크포인트
	var r10 := _new_rules(10)
	r10.tick(0.1, Vector2.ZERO)
	check(r10.tower_big_boss() and r10.tower_boss_kind() == "demon", "10층은 대마왕")
	for e in r10.enemies:
		if e.boss:
			e.hp = 0.0
	r10.tick(0.1, Vector2.ZERO)
	r10.tick(0.1, Vector2.ZERO)
	check(r10.tower_floor == 11 and r10.tower_checkpoint_new == 11, "10층을 깨면 체크포인트 11 (%d, %d)" % [r10.tower_floor, r10.tower_checkpoint_new])
	check(not r10.endless and not r10.boss_defeated, "탑에서는 무한 모드·클리어 표시가 안 켜져요")
	# 끝없이 세져요
	var prev := 0.0
	for f in [1, 5, 10, 30, 100, 1000, 100000]:
		r.tower_floor = f
		var p := r.tower_power()
		check(p > prev and is_finite(p), "층 %d 세기 %.1f" % [f, p])
		prev = p
	check(r.pace() <= 10.0, "난이도 시계는 10에서 멈춰요")
	# 체크포인트에서 시작하면 미리 레벨이 올라 있어요
	var r21 := _new_rules(21)
	check(r21.level >= 10, "21층 시작은 레벨 미리 올림 (Lv %d)" % r21.level)
	# 체크포인트 스킬 세트: 10층을 깰 때 저장하고, 같은 영웅이 그 층에서 시작하면 그대로 돌려받아요
	var rs := _new_rules(9)
	rs.tower_floor = 10
	rs.weapons["sword"] = 3
	rs.tower_picks = [{"k": "weapon", "id": "sword"}, {"k": "weapon", "id": "sword"}]
	rs.level = 6
	rs.tower_floor_t = 0.0
	rs.tick(0.1, Vector2.ZERO)
	for e in rs.enemies:
		if e.boss:
			e.hp = 0.0
	rs.tick(0.1, Vector2.ZERO)
	rs.tick(0.1, Vector2.ZERO)
	check(rs.tower_snapshot.get("floor", 0) == 11 and rs.tower_snapshot.level == 6, "체크포인트에서 스킬 세트 저장")
	var rr := Rules.new(9)
	rr.set_stage(Rules.TOWER_STAGE)
	rr.set_hero("kid")
	rr.start_tower(11, rs.tower_snapshot)
	check(rr.level == 6 and int(rr.weapons.get("sword", 0)) >= 2 and rr.choices.is_empty(), "저장한 스킬 세트로 바로 시작 (Lv %d)" % rr.level)
	var ro := Rules.new(9)
	ro.set_stage(Rules.TOWER_STAGE)
	ro.set_hero("prince")
	ro.start_tower(11, rs.tower_snapshot)
	check(ro.level != 6 or not ro.choices.is_empty(), "다른 영웅은 저장을 안 써요")
	# 저장
	check(Save.tower_start_floor() == 1 and Save.tower_best() == 0 and Save.tower_tries_today() == 0, "처음 상태")
	Save.tower_begin()
	Save.tower_end(14, 11)
	check(Save.tower_tries_today() == 1 and Save.tower_best() == 14 and Save.tower_start_floor() == 11, "기록 저장")
	Save.tower_end(9, 0)
	check(Save.tower_best() == 14 and Save.tower_start_floor() == 11, "낮은 기록은 덮어쓰지 않아요")
	# 창
	var sc := await open_scene("res://scenes/survivor/tower_select.tscn")
	check(sc != null and sc.has_node("Btn_도전"), "탑 창이 열려요")
	check(sc.block_reason() == "", "무료 도전 가능")
	Save.tower_begin()
	Save.tower_begin()
	check(sc.block_reason() != "", "3번 다 쓰면 막혀요")


func _streak_check() -> void:
	var r := _new_rules(1)
	var base := r.tower_power()
	r.tower_floor = 4
	var f := 3.0
	var plain := 1.0 + f * Remote.num("tower_lin") + Remote.num("tower_acc") * pow(f, 1.7)
	check(r.tower_streak() == 1, "3층 연속이면 1단계")
	check(absf(r.tower_power() - plain * Remote.num("tower_streak_mult") * pow(1.0 + Remote.num("tower_ramp"), f)) < 0.001, "연속 단계마다 배수가 곱해져요")
	check(base < r.tower_power(), "더 세져요")
	var c := _new_rules(11)
	check(c.tower_streak() == 0, "체크포인트에서 새로 시작하면 연속은 0부터")
	var f10 := 10.0
	var plain11 := 1.0 + f10 * Remote.num("tower_lin") + Remote.num("tower_acc") * pow(f10, 1.7)
	check(absf(c.tower_power() - plain11) < 0.001, "이어하기 첫 층은 쌓인 가속 배수 없이 시작")


func _storm_check() -> void:
	var r := _new_rules(1)
	check(r.tower_storm_stage() == 0 and r.tower_storm_rate() == 0.0, "탑 1층은 폭풍 없음")
	var want := [0, 1, 2, 3, 3, 3]
	for f in range(1, 7):
		r.tower_floor = f
		check(r.tower_storm_stage() == want[f - 1], "탑 %d층 폭풍 %d단계" % [f, want[f - 1]])
	r.tower_floor = 3
	check(r.tower_storm_rate() > 0.0, "탑 3층 폭풍 피해 있음")
	Remote._data["tower_storm"] = 0.0
	check(r.tower_storm_stage() == 0, "원격으로 끄면 폭풍 없음")
	Remote.reset()
