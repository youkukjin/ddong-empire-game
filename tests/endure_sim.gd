extends "res://tests/balance_sim.gd"
## 똥건 "참았다가 한 방!" 균형 재기 (개발용).
## mode=real(게임 규칙 그대로) / base(예전 근육 게이지 흉내) / endure(숫자를 바꿔 보는 흉내). style=flee(도망 잘 침) / brave(가까이 붙음)
var F := func(n, d): return float(_arg(n, str(d)))

func _one(st: int, hlv: int, slv: int, sd: int, endure: bool, brave: bool) -> Dictionary:
	var r := Rules.new(1000 + sd)
	r.set_stage(st)
	r.set_hero("ddonggun")
	r.apply_hero_level(hlv)
	var sk := {}
	for sid in Rules.kit_of("ddonggun"):
		sk[sid] = slv
	r.apply_skill_levels(sk, {})
	var hit0: float = F.call("hit", 0.08)
	var hitk: float = F.call("hitk", 0.8)
	var near: float = F.call("near", 0.01)
	var dmg: float = F.call("dmg", 200)
	var reach: float = F.call("reach", 330)
	var half: float = F.call("half", 95)
	var lock: float = F.call("lock", 3)
	var mode := _arg("mode", "real")
	var m_old := 0.0    # 예전 근육 게이지 (base)
	var g := 0.0
	var gl := 0.0
	var lk := 0.0
	var t := 0.0
	var dt := 0.05
	var o := {"hurts": [], "bursts": [], "taken": 0.0, "mus": 0.0, "near": 0.0, "lost": 0.0, "bh": 0, "bk": 0, "ghit": 0.0, "gnear": 0.0, "bt": 0.0, "bd": 0.0, "bl": 0.0, "be": 0.0}
	var prev := {}
	while t < 330.0 and r.outcome() == Rules.Outcome.ONGOING and not r.boss_defeated:
		t += dt
		var mv := Vector2.ZERO
		var nearest := 1e9
		for e in r.enemies:
			var d: Vector2 = r.hero - e.pos
			var l := d.length()
			nearest = minf(nearest, l - float(e.radius))
			var rad := (260.0 if e.boss else 200.0) * (0.55 if brave else 1.0)
			if l < rad and l > 0.1:
				mv += d / l * (rad - l) / rad * (2.0 if e.boss else 1.0)
		if mv.length() < 0.2:
			var best := 500.0
			var tgt := Vector2.INF
			for q in r.gems:
				var dd: float = (q.pos - r.hero).length()
				if dd < best:
					best = dd
					tgt = q.pos
			mv = (tgt - r.hero).normalized() * 0.8 if tgt != Vector2.INF else (-r.hero).normalized() * 0.4
		if r.hero.length() > 700.0:
			mv += -r.hero.normalized() * 0.8
		var before := 0.0
		for k in r.dmg_by:
			before += r.dmg_by[k]
		if mode != "real":
			r.endure = 0.0
			r.endure_lock = 9.0
		var k0: int = r.kills
		if mode == "base":
			r.bonus.dmg *= 1.0 + m_old
			r.bonus.area *= 1.0 + m_old * 0.5
		var m0 := m_old
		var ev: Array = r.tick(dt, mv.limit_length(1.0))
		if mode == "base":
			r.bonus.dmg /= 1.0 + m_old
			r.bonus.area /= 1.0 + m_old * 0.5
			m_old = minf(m_old + 0.004 * (r.kills - k0), 0.2)
		var after := 0.0
		for k in r.dmg_by:
			after += r.dmg_by[k]
		o.lost += (after - before) * (1.0 - 1.0 / (1.0 + m0))
		o.mus += m0 * dt
		if nearest < 110.0:
			o.near += dt
		lk -= dt
		if endure:
			if nearest < 110.0 and lk <= 0.0:
				g += near * dt
				o.gnear += near * dt
		var bossy := false
		for e in r.enemies:
			bossy = bossy or e.boss
		if bossy:
			o.bt += dt
		for x in ev:
			if x.type == "hit" and x.boss:
				o.bd += float(x.dmg)
				o.bl += float(x.dmg) * (1.0 - 1.0 / (1.0 + m0))
			if x.type == "endure":
				o.bursts.append(t)
				o.bh += x.hits.size()
				o.bk += x.hits.filter(func(h): return h.dead).size()
			if x.type == "hurt":
				m_old = maxf(m_old - 0.03, 0.0)
				o.hurts.append(t)
				o.taken += float(x.dmg) / r.max_hp
				if endure and lk <= 0.0:
					var a: float = hit0 + hitk * float(x.dmg) / r.max_hp
					g += a
					o.ghit += a
		if endure and g >= 1.0 and nearest < 220.0:
			g = 0.0
			lk = lock
			o.bursts.append(t)
			r.invuln = maxf(r.invuln, 0.9)
			var e2: Array = []
			r._src = "endure"
			var dir: Vector2 = r.facing
			if _arg("aim", "crowd") == "crowd":    # 적이 제일 많은 쪽 (보스는 6마리로 쳐요)
				var bestn := -1
				for k in 16:
					var dv := Vector2.from_angle(TAU * k / 16.0)
					var c := 0
					for e in r.enemies:
						var to: Vector2 = e.pos - r.hero
						if to.dot(dv) > -40.0 and to.dot(dv) < reach and absf(to.dot(dv.orthogonal())) < half + e.radius:
							c += 6 if e.boss else 1
					if c > bestn:
						bestn = c
						dir = dv
			for e in r.enemies.duplicate():
				var to: Vector2 = e.pos - r.hero
				var al := to.dot(dir)
				if e.hp > 0.0 and al > -40.0 and al < reach and absf(to.dot(dir.orthogonal())) < half + e.radius:
					o.bh += 1
					r.damage(e, (dmg + F.call("lvd", 14) * r.level) * (F.call("bossx", 1) if e.boss else 1.0), e2, 0.0 if e.boss else 260.0)
					if e.hp <= 0.0:
						o.bk += 1
			for x in e2:
				if x.type == "hit" and x.boss:
					o.bd += float(x.dmg)
					o.be += float(x.dmg)
		var guard := 0
		while not r.choices.is_empty() and guard < 5:
			r.choose(_pick(r))
			guard += 1
	o["t"] = t
	o["won"] = r.boss_defeated
	o["total"] = 0.0
	for k in r.dmg_by:
		o.total += r.dmg_by[k]
	o["edmg"] = r.dmg_by.get("endure", 0.0)
	o["mult"] = r.damage_mult()
	return o

