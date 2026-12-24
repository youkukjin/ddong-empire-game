extends "res://tests/test_base.gd"
## 나이 확인: 13세 이상만 구글 연동을 써요 (2026-12-24 가족 정책)
const AgeGate := preload("res://scripts/age_gate.gd")
const CloudSaveScript := preload("res://scripts/cloud_save.gd")

func _run() -> void:
	Save.path = "user://age_test.cfg"
	check(not AgeGate.answered() and not AgeGate.adult(), "처음엔 안 물은 상태, 연동 꺼짐")
	check(CloudSaveScript._find_plugin() == null, "미확인이면 플러그인 안 써요")
	var yr := int(Time.get_date_dict_from_system().year)
	AgeGate.answer(yr - 10)
	check(AgeGate.group() == "child" and not AgeGate.adult(), "10살은 어린이")
	AgeGate.answer(yr - 13)
	check(AgeGate.adult(), "13살은 연동 가능")
	AgeGate.answer(0)
	check(AgeGate.group() == "child", "답 안 하면 어린이 취급")
	var scene := await open_scene("res://scenes/title/title_screen.tscn")
	await frames(3)
	AgeGate.answer(0)
	DirAccess.remove_absolute("user://age_test.cfg")
	scene.queue_free()
