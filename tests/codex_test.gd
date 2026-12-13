extends "res://tests/test_base.gd"
## 도감 확인 (2026-12-13): 칸 수·기록·보상·저장 합치기
const Codex := preload("res://scripts/codex.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")


func _run() -> void:
	Save.path = "user://codex_test.cfg"
	DirAccess.remove_absolute(Save.path)
	var es := Codex.entries()
	check(es.size() == 5 + 10 * 5 + 2, "칸 수 57")
	var ids := {}
	for e in es:
		ids[e.id] = true
	check(ids.size() == es.size(), "id 겹침 없음")
	var r := Rules.new()
	r.set_stage(0)
	check(r.codex_id("bat") == "b0_bat" and r.codex_id("warrior") == "m_warrior" and r.codex_id("mutant") == "r_mutant", "id 규칙")
	for e in es:
		if e.type != "raid":
			check(ids.has(r.codex_id(String(e.kind))) or e.stage > 0, "id가 목록에 있음 " + String(e.id))
	var out := Codex.record_run({"m_warrior": 2, "b0_bat": 1}, false)
	check(out.names.size() == 2 and out.coins == 20 + 30, "처음 적으면 보상 50")
	check(Save.survivor_coins() == 50, "똥전 들어옴")
	out = Codex.record_run({"m_warrior": 2, "b0_bat": 2}, false)
	check(out.coins == 0 and Codex.state("b0_bat") == 2, "두 번째는 보상 없고 물리침으로 올라감")
	out = Codex.record_run({"m_runner": 1}, true)
	check(out.coins == 0 and Codex.state("m_runner") == 0, "레이드에선 레이드 보스 칸만")
	check(Codex.found() == 2, "찾은 수 2")
	DirAccess.remove_absolute(Save.path)