func _main() -> void:
	var st := int(_arg("stage", "0"))
	var hlv := int(_arg("hlv", "1"))
	var slv := int(_arg("slv", "0"))
	var n := int(_arg("seeds", "8"))
	for brave in [false, true]:
		var s := {}
		var gaps := []
		var bg := []
		for sd in n:
			var o := _one(st, hlv, slv, sd, _arg("mode", "real") == "endure", brave)
			for k in ["taken", "mus", "near", "lost", "bh", "bk", "ghit", "gnear", "t", "total", "edmg", "bt", "bd", "bl", "be"]:
				s[k] = s.get(k, 0.0) + float(o[k]) / n
			s["won"] = s.get("won", 0) + int(o.won)
			s["h"] = s.get("h", 0.0) + float(o.hurts.size()) / n
			s["b"] = s.get("b", 0.0) + float(o.bursts.size()) / n
			for i in range(1, o.hurts.size()):
				gaps.append(o.hurts[i] - o.hurts[i - 1])
			for i in range(1, o.bursts.size()):
				bg.append(o.bursts[i] - o.bursts[i - 1])
		gaps.sort()
		bg.sort()
		print("RES %s st%d h%d s%d %s | t %d won %d/%d hurts %.1f gapmed %.1f taken/hit %.3f near%% %d avgmus %.3f dmg/s %d lost/s %.1f | bursts %.1f gap %.0f hit %.1f kill %.1f edmg/burst %d share %.3f ghit %.2f gnear %.2f | bosst %d bossdps %d bosslost %.1f bossendure/s %.1f" % [_arg("mode", "real"), st + 1, hlv, slv, "brave" if brave else "flee", s.t, s.won, n, s.h, gaps[gaps.size() / 2], s.taken / maxf(s.h, 1), 100 * s.near / s.t, s.mus / s.t, s.total / s.t, s.lost / s.t, s.b, bg[bg.size() / 2] if bg else 0.0, s.bh / maxf(s.b, 0.01), s.bk / maxf(s.b, 0.01), s.edmg / maxf(s.b, 0.01), s.edmg / s.total, s.ghit, s.gnear, s.bt, s.bd / maxf(s.bt, 1), s.bl / maxf(s.bt, 1), s.be / maxf(s.bt, 1)])
	quit()
