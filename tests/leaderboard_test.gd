extends "res://tests/test_base.gd"
## 세계 순위표(구글 Play 게임즈 순위표) 자동 확인이에요. 가짜 플러그인을 끼워요.
## 실행: godot --headless --path . -s tests/leaderboard_test.gd
const Leaderboard := preload("res://scripts/leaderboard.gd")
const CloudSaveScript := preload("res://scripts/cloud_save.gd")
const Remote := preload("res://scripts/remote_config.gd")


class FakePgs extends Object:
	signal signed_in(ok: bool)
	signal cloud_loaded(data: String, found: bool)
	signal cloud_saved
	signal cloud_failed(op: String, message: String)
	signal board_loaded(id: String, json: String)
	signal board_failed(id: String, message: String)
	signal score_submitted(id: String, ok: bool, message: String)
	var submits: Array = []
	var loads: Array = []

	func check_signed_in() -> void:
		signed_in.emit.call_deferred(false)

	func submit_score(id: String, score: int, tag: String) -> void:
		submits.append([id, score, tag])

	func load_board(id: String, count: int) -> void:
		loads.append([id, count])


func _run() -> void:
	# 플러그인 없음: 아무 일도 안 해요
	var t := Leaderboard.make_tag("dd|ong 한글gun", "K|R")
	check(t == "ddonggun.KR", "이름표는 안전한 글자만: " + t)
	check(Leaderboard.make_tag("a".repeat(80), "KR").length() == 64, "이름표는 64자까지")
	check(not Leaderboard.available(0), "플러그인이 없으면 세계 순위 없음")
	Leaderboard.submit(0, 100.0, "prince", "KR")

	var fake := FakePgs.new()
	CloudSaveScript.plugin_override = fake
	Leaderboard.ids_override = ["", "", ""]
	check(not Leaderboard.available(0), "순위표 ID가 비어 있으면 세계 순위 없음")
	Leaderboard.ids_override = ["B0", "B1", "B2", "", "", "", "", "", "", ""]
	check(Leaderboard.available(1) and not Leaderboard.available(4), "ID 있는 무대만 켜짐")
	Leaderboard.submit(1, 123.456, "prince", "JP")
	check(fake.submits == [["B1", 123456, "prince.JP"]], "점수는 밀리초 + 영웅|나라 이름표로 올려요")
	Leaderboard.submit(4, 50.0, "prince", "KR")
	Leaderboard.submit(0, 0.0, "prince", "KR")
	check(fake.submits.size() == 1, "ID 없는 무대·0초는 안 올려요")

	Save.add_survivor_rank({"time": 80.0, "level": 5, "kills": 1, "cleared": false, "hero": "prince", "country": "KR", "stage": 0, "name": "a"})
	Save.add_survivor_rank({"time": 120.5, "level": 5, "kills": 1, "cleared": false, "hero": "kid", "country": "JP", "stage": 0, "name": "a"})
	fake.submits.clear()
	check(Leaderboard.submit_local_bests(Save.survivor_board) == 1, "옛 기록은 무대마다 최고 하나만 올려요")
	check(fake.submits == [["B0", 120500, "kid.JP"]], "가장 오래 버틴 기록이 올라가요")
	fake.submits.clear()
	var parsed := Leaderboard.parse('{"top":[{"rank":1,"name":"가가","score":200500,"tag":"kid.US"},{"rank":2,"name":"나나","score":100000,"tag":""}],"me":{"rank":2,"name":"나나","score":100000,"tag":""}}')
	check(parsed.top.size() == 2 and is_equal_approx(parsed.top[0].time, 200.5), "순위표 글 읽기(시간)")
	check(parsed.top[0].hero == "kid" and parsed.top[0].country == "US", "이름표에서 영웅·나라")
	check(not parsed.top[0].mine and parsed.top[1].mine, "내 줄 표시")
	check(Leaderboard.parse("엉터리").top.is_empty(), "엉터리 글은 빈 순위")

	# 화면
	var scene := await open_scene("res://scenes/title/ranking.tscn")
	fake.loads.clear()
	scene._fill()
	await frames(2)
	check(fake.loads == [["B0", Leaderboard.TOP_COUNT]], "한 화면: 열자마자 이 무대 순위표를 불러요")
	fake.board_loaded.emit("B0", '{"top":[{"rank":1,"name":"가가","score":200500,"tag":"kid.US"}],"me":{"rank":57,"name":"나","score":9000,"tag":"prince.KR"}}')
	await frames(2)
	check(scene.list.get_child_count() == 2, "상위 1줄 + 밖이면 내 줄")
	fake.board_loaded.emit("OTHER", '{"top":[],"me":null}')
	await frames(2)
	check(scene.list.get_child_count() == 2, "다른 무대 신호는 무시")
	fake.board_failed.emit("B0", "net")
	await frames(2)
	check(scene.head.text.contains("이 기기 기록"), "실패하면 이 기기 기록을 같은 화면에 보여요")
	check(not scene.has_node("Btn_세계순위") and not scene.has_node("Btn_내기록"), "내 기록/세계 순위 탭이 없어요(한 화면)")
	fake.score_submitted.emit("B0", false, "17 NETWORK_ERROR")
	check(Leaderboard.last_submit.contains("실패") and scene.debug_line.text.contains("17 NETWORK_ERROR"), "점수 올리기 실패 이유가 진단 줄에 보여요")
	fake.score_submitted.emit("B0", true, "new best")
	check(scene.debug_line.text.contains("올리기 성공"), "성공도 진단 줄에 보여요")
	# 위쪽은 비고 내 점수만 있으면(순위 -1) 내 줄 하나라도 보여요
	scene._fill()
	await frames(2)
	fake.board_loaded.emit("B0", '{"top":[],"me":{"rank":-1,"name":"나","score":9000,"tag":"prince.KR"}}')
	await frames(2)
	check(scene.list.get_child_count() == 1 and scene.list.get_child(0) is PanelContainer, "내 점수만 있으면 내 줄을 보여요")
	# 비어 있으면(올린 직후) 한 번 다시 불러요
	scene._fill()
	await frames(2)
	var before: int = fake.loads.size()
	fake.board_loaded.emit("B0", '{"top":[],"me":null}')
	await create_timer(3.3).timeout
	check(fake.loads.size() == before + 1, "비었으면 3초 뒤 한 번 다시 불러요")
	fake.board_loaded.emit("B0", '{"top":[],"me":null}')
	await frames(2)
	check(scene.list.get_child_count() == 1 and scene._retried.has(0), "두 번째로 비면 '아직 아무도' 안내")
	scene.queue_free()
	CloudSaveScript.plugin_override = null
	Leaderboard.ids_override = []
	# 시즌: 새 ID가 없으면 앞 시즌을 쓰고, 시즌이 오르면 이 기기 기록만 비워요
	var CC := preload("res://scripts/cloud_config.gd")
	check(CC.ids_for_season(2) == CC.BOARD_IDS, "시즌 2 ID가 비어 있으면 시즌 1을 써요")
	Remote.cache_path = "user://test_remote_lb.json"
	Save._add_board({"stage": 0, "hero": "a", "time": 50.0})
	check(Save.survivor_board(0).size() >= 1, "기록 하나")
	Remote.apply_text(JSON.stringify({"format": 1, "leaderboard_season": 2}))
	check(Save.survivor_board(0).is_empty(), "시즌이 오르면 이 기기 기록이 비어요")
	Save._add_board({"stage": 0, "hero": "a", "time": 60.0})
	check(Save.survivor_board(0).size() == 1, "새 시즌 기록은 남아요")
	Remote.reset()
	Remote.apply_text(JSON.stringify({"format": 1, "leaderboard_season": 1}))
	check(Save.survivor_board(0).size() == 1, "시즌 숫자가 내려가도 안 지워요")
	Remote.reset()
	fake.free()
