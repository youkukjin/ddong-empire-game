extends "res://tests/test_base.gd"
## 이벤트 확인: 꺼져 있으면 안 나옴, 열린 것만 보임, 한 번만 받음, 똥전 바꾸기, 화면.
## 실행: godot --headless --path . -s tests/events_test.gd

const Events := preload("res://scripts/events.gd")
const EventsUI := preload("res://scenes/title/events_ui.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote.cache_path = "user://test_remote_events.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	check(not Events.enabled() and Events.open_list().is_empty(), "기본은 꺼져 있고 목록이 비어요")
	check(FileAccess.get_file_as_string("res://config/remote_config.json").contains('"events": false'), "원격 설정 파일에서 이벤트는 꺼져 있어요")
	check(Events.claim("dl_100k") == 0, "꺼져 있으면 못 받아요")
	Remote.reset()
	check(Remote.apply_text('{"format":1,"switches":{"events":true},"events_open":["dl_100k","content"],"event_coins":{"dl_100k":2500}}'), "이벤트 설정을 읽어요")
	check(Events.open_list().size() == 2 and Events.has_news(), "열린 이벤트 둘, 받을 게 있어요")
	check(not Events.can_claim("dl_300k"), "안 열린 이벤트는 못 받아요")
	var before := Save.survivor_coins()
	check(Events.claim("dl_100k") == 2500 and Save.survivor_coins() == before + 2500, "원격 설정 똥전만큼 받아요")
	check(Events.claim("dl_100k") == 0 and Save.survivor_coins() == before + 2500, "같은 이벤트는 한 번만 받아요")
	check(Events.claim("content") == 1500, "기본 똥전은 코드 값이에요")
	check(not Events.has_news(), "다 받으면 빨간 점이 없어져요")
	Remote.reset()
	check(not Remote.apply_text('{"format":1,"events_open":"open"}'), "틀린 모양은 파일째 무시해요")
	Remote.reset()
	Remote.apply_text('{"format":1,"switches":{"events":true},"events_open":["open","dl_500k"]}')
	var root := Control.new()
	get_root().add_child(root)
	var ui := EventsUI.open(root)
	await process_frame
	check(ui.find_child("Event_open", true, false) != null and ui.find_child("Event_dl_500k", true, false) != null, "열린 이벤트 카드가 보여요")
	ui.call("_on_claim", "open")
	check(Events.is_claimed("open") and (ui.find_child("Btn_보상받기_open", true, false) as Button).disabled, "누르면 받고 단추가 잠겨요")
	root.queue_free()
	Remote.reset()
