extends SceneTree
## 레이드 보스 체력 정할 때 쓴 시뮬레이션 (개발용, 자동 확인 아님).
## 가장 강하게 키운 똥(캐릭터 Lv50, 스킬 강화 Lv20, 장비·룬 없음)이 5분 동안 보스에게 주는 피해를 재요.
## 쓰러지지 않게 두고(체력 무한), 원을 그리며 걸어요. 카드는 무작위로 골라요.
## 실행: godot --headless --path . -s tests/raid_sim.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Save := preload("res://scripts/save_data.gd")


func _initialize() -> void:
	Save.path = "user://sim_save.cfg"
	_main.call_deferred()


func _main() -> void:
	var marks := [60, 120, 180, 240, 300]
	for hid in Rules.HEROES:
		var sums := {}
		for m in marks:
			sums[m] = 0.0
		var seeds := 3
		for sd in seeds:
			var r := Rules.new(100 + sd)
			r.set_stage(Rules.RAID_STAGE)
			r.set_hero(hid)
			r.apply_hero_level(50)
			var sk := {}
			for sid in Rules.kit_of(hid):
				sk[sid] = 20
			r.apply_skill_levels(sk)
			r.start_raid()
			var boss_hp := 1.0e9
			var t := 0.0
			var started := false
			var ang := 0.0
			while t < 300.0:
				var dt := 1.0 / 20.0
				t += dt
				ang += dt * 0.7
				r.hp = r.max_hp
				var ev := r.tick(dt, Vector2.from_angle(ang))
				if not started:
					var b := r.raid_boss()
					if not b.is_empty():
						b.hp = boss_hp
						b.max_hp = boss_hp
						started = true
				while not r.choices.is_empty():
					r.choose(r.rng.randi() % r.choices.size())
				for m in marks:
					if absf(t - m) < dt * 0.5:
						var bb := r.raid_boss()
						sums[m] += boss_hp - float(bb.hp)
		var line := "%s:" % hid
		for m in marks:
			line += "  %ds=%d" % [m, int(sums[m] / seeds)]
		print(line)
	quit(0)
