extends "res://tests/test_base.gd"
## 스토리 모드를 진짜 손가락처럼 끝까지 해 봐요 (2026-12-01 테스터 "스토리모드 2장 안 넘어가져").
## 실행: godot --headless --path . -s tests/story_touch_test.gd
## - 함수를 바로 부르지 않고, 폰처럼 화면 터치(누름·뗌)를 넣어요. 폰에서는 터치 한 번이
##   마우스 흉내까지 두 번 들어오니 그것도 그대로 따라 해요.
## - 보통 폰(720x1280)과 긴 폰(1080x2400)에서 1장부터 8장까지 '다음 장' 버튼으로 이어서 넘어가요.

const Chapters := preload("res://scripts/chapters.gd")

var k := 1.0     # 캔버스 → 실제 화면 배율


func _run() -> void:
	Engine.time_scale = 3.0    # 놀이 시간은 빠르게, 터치는 그대로
	for sz in [Vector2i(720, 1280), Vector2i(1080, 2400)]:
		get_root().size = sz
		await frames(2)
		k = float(sz.x) / get_root().get_visible_rect().size.x
		DirAccess.remove_absolute(Save.path)
		await _one_tap_one_count(sz)
		await _play_all(sz)
	Engine.time_scale = 1.0


func finger(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p * k
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	var u := InputEventScreenTouch.new()
	u.position = p * k
	u.pressed = false
	Input.parse_input_event(u)
	await process_frame


func press(c: Control) -> void:
	await finger(c.get_global_rect().get_center())


## 2장 아령: 한 번 톡 = 한 번만 세요. 글 상자 위·화면 아래쪽을 톡 해도 받아요.
func _one_tap_one_count(sz: Vector2i) -> void:
	Chapters.story_chapter = 2
	var book = await open_scene(Chapters.BOOK_SCENE)
	while not book.game_on:
		await press(book.next_button)
	book.needle_speed = 0.0
	var spots := [Vector2(360, 500), book.panel.get_global_rect().get_center(), Vector2(360, get_root().get_visible_rect().size.y - 300)]
	for i in spots.size():
		book.needle = book.zone_c
		var s0: int = book.score
		var m0: int = book.misses
		await finger(spots[i])
		check(book.score == s0 + 1 and book.misses == m0, "%s 2장 아령: %s 를 한 번 톡 → 한 번 들기 (들기 %d→%d, 실수 %d→%d)" % [sz, spots[i], s0, book.score, m0, book.misses])


func _play_all(sz: Vector2i) -> void:
	Chapters.story_chapter = 1
	var book = await open_scene(Chapters.BOOK_SCENE)
	for n in range(1, Chapters.COUNT + 1):
		check(book.chapter == n, "%s %d장이 열렸어요" % [sz, n])
		var kinds: Array = []
		var guard := 0
		var end_name := "Btn_다음장" if n < Chapters.COUNT else "Btn_끝"
		while book.find_child(end_name, true, false) == null:
			guard += 1
			if guard > 20000:
				check(false, "%s %d장에서 멈췄어요 (%s)" % [sz, n, ", ".join(kinds)])
				return
			if book.next_button.visible:
				await press(book.next_button)
			elif book.retry_button.visible:
				await press(book.retry_button)
			elif book.game_on:
				var g := String(book.game.kind)
				if kinds.is_empty() or kinds[-1] != g:
					kinds.append(g)
				await _play_step(book, g)
			else:
				await process_frame
		var want := 0
		for s in book.BOOK[n].flow:
			if s is Dictionary:
				want += 1
		check(kinds.size() == want, "%s %d장: 손가락으로 놀이 %d개 끝 (%s)" % [sz, n, kinds.size(), ", ".join(kinds)])
		await frames(2)    # 긴 폰: 새 버튼이 가운데 자리로 옮겨질 때까지
		var b: Control = book.find_child(end_name, true, false)
		var r := b.get_global_rect()
		check(get_root().get_visible_rect().encloses(r), "%s %d장: 끝 버튼이 화면 안에 있어요" % [sz, n])
		if n == Chapters.COUNT:
			break
		await press(b)
		await frames(3)
		book = current_scene


func _play_step(book: Node, g: String) -> void:
	match g:
		"timing":
			if absf(book.needle - book.zone_c) < book.zone_w * 0.3:
				# 아이처럼 왕자 쪽(화면 아래)을 톡
				await finger(Vector2(360, book.panel.get_global_rect().position.y - 40))
				return
		"whack":
			for it in book.items:
				if not it.get("dead", false) and it.t > 0.3 and not (String(book.game.look) == "soldier" and it.shield):
					await finger(book.screen_of(book._whack_point(it)))
					return
		"run", "boss":
			var danger := [false, false, false]
			if g == "run":
				for it in book.items:
					var z: float = it.node.position.z
					if z > -12.0 and z < book.PRINCE_HOME.z and it.kind != "gem":
						danger[int(it.lane)] = true
			else:
				for a in book.attacks:
					for l in a.lanes:
						danger[int(l)] = true
			if danger[book.lane]:
				for d in [-1, 1]:
					var l: int = book.lane + d
					if l >= 0 and l <= 2 and not danger[l]:
						await press(book.left_button if d < 0 else book.right_button)
						return
			if g == "run":
				# 반짝이는 돌 쪽으로 (위험하지 않을 때)
				for it in book.items:
					var z: float = it.node.position.z
					if it.kind == "gem" and z > -12.0 and z < book.PRINCE_HOME.z and int(it.lane) != book.lane:
						var d: int = signi(int(it.lane) - book.lane)
						if not danger[book.lane + d]:
							await press(book.left_button if d < 0 else book.right_button)
							return
			if g == "boss":
				if book.weak_open:
					await finger(book.screen_of(book._weak_point()))
					return
				if int(book.game.body_dmg) > 0:
					await finger(book.screen_of(book._body_point()))
					return
		"mash":
			await finger(Vector2(300 + randf() * 120, 700))
			return
	await process_frame
