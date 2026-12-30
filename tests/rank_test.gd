extends "res://tests/test_base.gd"
## 서버 순위표: 서명·올리기·실패 때 모아 두기·읽기·시즌 보상. 가짜 서버(tests/fake_rank_server.py)로 확인해요.
## 실행: python3 tests/fake_rank_server.py & godot --headless --path . -s tests/rank_test.gd

const Rank := preload("res://scripts/rank.gd")
const Remote := preload("res://scripts/remote_config.gd")
const NameFilter := preload("res://tests/name_filter_words.gd")
const PORT := 8767


func _run() -> void:
	Save.path = "user://test_rank_save.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	Remote.cache_path = "user://test_remote_rank.json"
	Remote.reset()
	# 서버 닉네임 금칙어가 게임 금칙어와 같아야 해요
	var gs := FileAccess.get_file_as_string("res://tools/rank-server/Code.gs")
	var missing := 0
	for w in NameFilter.BAD_WORDS:
		if not gs.contains('"%s"' % w):
			missing += 1
			print("서버 금칙어에 없음: ", w)
	check(missing == 0, "서버 금칙어 목록이 name_filter_words.gd 와 같아요")
	check(Rank.make_sig("DEV123456789", 3, 1, 61000).length() == 16, "서명은 16글자")
	check(Rank.make_sig("A", 0, 0, 1) != Rank.make_sig("A", 0, 0, 2), "점수가 다르면 서명도 달라요")
	check(Remote.apply_text('{"format":1,"rank_url":"https://script.google.com/macros/s/AKfy/exec"}') and Remote.rank_url().ends_with("/exec"), "순위표 주소를 받아요")
	Remote.reset()
	check(not Remote.apply_text('{"format":1,"rank_url":"https://evil.example.com/x"}'), "다른 주소는 파일째 무시해요")
	Remote.reset()
	check(not Rank.enabled(), "주소가 비면 서버 순위표를 안 써요")
	Rank.submit(self, 0, 100.0, "prince", "KR")
	check(Save.get_value("pending", {}, "rank").is_empty(), "꺼져 있으면 모으지도 않아요")

	# 연결 안 되는 서버: 모아 둬요
	Rank.url_override = "http://127.0.0.1:%d/exec" % (PORT + 1)
	Rank.submit(self, 0, 100.0, "prince", "KR")
	Rank.submit(self, 0, 80.0, "prince", "KR")    # 더 낮은 기록은 덮지 않아요
	Rank.submit(self, 2, 3.0, "prince", "KR")      # 5초 미만은 버려요
	await create_timer(1.5).timeout
	var pend: Dictionary = Save.get_value("pending", {}, "rank")
	check(pend.size() == 1 and int(pend["0|0"].ms) == 100000, "못 올리면 가장 좋은 기록만 모아 둬요")
	check(not Rank.busy, "실패하면 busy 가 풀려요")
	# 지난 주 기록은 새 시즌에 올리지 않아요
	pend["0|0"]["ym"] = "2000-01"
	Save.set_value("pending", pend, "rank")
	Rank.flush(self)
	check(Save.get_value("pending", {}, "rank").is_empty(), "지난 주 기록은 버려요")
	var wk := int(Rank._ym())
	check(wk % 7 == 4 and wk > 20000, "주 번호는 월요일 날짜(1970-01-05가 월요일=4일째)")

	# 가짜 서버
	Rank.url_override = "http://127.0.0.1:%d/exec" % PORT
	Save.set_nickname("씩씩똥이07")
	Rank.submit(self, 1, 125.0, "ddongyeon", "JP", 1)
	await create_timer(2.0).timeout
	check(Save.get_value("pending", {}, "rank").is_empty(), "올리고 나면 비워요")
	var box := {}
	Rank.load_board(self, 1, 1, func(r: Dictionary) -> void: box.r = r)
	await create_timer(1.5).timeout
	var got: Dictionary = box.get("r", {})
	var parsed := Rank.parse(got)
	check(parsed.top.size() == 1 and parsed.top[0].name == "씩씩똥이07" and is_equal_approx(parsed.top[0].time, 125.0), "닉네임과 시간이 보여요")
	check(parsed.top[0].hero == "ddongyeon" and not parsed.me.is_empty() and parsed.top[0].mine, "내 줄이 표시돼요")
	check(int(got.days_left) == 9, "남은 날을 받아요")

	# 무한의 탑 순위표: 층수가 점수, 더 낮은 층은 덮지 않아요
	Rank.submit_tower(self, 0, "prince", "KR")
	check(Save.get_value("pending", {}, "rank").is_empty(), "0층은 안 올려요")
	Rank.submit_tower(self, 23, "prince", "KR")
	await create_timer(2.0).timeout
	var tbox := {}
	Rank.load_board(self, Rank.TOWER_STAGE, 0, func(r: Dictionary) -> void: tbox.r = r)
	await create_timer(1.5).timeout
	var tp := Rank.parse(tbox.get("r", {}))
	check(tp.top.size() == 1 and int(tp.top[0].floor) == 23, "탑 순위표에 23층이 보여요")

	# 시즌 보상: 한 번만
	var rbox := {}
	Rank.claim_reward(self, func(r: Dictionary) -> void: rbox.r = r)
	await create_timer(1.5).timeout
	var rew: Dictionary = rbox.get("r", {})
	check(rew.tier == "top10" and rew.coins == Rank.reward_coins("top10") and rew.coins > 0, "보상 등급과 똥전")
	check(Save.survivor_coins() == rew.coins, "똥전이 들어와요")
	var abox := {"r": {"x": 1}}
	Rank.claim_reward(self, func(r: Dictionary) -> void: abox.r = r)
	await create_timer(1.5).timeout
	var again: Dictionary = abox.r
	check(again.is_empty() and Save.survivor_coins() == rew.coins, "같은 시즌은 두 번 안 줘요")

	# 순위표 화면: 서버 순위표 + 시즌 보상 단추
	var scene: Control = load("res://scenes/title/ranking.tscn").instantiate() if ResourceLoader.exists("res://scenes/title/ranking.tscn") else null
	if scene == null:
		scene = preload("res://scenes/title/ranking.gd").new()
	root.add_child(scene)
	await create_timer(2.0).timeout
	check(scene.has_node("Btn_시즌보상"), "시즌 보상 단추가 있어요")
	check(scene.head.text.contains("남음"), "남은 날이 보여요: " + scene.head.text)
	scene._show_rewards()
	check(scene.has_node("RewardInfo"), "시즌 보상표 창이 떠요")
	scene.queue_free()
