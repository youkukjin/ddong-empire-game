extends SceneTree
## 칭호 미션 확인: godot --headless --path . -s tests/titles_test.gd
const Save := preload("res://scripts/save_data.gd")
const Titles := preload("res://scripts/titles.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var fails := 0


func ok(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)


func _initialize() -> void:
	Save.path = "user://titles_test.cfg"
	DirAccess.remove_absolute(Save.path)
	# 옛 저장(칭호 칸 없음)에서도 0부터, 칭호 없음
	ok(Titles.count("kills") == 0 and Titles.equipped() == "" and Titles.unlocked_ids().is_empty(), "옛 저장 호환")
	for t in Titles.LIST:
		ok(Titles.COUNTERS.has(t.key) and int(t.need) > 0 and not t.fx.is_empty() and String(t.gag) != "", "칭호 항목 " + String(t.id))
	var n1 := Titles.record_run({"farts": 520, "kills": 1000, "bosses": 3, "cleared": false, "taken": 0.0, "time": 130.0})
	ok("방귀 꿈나무" in n1 and n1.size() == 1, "방귀 500번 칭호 " + str(n1))
	ok(Titles.count("runs") == 1 and Titles.count("falls") == 1 and Titles.count("clean") == 1 and Titles.count("minutes") == 2, "숫자 모음")
	var n2 := Titles.record_run({"farts": 0, "kills": 4200, "bosses": 0, "cleared": true, "taken": 50.0, "time": 300.0})
	ok("똥 청소부" in n2 and Titles.count("clears") == 1 and Titles.count("falls") == 1, "청소부 칭호")
	ok(Titles.record_run({"farts": 1, "kills": 1}).is_empty(), "새 칭호 없으면 빈 목록")
	ok(Titles.equipped() == "", "달기 전엔 없음")
	Titles.set_equipped("kill2")
	ok(Titles.equipped() == "", "못 얻은 칭호는 못 달아요")
	Titles.set_equipped("kill1")
	ok(Titles.equipped() == "kill1" and not Titles.current_fx().is_empty(), "칭호 달기")
	var r = Rules.new(1)
	r.set_hero("prince")
	var d0: float = r.bonus.dmg
	r.apply_title(Titles.current_fx(), Titles.power())
	ok(r.bonus.dmg > d0, "칭호 능력치")
	var r0 = Rules.new(1)
	r0.set_hero("prince")
	r0.apply_title(Titles.current_fx(), 0.0)
	ok(is_equal_approx(r0.bonus.dmg, d0), "title_power 0이면 능력치 없음")
	# 매일 미션: 같은 날은 같은 3개, 달성하면 똥전 한 번만, 날짜가 바뀌면 새로
	const Daily := preload("res://scripts/daily_missions.gd")
	Daily.fake_today = "2030-01-01"
	var td: Array = Daily.todays()
	ok(td.size() == 5 and td == Daily.todays(), "오늘의 미션 5개, 같은 날 같음")
	ok(Daily.claim(td[0]) == 0, "달성 전엔 못 받아요")
	var c0 := Save.survivor_coins()
	Daily.record({"farts": 500, "kills": 9000, "bosses": 12, "runs": 9, "minutes": 30})
	var got := Daily.claim(td[0])
	ok(got > 0 and Save.survivor_coins() == c0 + got and Daily.claim(td[0]) == 0, "한 번만 받아요")
	Daily.fake_today = "2030-01-02"
	ok(Daily.progress(Daily.todays()[0]) == 0 and not Daily.claimed(td[0]), "다음 날엔 0부터")
	# 2026-12-13 새 미션 8개: 세는 칸
	Daily.fake_today = "2030-02-01"
	Daily.record_run_extra({"hard": true, "hero": "prince", "stage": 0, "ranged": 30, "runefull_clear": true})
	Daily.record_run_extra({"hard": false, "hero": "rock", "stage": 2, "ranged": 25, "runefull_clear": false})
	Daily.record_run_extra({"hard": false, "hero": "rock", "stage": 2, "ranged": 0, "runefull_clear": false})
	Daily.bump("raids"); Daily.bump("outfit"); Daily.bump("rank")
	var byid := {}
	for m in Daily.POOL:
		byid[m.id] = m
	ok(Daily.progress(byid.d_hard) == 1 and Daily.progress(byid.d_runefull if byid.has("d_runefull") else byid.d_rune) == 1, "어려움·룬 풀장착 셈")
	ok(Daily.progress(byid.d_ranged) == 50 and Daily.done(byid.d_ranged), "원거리 처치 합산")
	ok(Daily.progress(byid.d_hero) == 2 and Daily.done(byid.d_hero), "영웅은 서로 다른 것만")
	ok(Daily.progress(byid.d_stage) == 2 and not Daily.done(byid.d_stage), "무대 2곳은 아직")
	ok(Daily.done(byid.d_raid) and Daily.done(byid.d_outfit) and Daily.done(byid.d_rank), "레이드·옷·순위표")
	var c1 := Save.survivor_coins()
	ok(Daily.claim(byid.d_raid) == Daily.reward(byid.d_raid) and Save.survivor_coins() == c1 + Daily.reward(byid.d_raid), "레이드 보상(배수 적용)")
	Daily.fake_today = "2030-02-02"
	ok(Daily.progress(byid.d_hero) == 0 and Daily.progress(byid.d_hard) == 0, "다음 날엔 0부터")
	for d in ["2030-03-01", "2030-03-02", "2030-03-03", "2030-03-04"]:
		Daily.fake_today = d
		ok(Daily.todays().size() == 5, "하루 5개 유지 " + d)
	Daily.fake_today = ""
	print("titles_test: ", "OK" if fails == 0 else "FAILED %d" % fails)
	quit(1 if fails > 0 else 0)
