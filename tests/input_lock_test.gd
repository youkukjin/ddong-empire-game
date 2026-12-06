extends "res://tests/test_base.gd"
## 창이 뜬 직후 잠깐 터치를 막는지, 움직이던 손가락이 창 뒤에도 이어지는지 확인 (2026-12-06 "레벨업 할때 바로 엉뚱한게 눌려")
const Cute := preload("res://scripts/art/cute.gd")
## 실행: godot --headless --path . -s tests/input_lock_test.gd


func _run() -> void:
	var sel = await open_scene("res://scenes/title/chapter_select.tscn")
	sel.find_child("Btn_서바이버", true, false).pressed.emit()
	await frames(3)
	var s = current_scene
	s.skip_intro()
	await frames(2)
	# 손가락을 누른 채 움직이다가 레벨업
	touch(s, Vector2(400, 400), true)
	drag(s, Vector2(500, 400))
	await frames(5)
	s.rules.gems.append({"pos": s.rules.hero, "value": 30})
	await frames(4)
	var cards: Control = s.overlay_root.get_node_or_null("Cards")
	check(cards != null, "레벨업 카드 창이 떴어요")
	check(cards.get_node_or_null("InputShield") != null and Cute.input_locked(cards), "창이 뜬 직후엔 터치를 막는 방패가 있어요")
	var k := InputEventKey.new()
	k.keycode = KEY_SPACE
	k.pressed = true
	s._input(k)
	check(not s.rules.choices.is_empty(), "막는 동안엔 키보드 확정도 안 먹어요")
	await s.get_tree().create_timer(0.7).timeout
	check(cards.get_node_or_null("InputShield") == null and not Cute.input_locked(cards), "0.5초 뒤엔 방패가 사라져요")
	# 창 뒤에도 손가락이 그대로면 조이스틱이 이어져요
	s.choose_card(0)
	await frames(2)
	check(s.rules.choices.is_empty() or s.overlay_root.get_node_or_null("Cards") != null, "카드를 고르면 닫혀요 (또 레벨업이면 새 카드)")
	while not s.rules.choices.is_empty():
		s.choose_card(0)
		await frames(2)
	check(s._touching, "손가락을 안 뗐으면 카드 뒤에도 조이스틱이 이어져요")
	var x: float = s.rules.hero.x
	drag(s, Vector2(560, 400))
	await frames(15)
	check(s.rules.hero.x > x + 5.0, "이어서 끌면 계속 걸어요")
	# 결과·확인 창도 같은 방패
	s.show_panel("시험", "본문", [["확인", func() -> void: pass]])
	await frames(2)
	var dim: Control = s.overlay_root.get_child(s.overlay_root.get_child_count() - 1)
	check(dim.get_node_or_null("InputShield") != null, "일반 창(결과·부활 등)에도 방패가 있어요")
