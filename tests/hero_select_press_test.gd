extends "res://tests/test_base.gd"
## 영웅 고르기 화면을 열고 영웅 8명 모두 눌러 봐도 안 꺼지는지 확인
## 실행: godot --headless --path . -s tests/hero_select_press_test.gd

const Rules := preload("res://scenes/survivor/survivor_rules.gd")


func _run() -> void:
	Save.set_value("coins", 5000000, "survivor")
	var sc := await open_scene("res://scenes/survivor/hero_select.tscn")
	check(sc != null, "영웅 고르기 화면 열림")
	await frames(5)
	for id in Rules.HEROES:
		var b = sc.buttons.get(id)
		check(b != null, "%s 버튼 있음" % id)
		if b == null:
			continue
		b.pressed.emit()
		await frames(4)
		check(is_instance_valid(sc.rows[id]) and sc.rows[id].st.has("hp"), "%s 눌러도 능력치 있음" % id)
