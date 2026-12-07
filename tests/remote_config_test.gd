extends "res://tests/test_base.gd"
## 원격 설정 자동 확인이에요: 인터넷이 없을 때, 이상한 파일, 좋은 파일(가짜 서버), 마지막 사본.
## 실행: godot --headless --path . -s tests/remote_config_test.gd

const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Ads := preload("res://scripts/ads.gd")
const AppVersion := preload("res://scripts/app_version.gd")
const PORT := 18765

var _server := TCPServer.new()
var _reply := ""


func _run() -> void:
	Remote.cache_path = "user://test_remote_config.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()

	# 1) 기본값
	check(Remote.num("enemy_hp_mult") == 1.0 and Remote.on("ads") and Remote.notice() == "", "아무 파일도 없으면 기본값")
	check(FileAccess.file_exists("res://config/remote_config.json") and Remote.parse(FileAccess.get_file_as_string("res://config/remote_config.json")) != null, "저장소의 설정 파일이 검사를 통과해요")
	var base_hp := _golem_hp()

	# 2) 인터넷 없음 (아무도 안 듣는 주소) → 기본값 그대로, 기다리다 멈추지 않아요
	var t0 := Time.get_ticks_msec()
	var got = await _fetch("http://127.0.0.1:%d/none.json" % (PORT + 1))
	check(got == false and Remote.source == "default", "받기 실패하면 기본값을 써요")
	check(Time.get_ticks_msec() - t0 < int(Remote.TIMEOUT * 1000) + 1500, "짧은 시간 안에 포기해요")

	# 3) 이상한 파일들은 통째로 무시
	for bad in ["이건 JSON 아님", "[1,2]", '{"format": 2, "coin_mult": 3}', '{"format":1,"coin_mult":"많이"}', '{"format":1,"switches":{"ads":"no"}}']:
		check(Remote.parse(bad) == null, "이상한 파일 무시: " + bad)
	_serve("<html>404</html>")
	got = await _fetch(_url())
	check(got == false and Remote.num("coin_mult") == 1.0, "가짜 서버가 이상한 글을 주면 기본값 유지")

	# 4) 좋은 파일 (가짜 서버) → 적용 + 마지막 사본 저장
	Remote.reset()
	_serve('{"format":1,"enemy_hp_mult":99,"coin_mult":2,"boss_hp_mult":{"golem":0.5},"mid_boss_off":["golem"],"switches":{"ads":false,"tester_gift":false},"notice":"공지 시험","unknown":1}')
	got = await _fetch(_url())
	check(got == true and Remote.source == "remote", "좋은 파일을 받아서 적용해요")
	check(Remote.num("enemy_hp_mult") == 3.0, "너무 큰 숫자는 범위 끝(3.0)으로 잘려요")
	check(Remote.num("coin_mult") == 2.0 and Remote.notice() == "공지 시험", "똥전 배수와 알림 글")
	check(not Remote.on("ads") and not Ads.available(), "광고 스위치를 끄면 광고 버튼이 안 나와요")
	check(not Remote.on("tester_gift") and Save.grant_tester_gift() == 0, "테스터 선물 스위치를 끄면 주지 않아요")
	check(is_equal_approx(_golem_hp(), base_hp * 3.0 * 0.5), "골렘 체력 = 기본 x 적 배수 x 골렘 배수")
	check(not _mid_boss_spawns("golem"), "끈 중간 보스(골렘)는 나오지 않아요")
	check(FileAccess.file_exists(Remote.cache_path), "마지막으로 잘 받은 사본을 남겨요")
	var title = await open_scene("res://scenes/title/title_screen.tscn")
	title._show_notice()
	check(title.has_node("RemoteNotice"), "처음 화면에 알림 글이 떠요")
	current_scene.queue_free()
	await frames(2)

	# 5) 앱을 다시 켜고 인터넷이 없으면 → 마지막 사본
	Remote.reset()
	check(Remote.num("coin_mult") == 2.0 and Remote.source == "cache", "다시 켜면 받기 전에도 마지막 사본 값을 써요")
	got = await _fetch("http://127.0.0.1:%d/none.json" % (PORT + 1))
	check(got == false and Remote.num("coin_mult") == 2.0, "받기 실패해도 마지막 사본 값을 유지해요")

	# 6) 저장소 기본 파일 = 기본값과 같아요
	Remote.reset()
	Remote.apply_text(FileAccess.get_file_as_string("res://config/remote_config.json"))
	check(Remote.num("enemy_hp_mult") == 1.1 and Remote.on("ads") and Remote.on("tester_gift") and is_equal_approx(_golem_hp(), base_hp) and _mid_boss_spawns("golem"), "저장소 파일은 지금 게임과 똑같은 값")
	check(not Remote.update_available(AppVersion.VERSION_CODE), "저장소 파일의 최신 버전 번호가 이 앱보다 크지 않아요 (잘못 스토어로 보내지 않게)")

	# 7) 업데이트 확인: 앱 버전 번호 = export_presets.cfg, 더 큰 번호면 켤 때 스토어로
	var preset := FileAccess.get_file_as_string("res://export_presets.cfg")
	var m := RegEx.create_from_string("version/code=(\\d+)").search(preset)
	check(m != null and int(m.get_string(1)) == AppVersion.VERSION_CODE, "앱 안 버전 번호가 export_presets.cfg 와 같아요")
	var mn := RegEx.create_from_string("version/name=\"([^\"]+)\"").search(preset)
	check(mn != null and mn.get_string(1) == AppVersion.VERSION_NAME, "앱 안 버전 이름이 export_presets.cfg 와 같아요")
	Remote.reset()
	DirAccess.remove_absolute(Remote.cache_path)
	check(not Remote.update_available(AppVersion.VERSION_CODE), "설정이 없으면 업데이트 없음 (평소처럼 시작)")
	_serve('{"format":1,"latest_version_code":%d}' % AppVersion.VERSION_CODE)
	got = await _fetch(_url())
	check(got and not Remote.update_available(AppVersion.VERSION_CODE), "같은 번호면 스토어로 안 가요")
	_serve('{"format":1,"latest_version_code":%d}' % (AppVersion.VERSION_CODE + 1))
	Remote.reset()
	got = await _fetch(_url())
	check(got and Remote.update_available(AppVersion.VERSION_CODE), "더 큰 번호면 새 업데이트가 있어요")
	check(Remote.parse('{"format":1,"latest_version_code":"108"}') == null, "번호가 글자면 파일 전체를 무시해요")
	title = await open_scene("res://scenes/title/title_screen.tscn")
	title._update_asked = false
	title.dialog_everywhere = true
	check(title._check_update() == true and title.get_node_or_null("UpdateDialog") != null, "처음 화면에 업데이트 안내 창이 떠요")
	check(title.get_node("UpdateDialog").find_child("Btn_업데이트", true, false) != null and title.get_node("UpdateDialog").find_child("Btn_나중에", true, false) != null, "업데이트하기·나중에 단추가 있어요")
	title.get_node("UpdateDialog").find_child("Btn_나중에", true, false).pressed.emit()
	await frames(2)
	check(title.get_node_or_null("UpdateDialog") == null and title._check_update() == false, "나중에를 누르면 닫히고 이번에는 다시 안 떠요")
	title._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(title._update_asked == false, "앱을 다시 앞으로 가져오면 다시 안내해요")
	current_scene.queue_free()
	await frames(2)
	# 받기에 실패해도 마지막 사본에 새 번호가 있으면 안내해요 (예전에는 건너뛰었어요)
	Remote.reset()
	got = await _fetch("http://127.0.0.1:%d/none.json" % (PORT + 1))
	check(got == false and Remote.update_available(AppVersion.VERSION_CODE), "받기 실패해도 사본의 새 번호를 써요")
	title = await open_scene("res://scenes/title/title_screen.tscn")
	title._update_asked = false
	title._on_remote_config(got)
	check(title.get_node_or_null("UpdateDialog") != null, "받기에 실패해도 사본에 새 버전이 있으면 안내 창이 떠요")
	current_scene.queue_free()
	await frames(2)
	# 받는 중에 또 부르면 둘 다 결과를 받아요 (로딩 화면이 먼저 시작, 처음 화면이 이어받기)
	Remote.reset()
	var calls := [0]
	Remote.fetch(self, func(_ok: bool) -> void: calls[0] += 1, "http://127.0.0.1:%d/none.json" % (PORT + 1))
	Remote.fetch(self, func(_ok: bool) -> void: calls[0] += 1)
	var t1 := Time.get_ticks_msec()
	while calls[0] < 2 and Time.get_ticks_msec() - t1 < 15000:
		await frames(1)
	check(calls[0] == 2, "받는 중에 부른 쪽도 결과를 받아요")
	preload("res://scenes/title/title_screen.gd").dialog_everywhere = false

	DirAccess.remove_absolute(Remote.cache_path)
	_server.stop()


