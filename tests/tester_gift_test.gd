extends "res://tests/test_base.gd"
## 테스터 감사 선물 확인: 예전 기록이 있던 기기만 한 번 똥전을 받아요.
## 실행: godot --headless --path . -s tests/tester_gift_test.gd


func _run() -> void:
	# 새로 깐 기기: 기록 파일이 없으면 선물이 없고, 나중에 기록이 생겨도 안 받아요
	check(Save.grant_tester_gift() == 0, "새로 깐 기기는 선물을 받지 않아요")
	Save.set_value("coins", 50, "survivor")
	check(Save.grant_tester_gift() == 0 and Save.survivor_coins() == 50, "새 기기는 판을 해도 나중에 선물이 안 생겨요")

	# 새로 깐 기기인데 켜자마자 설정·로그인 횟수로 파일이 생긴 경우도 선물이 없어요 (2026-12-01)
	DirAccess.remove_absolute(Save.path)
	Save.set_value("cloud_asks", 1, "meta")
	check(Save.grant_tester_gift() == 0 and Save.survivor_coins() == 0, "기록 없이 파일만 있는 새 기기도 선물을 받지 않아요")

	# 예전 버전(0.15.1)을 하던 기기: 기록 파일이 이미 있어요
	DirAccess.remove_absolute(Save.path)
	Save.set_value("coins", 100, "survivor")
	Save.set_value("chapter2_unlocked", true)
	var title = await open_scene("res://scenes/title/title_screen.tscn")
	check(title.tester_gift == Save.TESTER_GIFT_COINS and Save.survivor_coins() == 100 + Save.TESTER_GIFT_COINS, "예전 기록이 있으면 똥전 %d개가 더해져요" % Save.TESTER_GIFT_COINS)
	check(Save.is_unlocked(2), "다른 기록은 그대로예요")
	var pop: Node = title.get_node_or_null("TesterGift")
	check(pop != null, "처음 화면에 선물 창이 떠요")
	(pop.find_child("Btn_선물받기", true, false) as Button).pressed.emit()
	await frames(2)
	check(not is_instance_valid(pop) or pop.is_queued_for_deletion(), "고마워요를 누르면 창이 닫혀요")

	# 다시 켜도 또 받지 않아요
	title = await open_scene("res://scenes/title/title_screen.tscn")
	check(title.tester_gift == 0 and title.get_node_or_null("TesterGift") == null and Save.survivor_coins() == 100 + Save.TESTER_GIFT_COINS, "다시 켜면 선물 창도 똥전도 없어요")
