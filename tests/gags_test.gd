extends SceneTree
## 개그 7가지 확인: godot --headless --path . -s tests/gags_test.gd
const Gags := preload("res://scripts/gags.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var fails := 0


func ok(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)


func _initialize() -> void:
	ok(Gags.on(), "개그 스위치 기본 켜짐")
	for h in Rules.HEROES:
		ok(Gags.DEATH_LINES.has(h) and Gags.LEVEL_LINES.has(h), "영웅 대사 있음 " + h)
		ok(Gags.death_line(h) != "" and Gags.level_line(h) != "", "대사 비지 않음 " + h)
	for k in ["bat", "golem", "wyrm", "captain", "demon", "final"]:
		ok(Gags.boss_quip(k) != "", "보스 한마디 " + k)
	ok(Gags.with_commas(3000) == "3,000" and Gags.with_commas(12) == "12", "쉼표")
	var t: Array = Gags.titles({"farts": 3000, "kills": 10, "taken": 5.0, "time": 100.0, "level": 3, "cleared": false})
	ok(t.size() >= 1 and t.size() <= 2 and "방귀 3,000번 뀐 자" in t, "방귀 칭호 " + str(t))
	ok(Gags.titles({}).size() >= 1, "기본 칭호")
	# 방귀에 맞은 졸개가 뱅글: 그림용 값만 바뀌고 체력 계산은 그대로
	var r = Rules.new(1)
	r.hero_id = "gassy"
	var e: Dictionary = r.spawn_enemy("brute", r.hero + Vector2(60, 0))
	var hp0: float = e.hp
	r.fart_blast()
	ok(float(e.get("spin_t", 0.0)) > 0.0, "방귀에 맞은 졸개가 뱅글")
	ok(e.hp < hp0, "방귀 피해는 그대로")
	r.tick(0.5, Vector2.ZERO)
	ok(float(e.get("spin_t", 1.0)) < Rules.SPIN_TIME, "뱅글 시간이 줄어요")
	# 새 개그 8가지(2026-12-11)
	ok(Gags.more(), "새 개그 스위치 기본 켜짐")
	for h in Rules.HEROES:
		ok(Gags.fart_line(h) != "", "방귀 변명 " + h)
	for k in ["bat", "golem", "wyrm", "captain", "demon", "final", "mutant", "octo", "zzz"]:
		ok(Gags.boss_defeat_line(k) != "", "보스 마지막 말 " + k)
	ok(Gags.FUNNY_TIPS.size() >= 5 and Gags.MINUTE_LINES.size() == 4, "웃긴 도움말·1분 한마디")
	print("gags_test: ", "OK" if fails == 0 else "FAILED %d" % fails)
	quit(1 if fails > 0 else 0)
