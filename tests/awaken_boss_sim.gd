extends SceneTree
## 각성이 보스 체력을 몇 % 깎는지 재는 시뮬레이션 (개발용, 자동 확인 아님).
## 영웅 Lv50·스킬 Lv20 상태로 보스(무대 1 대마왕)를 곁에 두고, 평소 7초 → 각성 7초 동안 보스가 입은 피해를 재요.
## 실행: godot --headless --path . -s tests/awaken_boss_sim.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Save := preload("res://scripts/save_data.gd")


func _initialize() -> void:
	Save.path = "user://sim_save.cfg"
	_main.call_deferred()


func _main() -> void:
	print("영웅: 처음 0.5초 / 각성 7초 합 / 평소 7초(각성 직전 7초) — 보스 체력 %")
	for hid in Rules.HEROES:
		var burst := 0.0
		var total := 0.0
		var base := 0.0
		var seeds := 4
		var real_hp := 1.0
		for sd in seeds:
			var r := Rules.new(300 + sd)
			r.set_stage(0)
			r.set_hero(hid)
			r.apply_hero_level(50)
			var sk := {}
			for sid in Rules.kit_of(hid):
				sk[sid] = 20
			r.apply_skill_levels(sk)
			var b := r.spawn_enemy("demon", r.hero + Vector2(200, 0))
			real_hp = float(b.max_hp)
			b.hp = 1.0e9
			var t := 0.0
			var ang := 0.0
			var hp0 := 0.0
			var phase := 0
			var at7 := 0.0
			var n0 := 0.0
			while t < 14.0:
				var dt := 1.0 / 20.0
				t += dt
				r.hp = r.max_hp
				b.dmg = 0.0
				if phase == 0 and t >= 7.0:
					phase = 1
					n0 = 1.0e9 - float(b.hp)
					hp0 = n0
					r.god_gauge = 1.0
					r.awaken()
				var ev := r.tick(dt, Vector2.ZERO)
				while not r.choices.is_empty():
					r.choose(r.rng.randi() % r.choices.size())
				if phase == 1 and absf(t - 7.5) < dt * 0.5:
					burst += 1.0e9 - float(b.hp) - hp0
				if phase == 1 and absf(t - 14.0) < dt * 0.5:
					total += 1.0e9 - float(b.hp) - hp0
					base += n0
		print("%s: 보스체력 %d | 0.5초 %.1f%% | 각성7초 %.1f%% | 평소7초 %.1f%%" % [hid, int(real_hp), burst / seeds / real_hp * 100.0, total / seeds / real_hp * 100.0, base / seeds / real_hp * 100.0])
	quit(0)
