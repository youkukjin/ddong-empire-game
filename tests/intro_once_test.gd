extends "res://tests/test_base.gd"
## 서바이버 설명 장은 처음 한 번만 나오는지, 첫 강화 안내와 각성 단추 글자가 맞는지 확인해요 (2026-12-29).
## 실행: godot --headless --path . -s tests/intro_once_test.gd

func _run() -> void:
	var sv: Node = await open_scene("res://scenes/survivor/survivor.tscn")
	await frames(3)
	check(sv.phase == sv.Phase.INTRO and sv.overlay_root.has_node("StoryPage"), "처음 켠 기기: 판 시작 전에 설명 장이 떠요")
	check(sv._upgrade_nudge() == "", "똥전이 없으면 강화 안내는 안 떠요")
	check(sv.god_button.text.begins_with("각성"), "각성 단추가 0%여도 '각성' 이름을 보여 줘요")
	var sv2: Node = await open_scene("res://scenes/survivor/survivor.tscn")
	await frames(3)
	check(sv2.phase == sv2.Phase.PLAY, "두 번째 판부터는 설명 없이 바로 시작해요")
	check(not sv2.overlay_root.has_node("StoryPage"), "두 번째 판에는 설명 장이 없어요")
	Save.set_value("coins", 5000, "survivor")
	check(sv2._upgrade_nudge() != "", "똥전이 충분하고 캐릭터 Lv가 낮으면 강화 안내가 떠요")
