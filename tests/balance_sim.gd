extends SceneTree
## 밸런스 점검용 시뮬레이션 (개발용, 자동 확인 아님). 간단한 봇이 한 판을 돌려 클리어율·버틴 시간·똥전을 재요.
## 봇: 가까운 적에게서 도망, 아니면 구슬 쪽으로. 카드는 무작위. 사람보다 서툴러요(기준선).
## 실행: godot --headless --path . -s tests/balance_sim.gd -- hero=kid stage=0 hlv=1 slv=0 seeds=20
## hard=0/1/2(일반/어려움/지옥), hstar·sstar=초월 ★. hero/stage 는 all 가능. hlv=캐릭터 Lv, slv=스킬 강화 Lv

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Save := preload("res://scripts/save_data.gd")


func _initialize() -> void:
	Save.path = "user://sim_save.cfg"
	# 실제 폰이 받는 원격 설정 파일 값으로 재요 (config/remote_config.json)
	var f := FileAccess.open("res://config/remote_config.json", FileAccess.READ)
	if f:
		Remote.apply_text(f.get_as_text())
	_main.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


## 카드 고르기: smart=1이면 진화 > 무기 > 특성 > 능력치 > 똥전 (사람이 대체로 하는 선택), 0이면 무작위
func _pick(r) -> int:
	if _arg("smart", "1") == "0":
		return r.rng.randi() % r.choices.size()
	var rank := {"evolve": 0, "weapon": 1, "trait": 2, "passive": 3, "coins": 4}
	var best := 0
	var bv := 99
	for i in r.choices.size():
		var v: int = rank.get(String(r.choices[i].kind), 5)
		if v < bv:
			bv = v
			best = i
	return best


func _run(hid: String, st: int, hlv: int, slv: int, sd: int, limit: float) -> Dictionary:
	var r := Rules.new(1000 + sd)
	r.set_stage(st)
	r.set_hard(_arg("hard", "0") != "0", _arg("hard", "0") == "2")    # hard=1 어려움, hard=2 지옥
	r.set_hero(hid)
	r.apply_hero_level(hlv)
	r.apply_hero_star(int(_arg("hstar", "0")))    # 캐릭터 초월 ★ (2026-12-13)
	var sk := {}
	var sks := {}
	for sid in Rules.kit_of(hid):
		sk[sid] = slv
		sks[sid] = int(_arg("sstar", "0"))    # 스킬 초월 ★
	r.apply_skill_levels(sk, sks)
	if _arg("raid", "") != "":    # raid=mutant / octo: 레이드 보스 한 판
		r.start_raid(_arg("raid", ""))
	var t := 0.0
	var dt := 1.0 / 20.0
	while t < limit and r.outcome() == Rules.Outcome.ONGOING and not (r.boss_defeated and _arg("endless", "0") == "0"):
		t += dt
		var mv := Vector2.ZERO
		for e in r.enemies:
			var d: Vector2 = r.hero - e.pos
			var l := d.length()
			var rad := 260.0 if e.boss else 200.0
			if l < rad and l > 0.1:
				mv += d / l * (rad - l) / rad * (2.0 if e.boss else 1.0)
		if mv.length() < 0.2:
			var best := 1.0e9
			var tgt := Vector2.ZERO
			for g in r.gems:
				var dd: float = (g.pos - r.hero).length()
				if dd < best:
					best = dd
					tgt = g.pos
			if best < 500.0:
				mv = (tgt - r.hero).normalized() * 0.8
			else:
				mv = (-r.hero).normalized() * 0.4
		# 벽에 붙으면 가운데로
		if r.hero.length() > 700.0:
			mv += -r.hero.normalized() * 0.8
		r.tick(dt, mv.limit_length(1.0))
		var guard := 0
		while not r.choices.is_empty() and guard < 5:
			r.choose(_pick(r))
			guard += 1
	var won: bool = r.boss_defeated or r.raid_won
	var b: Dictionary = r.boss()
	if _arg("verbose", "0") == "1":
		print("  seed %d: won=%s t=%d hp=%d/%d boss=%s lv=%d" % [sd, won, t, r.hp, r.max_hp, ("%d/%d" % [b.hp, b.max_hp]) if not b.is_empty() else "-", r.level])
	return {"won": won, "t": t, "coins": r.earned_coins(), "kills": r.kills, "lv": r.level, "muscle": r.muscle_lv.values() if "muscle_lv" in r else [0, 0, 0, 0], "base": float(r.coins_before_endless) if won else 0.0, "cm": float(Rules.STAGES[st].get("coin", 1.0))}


func _main() -> void:
	if _arg("ehp", "") != "":
		Remote._data["enemy_hp_mult"] = float(_arg("ehp", "1.2"))
	var hs := _arg("hero", "kid")
	var ss := _arg("stage", "0")
	var hlv := int(_arg("hlv", "1"))
	var slv := int(_arg("slv", "0"))
	var seeds := int(_arg("seeds", "12"))
	var limit := float(_arg("limit", "300"))
	var heroes: Array = Rules.HEROES.keys() if hs == "all" else [hs]
	var stages: Array = range(Rules.STAGES.size()) if ss == "all" else [int(ss)]
	for hid in heroes:
		for st in stages:
			var w := 0
			var tt := 0.0
			var cc := 0.0
			var kk := 0.0
			var wb := 0.0
			var cm := 1.0
			var ms := [0.0, 0.0, 0.0, 0.0]    # 똥건 근육 단계 평균 (팔·다리·배·머리)
			for sd in seeds:
				var o := _run(hid, st, hlv, slv, sd, limit)
				w += 1 if o.won else 0
				tt += o.t
				cc += o.coins
				kk += o.kills
				wb += o.base
				cm = o.cm
				for mi in 4:
					ms[mi] += float(o.muscle[mi]) / seeds
			if hid == "ddonggun":
				print("  근육 팔 %.1f 다리 %.1f 배 %.1f 머리 %.1f = 모두 %.1f번" % (ms + [ms[0] + ms[1] + ms[2] + ms[3]]))
			print("%s st%d hlv%d slv%d: win %d%% time %ds kills %d coins %d | win-base %d (x%.2f = %d)" % [hid, st + 1, hlv, slv, 100 * w / seeds, tt / seeds, kk / seeds, cc / seeds, (wb / w) if w > 0 else 0, cm, (wb / w * cm) if w > 0 else 0])
	quit(0)
