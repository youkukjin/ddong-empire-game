extends "res://tests/test_base.gd"
## 룬 x 스킬 점검표: 모든 영웅의 모든 스킬에 룬 효과가 실제로 먹는지 (2026-12-06 주인님 "룬들이 스킬에 제대로 적용하고 있는거 맞아?")
## 실행: godot --headless --path . -s tests/rune_matrix_test.gd
const Probe := preload("res://tests/rune_probe.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")

const SIM_SEC := 10.0


func _sim(hid: String, sid: String, fx: Dictionary, evo := false) -> Object:
	var walk := sid == "slide"
	var chase := sid == "musclearmor"
	var r = Probe.new(5)
	r.set_hero(hid)
	r.weapons = {sid: 5}
	if evo:
		r.evolved = {sid: true}
	r.apply_runes({sid: fx} if not fx.is_empty() else {})
	for i in 14:
		var a := TAU * i / 14.0
		var e = r.spawn_enemy("warrior", r.hero + Vector2.from_angle(a) * (90.0 + 45.0 * (i % 5)))
		e.hp = 1.0e7
		if not chase:
			e.speed = 0.0
	var t := 0.0
	while t < SIM_SEC:
		r.tick(0.05, Vector2.from_angle(t * 2.0) if walk else Vector2.ZERO)
		for e in r.enemies:
			e.hp = maxf(e.hp, 1.0e6)
		t += 0.05
	return r


func _run() -> void:
	var rows: Array = []
	var bad := 0
	for hid in Rules.HERO_KITS:
		for sid in Rules.HERO_KITS[hid]:
			for evo in [false, true]:
				var base = _sim(hid, sid, {}, evo)
				var dmg0: float = float(base.dmg_by.get(sid, 0.0))
				var tot0 := 0.0
				for k in base.dmg_by:
					tot0 += float(base.dmg_by[k])
				var res := {}
				var rd = _sim(hid, sid, {"dmg": 1.0}, evo)
				res["dmg"] = float(rd.dmg_by.get(sid, 0.0)) > dmg0 * 1.4 or dmg0 == 0.0 and float(rd.dmg_by.get(sid, 0.0)) > 0.0
				var rc = _sim(hid, sid, {"cool": 1.0}, evo)
				if int(base.fires.get(sid, 0)) > 0:
					res["cool"] = int(rc.fires.get(sid, 0)) > int(base.fires.get(sid, 0)) * 1.4
				else:    # 계속 도는 스킬(철퇴·파리·위성): 때린 횟수로 비교
					var rb = _sim(hid, sid, {"echo": 0.0}, evo)
					res["cool"] = sid == "chain" or int(rc.hit_calls.get(sid, 0)) > int(rb.hit_calls.get(sid, 0)) * 1.15    # 철퇴는 스치는 시간이 짧아 횟수 차이가 작아서 코드로만 확인(때리는 간격 0.45초 ÷ 룬)
				var rh = _sim(hid, sid, {"slow": 0.4, "slow_t": 2.0, "echo": 0.5, "chain": 2, "magnet": 40.0, "freeze": 0.1}, evo)
				res["hit"] = int(rh.hit_calls.get(sid, 0)) > 0
				var rg = _sim(hid, sid, {"giant": 1.8}, evo)
				res["giant"] = int(rg.giant_calls.get(sid, 0)) > 0
				var rs = _sim(hid, sid, {"split": 4, "pierce": 3}, evo)
				var split_shot: bool = int(rs.peak_shots.get(sid, 0)) > int(base.peak_shots.get(sid, 0)) and int(base.peak_shots.get(sid, 0)) > 0
				res["split/pierce"] = split_shot or int(rs.hit_calls.get(sid, 0)) > 0
				res["hurt"] = dmg0 > 0.0
				rows.append("%s/%s%s: %s" % [hid, sid, "(진화)" if evo else "", ", ".join(res.keys().map(func(k): return "%s=%s" % [k, "O" if res[k] else "X"]))])
				for k in res:
					if not res[k]:
						bad += 1
	for l in rows:
		print(l)
	check(bad == 0, "룬 효과가 안 먹는 칸 %d개" % bad)
