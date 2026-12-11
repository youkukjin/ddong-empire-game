extends "res://tests/test_base.gd"
## 폰에서 손가락으로 끌어 목록·팝업이 밀리는지 확인 (2026-12-01 "팝업이 아래로 스크롤이 안되는것같아")
## 실행: godot --headless --path . -s tests/touch_scroll_test.gd

const Runes := preload("res://scenes/survivor/runes.gd")
const RuneUI := preload("res://scenes/survivor/rune_ui.gd")


func _run() -> void:
	Runes.cheat_fill("kid")
	var sel = await open_scene("res://scenes/survivor/hero_select.tscn")
	var list: ScrollContainer = sel.get_node("HeroList")
	await _drag(Vector2(600, 900), Vector2(100, 900))
	check(list.scroll_horizontal > 50, "캐릭터 목록: 손가락으로 옆으로 끌면 밀려요 (%d)" % list.scroll_horizontal)
	# 끌기를 고쳐도 톡 누르기는 그대로: 목록 맨 위 룬 합치기 단추를 손가락으로 톡
	RuneUI.open(sel, "bag")
	await frames(3)
	var ui0: Node = sel.get_node("RuneUI_bag")
	var mb: Button = null
	for b in ui0.find_children("Merge_*", "Button", true, false):
		if not (b as Button).text.contains("합치기"):
			continue
		mb = b
		break
	var rid := String(mb.name).trim_prefix("Merge_")
	var before := Runes.count(rid)
	var at := mb.get_global_rect().get_center()
	await _drag(at, at)
	check(Runes.count(rid) == before - 3, "목록 안 단추는 톡 누르면 그대로 눌려요")
	ui0.queue_free()
	await frames(2)
	for mode in ["bag", "odds"]:
		RuneUI.open(sel, mode)
		await frames(3)
		var ui: Node = sel.get_node("RuneUI_" + mode)
		var sc: ScrollContainer = ui.find_children("*", "ScrollContainer", true, false)[0]
		await _drag(Vector2(330, 900), Vector2(330, 350))
		if mode == "bag":
			check(sc.scroll_vertical > 50, "룬 주머니: 손가락으로 끌면 아래로 밀려요 (%d)" % sc.scroll_vertical)
		else:
			check(sc.get_v_scroll_bar().max_value <= sc.size.y + 1.0, "룬 확률: 밀지 않아도 한 화면에 다 보여요")
		ui.queue_free()
		await frames(2)
	sel._open_skills("kid")
	await frames(3)
	var bb: Button = sel._panel.get_child(1).find_child("Btn_룬주머니", true, false)
	if bb:
		bb.pressed.emit()
	await frames(3)
	var bag: Node = sel.find_child("RuneUI_bag", true, false)
	if bag:
		var sc2: ScrollContainer = bag.find_children("*", "ScrollContainer", true, false)[0]
		await _drag(Vector2(330, 900), Vector2(330, 350))
		check(sc2.scroll_vertical > 50, "스킬 강화 창에서 연 룬 주머니도 밀려요 (%d)" % sc2.scroll_vertical)


func _drag(from: Vector2, to: Vector2) -> void:
	# 손가락 끌기 (폰에선 터치가 마우스로 바뀌어 들어와요: emulate_mouse_from_touch)
	var t := InputEventMouseButton.new()
	t.button_index = MOUSE_BUTTON_LEFT
	t.position = from
	t.global_position = from
	t.pressed = true
	t.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(t, true)
	await frames(2)
	for i in range(1, 13):
		var d := InputEventMouseMotion.new()
		var prev := from.lerp(to, float(i - 1) / 12.0)
		d.position = from.lerp(to, float(i) / 12.0)
		d.global_position = d.position
		d.relative = d.position - prev
		d.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(d, true)
		await frames(1)
	var u := InputEventMouseButton.new()
	u.button_index = MOUSE_BUTTON_LEFT
	u.position = to
	u.global_position = to
	u.pressed = false
	root.push_input(u, true)
	await frames(30)
