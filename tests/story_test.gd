extends "res://tests/test_base.gd"
## 스토리 모드 놀이 자동 확인이에요.
## 실행: godot --headless --path . -s tests/story_test.gd
## 1~8장을 잘하는 아이처럼 끝까지 해 보고, 보스에게 지면 '다시 하기'가 나오는지 봐요.

const Chapters := preload("res://scripts/chapters.gd")


func _run() -> void:
	Engine.time_scale = 4.0
	for n in range(1, Chapters.COUNT + 1):
		await _play_chapter(n)
	await _lose_boss()
	await _miss_marks()
	Engine.time_scale = 1.0


func _open_chapter(n: int) -> Node:
	Chapters.story_chapter = n
	return await open_scene(Chapters.BOOK_SCENE)


func _play_chapter(n: int) -> void:
	var book := await _open_chapter(n)
	var kinds: Array = []
	var guard := 0
	while book.find_child("Btn_다음장", true, false) == null and book.find_child("Btn_끝", true, false) == null:
		guard += 1
		if guard > 20000:
			check(false, "%d장이 너무 오래 걸려요 (멈췄어요)" % n)
			return
		if book.next_button.visible:
			book._next_page()
		elif book.retry_button.visible:
			book.retry_game()
		elif book.game_on:
			var k := String(book.game.kind)
			if kinds.is_empty() or kinds[-1] != k:
				kinds.append(k)
			book.bot_step(get_root().get_process_delta_time() * Engine.time_scale)
		await process_frame
	var want := 0
	for s in book.BOOK[n].flow:
		if s is Dictionary:
			want += 1
	check(kinds.size() == want and want >= 1, "%d장: 놀이 %d개를 했어요 (%s)" % [n, kinds.size(), ", ".join(kinds)])
	check(Save.best_stars(n) >= 1, "%d장: 끝나고 별 %d개가 기록돼요" % [n, Save.best_stars(n)])


## 보스 싸움에서 가만히 있으면 하트가 다 떨어지고 '다시 하기'로 처음부터 다시 해요
func _lose_boss() -> void:
	var book := await _open_chapter(1)
	while not book.game_on:
		book._next_page()
		await process_frame
	# 불 끄기를 넘기고 보스로
	while String(book.game.kind) != "boss":
		book.bot_step(0.2)
		await process_frame
	var guard := 0
	while not book.retry_button.visible and guard < 5000:
		guard += 1
		await process_frame
	check(book.retry_button.visible and book.hearts == 0, "보스에게 하트를 다 잃으면 '다시 하기'가 나와요")
	book.retry_game()
	check(book.game_on and book.hearts == 3 and book.retries == 1, "다시 하기를 누르면 하트 3개로 다시 해요")


## 타이밍을 놓치면 실수로 세고(뿡!), 방패에 치면 팅! 하고 실수로 세요
func _miss_marks() -> void:
	var book := await _open_chapter(2)
	while not book.game_on:
		book._next_page()
		await process_frame
	book.needle = 1.0 if book.zone_c < 0.5 else 0.0
	book.needle_speed = 0.0
	book.tap()
	check(book.misses == 1 and book.score == 0, "아령 타이밍을 놓치면 실수 1개, 들기는 0번이에요")
	book.needle = book.zone_c
	book.tap()
	check(book.score == 1, "노란 칸에서 누르면 아령을 들어요")
