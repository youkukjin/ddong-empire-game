extends SceneTree
## 후반 전투 규칙 계산 비용 측정 (개발용). 실행: godot --headless -s tests/perf_sim.gd -- hero=kid stage=9 hlv=50 slv=20 limit=300
## 한 틱(1/20초)에 규칙 계산이 몇 ms 걸리는지, 적이 몇 마리일 때인지 재요. (그림 비용은 안 들어가요)
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Save := preload("res://scripts/save_data.gd")

func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def

func _initialize() -> void:
	Save.path = "user://perf_save.cfg"
	var f := FileAccess.open("res://config/remote_config.json", FileAccess.READ)
	if f:
		Remote.apply_text(f.get_as_text())
	_main.call_deferred()

func _main() -> void:
	var r := Rules.new(1234)
	r.set_stage(int(_arg("stage", "9")))
	r.set_hard(_arg("hard", "0") != "0", _arg("hard", "0") == "2")
	r.set_hero(_arg("hero", "kid"))
	r.apply_hero_level(int(_arg("hlv", "50")))
	var sk := {}
	for sid in Rules.kit_of(_arg("hero", "kid")):
		sk[sid] = int(_arg("slv", "20"))
	r.apply_skill_levels(sk, {})
	var limit := float(_arg("limit", "300"))
	var dt := 0.05
	var t := 0.0
	var worst := 0.0
	var sum := 0.0
	var n := 0
	var maxe := 0
	var bucket := {}
	while t < limit and r.outcome() == Rules.Outcome.ONGOING:
		t += dt
		r.hp = r.max_hp    # 안 죽게 (후반 상황을 보려고)
		var mv := Vector2(cos(t * 0.7), sin(t * 0.5)) * 0.8
		var t0 := Time.get_ticks_usec()
		r.tick(dt, mv)
		var us := float(Time.get_ticks_usec() - t0)
		sum += us; n += 1
		worst = maxf(worst, us)
		maxe = maxi(maxe, r.enemies.size())
		var k := int(t / 30.0)
		var b: Array = bucket.get(k, [0.0, 0, 0, 0.0])
		b[0] += us; b[1] += 1; b[2] = maxi(b[2], r.enemies.size()); b[3] = maxf(b[3], us)
		bucket[k] = b
		var guard := 0
		while not r.choices.is_empty() and guard < 5:
			r.choose(0); guard += 1
	for k in bucket:
		var b: Array = bucket[k]
		print("t=%3ds avg=%.2fms worst=%.2fms enemies<=%d shots=%d" % [k * 30, b[0] / b[1] / 1000.0, b[3] / 1000.0, b[2], r.shots.size()])
	print("전체 평균 %.2fms 최악 %.2fms 적 최대 %d" % [sum / n / 1000.0, worst / 1000.0, maxe])
	quit()
