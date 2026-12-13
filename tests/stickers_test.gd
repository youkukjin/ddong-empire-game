extends "res://tests/test_base.gd"
## 무대 스티커 확인 (2026-12-13 수집 5/6)
const Stickers := preload("res://scripts/stickers.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")


func _run() -> void:
	Save.path = "user://stickers_test.cfg"
	DirAccess.remove_absolute(Save.path)
	check(Stickers.total() == 90 and Stickers.found() == 0, "전체 90개, 처음 0개")
	check(Stickers.kill_need(0, 0) == 300 and Stickers.kill_need(0, 1) == 450 and Stickers.kill_need(9, 2) == 2040, "사냥꾼 목표 마리 수")
	var seen := {}
	var got := Stickers.record_run({"stage": 2, "hard": false, "hell": false, "cleared": true, "kills": 100, "seen": seen})
	check(got.size() == 1 and Stickers.has(2, 0, 0) and not Stickers.has(2, 0, 1), "클리어만 붙어요")
	check(Stickers.record_run({"stage": 2, "cleared": true, "kills": 100, "seen": seen}).is_empty(), "이미 붙은 건 다시 안 붙어요")
	for k in Stickers.MID:
		seen["b2_%s" % k] = 2
	got = Stickers.record_run({"stage": 2, "hard": false, "cleared": false, "kills": Stickers.kill_need(2, 0), "seen": seen})
	check(got.size() == 2 and Stickers.has(2, 0, 1) and Stickers.has(2, 0, 2), "사냥꾼·보스 사냥 붙어요")
	check(Stickers.count_at(2, 0) == 3 and Stickers.count_at(2, 1) == 0, "난이도마다 따로 세요")
	seen["b2_bat"] = 1
	got = Stickers.record_run({"stage": 2, "hard": true, "hell": false, "cleared": false, "kills": 0, "seen": seen})
	check(got.is_empty(), "중간 보스를 덜 잡으면 안 붙어요")
	got = Stickers.record_run({"stage": 4, "hard": true, "hell": true, "cleared": true, "kills": 0, "seen": {}})
	check(got.size() == 1 and Stickers.has(4, 2, 0) and Stickers.found() == 4, "지옥은 지옥 칸에 붙어요")
	DirAccess.remove_absolute(Save.path)
