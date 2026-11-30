extends SceneTree
## 간단한 자동 확인: 타이틀 → 시작하기 → 1장 스테이지 → 멈춤 → 처음으로 → 타이틀
## 실행: godot --headless --path . -s tests/smoke_test.gd

const Save := preload("res://scripts/save_data.gd")


func _initialize() -> void:
	Save.path = "user://test_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(2)
	_check(current_scene.name == "TitleScreen", "타이틀 화면이 열려요")
	var story0: Button = current_scene.find_child("StoryButton", true, false)
	_check(story0 != null and story0.text.contains("스토리 모드"), "처음 화면에 스토리 모드 버튼이 있어요")
	var surv0: Button = current_scene.find_child("SurvivorButton", true, false)
	_check(surv0 != null and surv0.text.contains("서바이버 모드"), "처음 화면에 서바이버 모드 버튼이 있어요")
	_check(not current_scene.get_node("%StartButton").visible, "처음에는 '처음부터' 버튼이 숨어 있어요")
	_check(not current_scene.get_node("%HardButton").visible, "처음에는 어려움 모드 버튼이 숨어 있어요")
	var shop: Button = current_scene.find_child("ShopButton", true, false)
	_check(shop != null and not shop.visible, "상점 버튼은 일단 숨어 있어요")
	current_scene.find_child("Btn_순위표", true, false).pressed.emit()
	await _frames(2)
	_check(current_scene.name == "Ranking", "처음 화면에서 순위표가 열려요")
	current_scene.find_child("Btn_처음으로", true, false).pressed.emit()
	await _frames(2)
	current_scene.find_child("SurvivorButton", true, false).pressed.emit()
	await _frames(2)
	_check(current_scene.name == "ChapterSelect", "서바이버 모드로 메뉴 화면이 열려요")
	var hero_card: Button = current_scene.find_child("Btn_캐릭터", true, false)
	_check(hero_card != null, "서바이버 화면 맨 위 칸에 고른 똥이 보여요")
	current_scene.find_child("Btn_처음으로", true, false).pressed.emit()
	await _frames(2)
	_check(current_scene.name == "TitleScreen", "장 고르기에서 처음으로 돌아와요")
	var story1: Button = current_scene.find_child("StoryButton", true, false)
	story1.pressed.emit()
	await _frames(2)
	_check(current_scene.name == "StoryBook" and current_scene.chapter == 1, "스토리 모드로 1장 '등장' 이야기책이 열려요")
	var book = current_scene
	while not book.game_on:
		book._next_page()
	_check(String(book.game.kind) == "whack" and not book.next_button.visible, "이야기 뒤에 불 끄기 놀이가 나와요")
	Engine.time_scale = 4.0
	var guard := 0
	while book.find_child("Btn_다음장", true, false) == null and guard < 20000:
		guard += 1
		if book.next_button.visible:
			book._next_page()
		elif book.retry_button.visible:
			book.retry_game()
		else:
			book.bot_step(0.05)
		await process_frame
	Engine.time_scale = 1.0
	_check(book.find_child("Btn_다음장", true, false) != null, "1장을 다 보면 2장으로 가는 버튼이 나와요")
	_check(Save.last_chapter() == 2, "다음 장이 이어하기에 기록돼요")
	book.find_child("Btn_처음으로", true, false).pressed.emit()
	await _frames(2)
	_check(current_scene.name == "TitleScreen", "처음으로 버튼으로 타이틀에 돌아와요")
	print("모든 확인 통과")
	quit(0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("✓ ", what)
	else:
		push_error("✗ " + what)
		quit(1)
