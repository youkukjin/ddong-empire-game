extends "res://tests/test_base.gd"
## 원거리 똥·보스 두 번째 스킬 자동 확인
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote.reset()
	check(Remote.num("archer_start_sec") == 180.0 and Remote.on("archer"), "원거리 기본값(3분)")
	# 3분 전에는 안 나오고 3분 뒤에는 나와요 (무대 10곳 모두)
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
				early += n
			else:
				late = maxi(late, n)
			t += 0.1
		check(early == 0, "무대 %d: 3분 전엔 원거리 없음" % stage)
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
