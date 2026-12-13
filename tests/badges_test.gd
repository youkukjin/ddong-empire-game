extends "res://tests/test_base.gd"
## 배지 확인 (2026-12-13 수집 4/6)
const Badges := preload("res://scripts/badges.gd")
const Titles := preload("res://scripts/titles.gd")


func _run() -> void:
	Save.path = "user://badges_test.cfg"
	DirAccess.remove_absolute(Save.path)
	var all := Badges.all()
	check(all.size() == 33, "배지 33개 (11 x 3)")
	var ids := {}
	for b in all:
		ids[b.id] = true
		check(int(b.need) > 0, "목표 양수 " + String(b.id))
	check(ids.size() == 33, "id 겹침 없음")
	check(Badges.earned_count() <= 2, "처음엔 거의 없어요")
	var before := Badges.earned_count()
	Titles.record_run({"farts": 600, "kills": 10, "bosses": 0, "cleared": false, "taken": 10.0, "time": 30.0})
	var got := Badges.check_new()
	check(got.has("동 방귀 배지"), "방귀 500 넘으면 동 배지")
	check(Badges.check_new().is_empty(), "이미 얻은 건 다시 알리지 않아요")
	Badges.toggle_show("fart_0")
	check(Badges.showcase() == ["fart_0"], "진열대에 올라가요")
	Badges.toggle_show("fart_1")
	check(Badges.showcase() == ["fart_0"], "못 얻은 배지는 못 올려요")
	Badges.toggle_show("fart_0")
	check(Badges.showcase().is_empty(), "다시 누르면 내려와요")
	for k in ["kills", "bosses", "clears", "runs", "minutes"]:
		Save.set_value(k, 1000000, "titles")
	Badges.check_new()
	for id in ["kill_0", "boss_0", "clear_0", "run_0"]:
		Badges.toggle_show(id)
	check(Badges.showcase().size() == 3 and not Badges.showcase().has("kill_0"), "가득 차면 오래된 것이 내려가요")
	var shelf0 := Badges.showcase()
	var spare := ""
	for g in Badges.GROUPS:
		for t in 3:
			var bb := Badges.get_badge("%s_%d" % [g.id, t])
			if spare == "" and Badges.earned(bb) and not shelf0.has(String(bb.id)):
				spare = String(bb.id)
	if spare != "":
		Badges.replace_show(String(shelf0[1]), spare)
		var after := Badges.showcase()
		check(after[1] == spare and after[0] == shelf0[0] and after[2] == shelf0[2], "칸 바꾸기는 그 자리만 바뀌어요")
	check(Badges.earned_count() > before + 5, "여러 개 열림")
	DirAccess.remove_absolute(Save.path)
