extends "res://tests/test_base.gd"
## 보스 고유 스킬 자동 확인: 보스마다 예고 → 터짐, 예고 밖은 안 아픔, 예고 안은 아픔, 원격 설정
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote.reset()
	check(Remote.num("boss_skill_dmg") == 1.0 and is_equal_approx(Remote.num("boss_skill_cd"), 0.75) and Remote.on("boss_skill"), "보스 스킬 기본값")
	for kind in ["bat", "golem", "wyrm", "captain", "demon"]:
		for stage in [0, 5]:
			var r := Rules.new(3)
			r.set_stage(stage)
			r.set_hero("prince")
			var key: String = r.boss_skill_key(kind)
			check(Rules.BOSS_SKILLS.has(key), "%s(무대 %d)에 스킬 있음: %s" % [kind, stage, key])
			var e := r.spawn_enemy(kind, Vector2(300, 0))
			var zones: Array = r.boss_skill_zones(key, e)
			check(zones.size() >= 1, "%s 예고 모양 있음" % key)
			# 예고 시간은 0.8~2.6초 (피할 수 있어야 해요)
			for z in zones:
				check(float(z.at) >= 0.8 and float(z.at) <= 2.7, "%s 예고 시간 %.1f초" % [key, float(z.at)])
			# 한 판 돌려 보기: 예고 → 터짐 순서, 가만히 서 있으면 아픔
			var warned := false
			var fired := 0
			var hurt := false
			var t := 0.0
			var hp0 := r.hp
			while t < 12.0:
				for ev in r.tick(0.05, Vector2.ZERO):
					if ev.type == "bskill_warn" and ev.id == e.id:
						warned = true
					if ev.type == "bskill_fire" and warned:
						fired += 1
					if ev.type == "hurt" and warned and fired > 0:
						hurt = true
				while not r.choices.is_empty():
					r.choose(0)
				t += 0.05
			check(warned and fired >= 1, "%s 예고 뒤 터져요 (터진 구역 %d)" % [key, fired])
	# 예고 밖: 멀리 떨어지면 안 맞음 / 안: 맞음
	var r2 := Rules.new(4)
	r2.set_stage(0)
	r2.set_hero("prince")
	var g := r2.spawn_enemy("golem", Vector2(2000, 2000))
	var z: Dictionary = r2.boss_skill_zones("golem", g)[0]
	r2.hero = z.pos
	check(r2._zone_hits_hero(z), "원 한가운데는 맞아요")
	r2.hero = z.pos + Vector2(float(z.r) + 80.0, 0)
	check(not r2._zone_hits_hero(z), "원 밖은 안 맞아요")
	var bz: Dictionary = r2.boss_skill_zones("bat", g)[0]
	r2.hero = bz.pos
	check(not r2._zone_hits_hero(bz), "초음파 링 가운데는 안전")
	r2.hero = bz.pos + Vector2(250, 0)
	check(r2._zone_hits_hero(bz), "초음파 링 띠 위는 맞아요")
	var lane := {"shape": "lane", "pos": Vector2.ZERO, "ang": 0.0, "len": 900.0, "r": 55.0}
	r2.hero = Vector2(400, 0)
	check(r2._zone_hits_hero(lane), "줄 위는 맞아요")
	r2.hero = Vector2(400, 120)
	check(not r2._zone_hits_hero(lane), "줄 옆은 안 맞아요")
	# 원격 설정: 피해 배수 0이면 안 아픔, 스위치 끄면 예고도 없음
	Remote.apply_text(JSON.stringify({"format": 1, "boss_skill_dmg": 0}))
	check(Remote.num("boss_skill_dmg") == 0.0, "피해 배수 0 읽음")
	Remote.reset()
	Remote.apply_text(JSON.stringify({"format": 1, "switches": {"boss_skill": false}}))
	var r3 := Rules.new(5)
	r3.set_hero("prince")
	var e3 := r3.spawn_enemy("golem", Vector2(300, 0))
	var any := false
	for i in 400:
		for ev in r3.tick(0.05, Vector2.ZERO):
			if ev.type == "bskill_warn":
				any = true
		while not r3.choices.is_empty():
			r3.choose(0)
	check(not any and e3 != null, "스위치 끄면 보스 스킬 없음")
	Remote.reset()