func _golem_hp() -> float:
	var r := Rules.new()
	return float(r.spawn_enemy("golem", Vector2.ZERO).hp)


func _mid_boss_spawns(kind: String) -> bool:
	var r := Rules.new()
	r.time = 400.0
	r._spawn(0.0, [])
	for e in r.enemies:
		if e.kind == kind:
			return true
	return false


func _url() -> String:
	return "http://127.0.0.1:%d/remote_config.json" % PORT


func _serve(body: String) -> void:
	_reply = body
	if not _server.is_listening():
		_server.listen(PORT, "127.0.0.1")


func _fetch(url: String) -> bool:
	var box := {"done": false, "ok": false}
	Remote._started = false
	Remote.fetch(self, func(ok: bool) -> void:
		box.done = true
		box.ok = ok, url)
	var peers := []
	while not box.done:
		if _server.is_listening() and _server.is_connection_available():
			peers.append(_server.take_connection())
		for p: StreamPeerTCP in peers:
			p.poll()
			if p.get_status() == StreamPeerTCP.STATUS_CONNECTED and p.get_available_bytes() > 0:
				p.get_utf8_string(p.get_available_bytes())
				var b := _reply.to_utf8_buffer()
				p.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % b.size()).to_utf8_buffer() + b)
				p.disconnect_from_host()
		await process_frame
	return box.ok
