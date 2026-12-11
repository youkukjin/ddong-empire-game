extends SceneTree
## 스테미나 확인: godot --headless --path . -s tests/stamina_test.gd
const Save := preload("res://scripts/save_data.gd")
const Stamina := preload("res://scripts/stamina.gd")
const Remote := preload("res://scripts/remote_config.gd")
var fails := 0

func check(ok: bool, msg: String) -> void:
	print(("ok  " if ok else "FAIL ") + msg)
	if not ok:
		fails += 1

func _initialize() -> void:
	Save.path = "user://stamina_test.cfg"
	DirAccess.remove_absolute(Save.path)
	Stamina.now_override = 1000000
	check(Stamina.current() == 30, "저장이 없으면 가득 30")
	check(Stamina.spend() and Stamina.current() == 25, "한 판에 5 씀")
	Stamina.now_override += 119
	check(Stamina.current() == 25 and Stamina.seconds_to_next() == 1, "119초엔 아직 25, 1초 남음")
	Stamina.now_override += 1
	check(Stamina.current() == 26, "2분에 +1")
	Stamina.now_override += 1200
	check(Stamina.current() == 30, "오프라인 20분 지나면 가득, 최대 30 넘지 않음")
	Stamina.now_override += 99999
	check(Stamina.current() == 30 and Stamina.seconds_to_next() == 0, "오래 지나도 30")
	for i in 6:
		Stamina.spend()
	check(Stamina.current() == 0 and not Stamina.can_start(), "30 다 쓰면 0, 시작 불가")
	check(not Stamina.spend() and Stamina.current() == 0, "모자라면 안 쓰고 false")
	Stamina.now_override += 299
	check(Stamina.current() == 4 and not Stamina.can_start(), "299초 후 4, 5 미만이라 불가")
	Stamina.now_override += 1
	check(Stamina.current() == 5 and Stamina.can_start(), "300초 후 5, 가능")
	var t := Stamina.now_override
	Stamina.now_override -= 5000
	check(Stamina.current() <= 5, "시계를 뒤로 돌려도 안 늘어요")
	Stamina.now_override = t
	Stamina.add(5)
	check(Stamina.current() == 10, "광고 충전 +5")
	Stamina.add(100)
	check(Stamina.current() == 30, "충전해도 최대 30까지")
	check(Stamina.ad_left_today() == 5, "하루 광고 5번")
	Stamina._ad_used()
	check(Stamina.ad_left_today() == 4, "광고 한 번 쓰면 4번 남음")
	Remote.apply_text('{"format":1,"switches":{"stamina":false}}')
	check(not Stamina.enabled() and Stamina.can_start(), "스위치를 끄면 제한 없음")
	check(Stamina.spend() and Stamina.current() == 30, "끄면 안 써요")
	Remote.reset()
	DirAccess.remove_absolute(Save.path)
	quit(1 if fails > 0 else 0)
