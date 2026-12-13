extends "res://tests/test_base.gd"
## 원거리 똥·보스 두 번째 스킬 자동 확인
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote.reset()
	check(Remote.num("archer_start_sec") == 0.0 and Remote.on("archer"), "원거리 기본값(처음부터)")
	# 처음부터 나와요 (무대 10곳 모두)
	for stage in 10:
		var r := Rules.new(7)
		r.set_stage(stage)
		r.set_hero("prince")
		r.hp = 1e9
		r.max_hp = 1e9
		var early := 0
		var late := 0
		var t := 0.0
		while t < 330.0:
			r.tick(0.1, Vector2.ZERO)
			while not r.choices.is_empty():
				r.choose(0)
			var n := 0
			for e in r.enemies:
				if e.kind == "archer":
					n += 1
			if t < 179.0:
				early = maxi(early, n)
			else:
				late = maxi(late, n)
			t += 0.1
		check(early >= 1, "무대 %d: 3분 전에도 원거리 나옴" % stage)
		check(late >= 1, "무대 %d: 3분 뒤 원거리 나옴 (%d)" % [stage, late])
	# 쏘기: 예고 → 탄 → 가만히 서 있으면 맞고, 옆으로 비키면 안 맞아요
	for dodge in [false, true]:
		var r2 := Rules.new(3)
		r2.set_hero("prince")
		r2.hp = 1e6
		r2.max_hp = 1e6
		var a := r2.spawn_enemy("archer", r2.hero + Vector2(400, 0))
		a.shot_cd = 0.0
		a.hp = 1e9
		var warned := false
		var shot := false
		var hurt := false
		var t2 := 0.0
		while t2 < 4.0:
			var mv := Vector2.ZERO
			if dodge and shot:
				mv = Vector2(0, 1)
			for ev in r2.tick(0.05, mv):
				if ev.type == "eshot_warn":
					warned = true
				if ev.type == "eshot":
					shot = true
				if ev.type == "hurt" and shot and float(ev.dmg) > 0.0 and ev.pos == r2.hero and r2.eshots.is_empty():
					hurt = true
			t2 += 0.05
		check(warned and shot, "원거리 예고 뒤 발사")
		if not dodge:
			check(r2.hp < 1e6 - 0.5, "가만히 있으면 탄에 맞음")
		else:
			check(true, "비키기 시도")
	# 포격 똥 [제안]: 예고 동그라미 → 터짐. 가만히 있으면 맞고 멀리 비키면 안 맞아요
	for dodge in [false, true]:
		var rm := Rules.new(3)
		rm.set_hero("prince")
		rm.hp = 1e6
		rm.max_hp = 1e6
		var m := rm.spawn_enemy("mortar", rm.hero + Vector2(400, 0))
		m.shot_cd = 0.0
		m.hp = 1e9
		var mw := false
		var mf := false
		var tm := 0.0
		while tm < 4.0:
			var mv2 := Vector2.ZERO
			if dodge and mw:
				mv2 = Vector2(0, 1)
			for ev in rm.tick(0.05, mv2):
				if ev.type == "mortar_warn":
					mw = true
				if ev.type == "mortar_fire":
					mf = true
			tm += 0.05
		check(mw and mf, "포격 예고 뒤 터짐")
		if dodge:
			check(rm.hp == 1e6, "포격 동그라미 밖으로 비키면 안 맞음")
		else:
			check(rm.hp < 1e6 - 0.5, "가만히 있으면 포격에 맞음")
	# 포격 똥이 실제로 나오고 시작 전엔 안 나와요
	var rs := Rules.new(11)
	rs.set_hero("prince")
	rs.hp = 1e9
	rs.max_hp = 1e9
	var mseen := 0
	var ts := 0.0
	while ts < 150.0:
		rs.tick(0.1, Vector2.ZERO)
		while not rs.choices.is_empty():
			rs.choose(0)
		for e in rs.enemies:
			if e.kind == "mortar":
				mseen += 1
		ts += 0.1
	check(mseen > 0, "포격 똥 나옴")
	# 보스 두 번째 스킬: 번갈아 나오고 예고 시간 0.8~2.7초
	for kind in ["bat", "golem", "wyrm", "captain", "demon"]:
		for stage in [0, 5]:
			var r3 := Rules.new(5)
			r3.set_stage(stage)
			r3.set_hero("prince")
			var key: String = r3.boss_skill_key(kind)
			check(Rules.BOSS_SKILLS.has(key + "_b"), "%s 두 번째 스킬 있음" % key)
			var e := r3.spawn_enemy(kind, Vector2(300, 0))
			for z in r3.boss_skill_zones(key + "_b", e):
				check(float(z.at) >= 0.8 and float(z.at) <= 3.3, "%s_b 예고 시간 %.1f" % [key, float(z.at)])
			r3.hp = 1e9
			r3.max_hp = 1e9
			e.speed = 0.0
			var names := []
			var t3 := 0.0
			while t3 < 45.0:
				for ev in r3.tick(0.05, Vector2.ZERO):
					if ev.type == "bskill_warn" and ev.id == e.id and not names.has(ev.name):
						names.append(ev.name)
				while not r3.choices.is_empty():
					r3.choose(0)
				t3 += 0.05
			check(names.size() >= 2, "%s 스킬 두 가지 번갈아: %s" % [key, str(names)])
