extends SceneTree
## 영웅 8명의 걷기·대기·대기 개그·맞기·레벨업 동작에서 몸이 한 프레임에 확 튀는 곳이 없는지 재요.
## godot --headless --path . --fixed-fps 60 -s tests/hero_motion_test.gd
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const HEROES := ["kid", "runny", "gassy", "icy", "rock", "ddonggun", "ddongyeon", "prince"]
const MAX_MOVE := 0.16     # 한 프레임(1/60초)에 몸이 움직여도 되는 거리
const MAX_TURN := 0.32     # 돌아도 되는 각도 (라디안)

var fails := 0


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	seed(5)
	for id in HEROES:
		var h := HeroModels.make(id)
		root.add_child(h)
		var g = HeroModels.gag_of(h)
		g.speak_3d = false
		await process_frame
		await process_frame
		var body: Node3D = h.get("_body")
		var worst := {"move": 0.0, "turn": 0.0, "move_at": "", "turn_at": ""}
		var last := body.transform
		var legs := 0.0
		# [이름, 프레임, 걷는 중]
		for part in [["대기", 100, false], ["걷기", 90, true], ["멈춤", 60, false], ["개그", 200, false], ["개그2", 200, false], ["개그중 출발", 40, false], ["출발", 60, true], ["맞기", 60, true], ["멈춤2", 60, false], ["폴짝", 60, false], ["각성", 90, false]]:
			g.moving = part[2]
			g._next = 99.0
			match part[0]:
				"개그", "개그2", "개그중 출발":
					g._alt = part[0] == "개그2"
					g._start("idle", g.IDLE_LEN[id])
				"맞기":
					g._hurt_cd = 0.0
					g.hurt()
				"폴짝":
					g._start("hop", 0.5)
				"각성":
					g.awaken()
			for i in int(part[1]):
				await process_frame
				var now := body.transform
				var mv := now.origin.distance_to(last.origin)
				var tn := now.basis.get_rotation_quaternion().angle_to(last.basis.get_rotation_quaternion())
				if mv > worst.move:
					worst.move = mv
					worst.move_at = "%s %d" % [part[0], i]
				if tn > worst.turn:
					worst.turn = tn
					worst.turn_at = "%s %d" % [part[0], i]
				last = now
				if part[0] == "걷기" and "_legs" in h and not h._legs.is_empty():
					legs = maxf(legs, absf(h._legs[0].rotation.x))
		var ok: bool = worst.move <= MAX_MOVE and worst.turn <= MAX_TURN
		if id == "ddongyeon" and legs < 0.3:
			ok = false
			print("  똥연 다리가 걸을 때 안 움직여요: ", legs)
		if not ok:
			fails += 1
		print("%s %s: 이동 %.3f (%s), 돌기 %.3f (%s)" % ["통과" if ok else "실패", id, worst.move, worst.move_at, worst.turn, worst.turn_at])
		h.queue_free()
	print("모든 확인 통과" if fails == 0 else "실패 %d개" % fails)
	quit(1 if fails else 0)
