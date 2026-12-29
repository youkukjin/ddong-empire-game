extends "res://tests/test_base.gd"
## 합체 필살기 확인: 16가지가 영웅 스킬에 맞고, 두 스킬을 모으면 터지고, 간격·보스 제한·카드 알림이 맞는지.
## 실행: godot --headless --path . -s tests/combo_test.gd
const Combos := preload("res://scripts/combos.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _fight(hid: String, c: Dictionary) -> Rules:
	var r := Rules.new(5)
	r.set_hero(hid)
	r.hp = 1e9
	r.max_hp = 1e9
	r.weapons = {String(c.a): 2, String(c.b): 3}
	return r


func _run() -> void:
	Save.path = "user://combo_test.cfg"
	DirAccess.remove_absolute(Save.path)
	check(Combos.LIST.size() == 16, "합체 16가지")
	var per := {}
	for c in Combos.LIST:
		per[c.hero] = int(per.get(c.hero, 0)) + 1
		var kit: Array = Rules.kit_of(String(c.hero))
		check(kit.has(c.a) and kit.has(c.b) and c.a != c.b, "%s: 두 스킬이 영웅 것" % c.id)
		check(["blast", "pull", "freeze", "rain"].has(c.kind) and ["ball", "spike", "box", "drop"].has(c.shape), "%s: 모양 값" % c.id)
	check(per.size() == 8 and per.values().all(func(n): return n == 2), "영웅 8명 모두 2개씩")
	for c in Combos.LIST:
		var r := _fight(String(c.hero), c)
		for i in 8:
			var e := r.spawn_enemy("warrior", r.hero + Vector2(200 + i * 20, 0))
			e.hp = 3000.0
		var evs: Array = []
		for i in 12:
			evs.append_array(r.tick(0.1, Vector2.ZERO))
		var fired := evs.filter(func(e): return e.type == "combo" and e.id == c.id)
		check(fired.size() == 1 and fired[0].first and fired[0].hit >= 4, "%s: 두 스킬을 가지면 바로 터져요 (%s)" % [c.id, str(fired.map(func(e): return e.hit))])
		check(r.enemies.filter(func(e): return e.hp > 0.0 and e.hp < 3000.0).size() + r.kills >= 4, "%s: 적이 맞았어요" % c.id)
	# 간격: 22초 뒤 또
	var c0: Dictionary = Combos.LIST[0]
	var r2 := _fight(String(c0.hero), c0)
	var n := 0
	for i in 300:
		n += r2.tick(0.1, Vector2.ZERO).filter(func(e): return e.type == "combo").size()
	check(n == 2, "30초 동안 2번(바로 + 22초 뒤): %d" % n)
	# 하나만 가지면 안 터져요
	var r3 := Rules.new(5)
	r3.set_hero(String(c0.hero))
	r3.hp = 1e9
	r3.max_hp = 1e9
	r3.weapons = {String(c0.a): 5}
	var m := 0
	for i in 100:
		m += r3.tick(0.1, Vector2.ZERO).filter(func(e): return e.type == "combo").size()
	check(m == 0, "스킬 하나만으로는 합체가 안 나와요")
	# 보스는 최대 체력의 3%까지
	var r4 := _fight(String(c0.hero), c0)
	var b := r4.spawn_enemy("golem", r4.hero + Vector2(150, 0))
	b.hp = 1000000.0
	b.max_hp = 1000000.0
	var before := float(b.hp)
	for i in 8:
		r4.tick(0.1, Vector2.ZERO)
	check(before - float(b.hp) <= 1000000.0 * 0.03 + 1.0, "보스는 3%%까지만: %d" % int(before - float(b.hp)))
	# 카드 알림
	var r5 := Rules.new(5)
	r5.set_hero(String(c0.hero))
	r5.weapons = {String(c0.a): 1}
	r5.passives = {}
	var hinted := false
	for t in 40:
		for ch in r5.make_choices():
			if ch.kind == "weapon" and ch.id == c0.b and String(ch.desc).find("합체 필살기") >= 0:
				hinted = true
	check(hinted, "짝 스킬 카드에 합체 알림")
	# 끄기
	Remote.cache_path = "user://test_remote_combo.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	check(Remote.apply_text('{"format":1,"switches":{"combos":false}}'), "설정 적용")
	var r6 := _fight(String(c0.hero), c0)
	var q := 0
	for i in 20:
		q += r6.tick(0.1, Vector2.ZERO).filter(func(e): return e.type == "combo").size()
	check(q == 0, "switches.combos 를 끄면 안 나와요")
	check(Combos.mark_seen("kid_cannon") and not Combos.mark_seen("kid_cannon") and Combos.seen_count() == 1, "처음 본 합체는 한 번만 기록")
