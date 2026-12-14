extends SceneTree
## 무한의 탑 균형 시뮬레이션 (개발용): 처음 키운 똥(Lv1·강화 없음 / Lv20·강화 10)이 몇 층에서 쓰러지는지 재요.
## 원을 그리며 걷고 카드는 무작위. 실행: godot --headless --path . -s tests/tower_sim.gd -- [시작층]

const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Save := preload("res://scripts/save_data.gd")


func _initialize() -> void:
	Save.path = "user://sim_save.cfg"
	_main.call_deferred()


func _main() -> void:
	var a := OS.get_cmdline_user_args()
	var first := int(a[0]) if a.size() > 0 else 1
	for tier in [[1, 0], [20, 10], [50, 20], [100, 50]]:
		var line := "영웅Lv%d 스킬Lv%d:" % [tier[0], tier[1]]
		for hid in ["kid", "prince", "gassy", "rock"]:
			var floors := 0.0
			var n := 3
			for sd in n:
				var r := Rules.new(300 + sd)
				r.set_stage(Rules.TOWER_STAGE)
				r.set_hero(hid)
				r.apply_hero_level(tier[0])
				var sk := {}
				for sid in Rules.kit_of(hid):
					sk[sid] = tier[1]
				r.apply_skill_levels(sk)
				r.start_tower(first)
				var t := 0.0
				var ang := 0.0
				while t < 7200.0 and r.outcome() == Rules.Outcome.ONGOING:
					var dt := 1.0 / 15.0
					t += dt
					ang += dt * 0.7
					r.tick(dt, Vector2.from_angle(ang))
					while not r.choices.is_empty():
						r.choose(r.rng.randi() % r.choices.size())
				floors += r.tower_floor - 1
			line += "  %s=%d층" % [hid, int(floors / n)]
		print(line)
	quit(0)
