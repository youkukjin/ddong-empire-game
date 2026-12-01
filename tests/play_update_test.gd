extends "res://tests/test_base.gd"
## 자동 강제 업데이트(플레이 인앱 즉시 업데이트) 흐름 자동 확인이에요.
## 진짜 플레이 대신 가짜 플러그인(신호만 같아요)을 끼워요.
## 실행: godot --headless --path . -s tests/play_update_test.gd
const PlayUpdateScript := preload("res://scripts/play_update.gd")
const Remote := preload("res://scripts/remote_config.gd")
const AppVersion := preload("res://scripts/app_version.gd")


class FakePlay extends Object:
	signal update_checked(state: String, code: int)
	signal update_finished(result: String)
	signal update_error(message: String)

	var state := "none"
	var code := 0
	var error := ""
	var checks := 0
	var starts := 0
	var flow_result := "canceled"   # 플레이 창을 띄웠을 때 결과

	func check_update() -> void:
		checks += 1
		if error != "":
			update_error.emit.call_deferred(error)
		else:
			update_checked.emit.call_deferred(state, code)

	func start_immediate() -> void:
		starts += 1
		update_finished.emit.call_deferred(flow_result)


var pu: Node


func _run() -> void:
	Remote.cache_path = "user://play_update_test_remote.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote._started = true    # 진짜 주소에서 받지 않아요
	Save.set_value("tester_gift_given", true, "gift")
	pu = root.get_node("PlayUpdate")
	check(pu != null, "PlayUpdate 자동 로드가 있어요")
	check(not pu.available(), "컴퓨터에서는(플러그인 없음) 플레이에 묻지 않아요")
	pu.check(true)
	check(not pu.checking, "플러그인이 없으면 아무 일도 안 해요")

	# 1) 최신이에요 -> 아무 창도 안 떠요
	var fake := FakePlay.new()
	_attach(fake)
	pu.check(true)
	await frames(3)
	check(fake.checks == 1 and fake.starts == 0 and not pu.play_available, "최신이면 플레이 창을 띄우지 않아요")
	check(not pu.needs_dialog(), "최신이면 우리 창도 안 떠요")

	# 2) 새 버전 있음 -> 플레이 즉시 업데이트 창을 바로 띄워요
	fake.state = "available"
	fake.code = AppVersion.VERSION_CODE + 1
	fake.flow_result = "ok"
	pu.check(true)
	await frames(3)
	check(fake.starts == 1 and pu.play_available and pu.play_code == AppVersion.VERSION_CODE + 1,
		"플레이에 새 버전이 있으면 숫자를 손으로 안 올려도 플레이 업데이트 창을 바로 띄워요")
	check(not pu.needs_dialog(), "업데이트가 잘 되면 우리 창은 필요 없어요")

	# 3) 받는 중이던 업데이트 -> 다시 띄워요
	fake.state = "in_progress"
	pu.check(true)
	await frames(3)
	check(fake.starts == 2, "받다가 나간 업데이트는 다시 창을 띄워요")

	# 4) 뒤로 가기로 닫음 -> 닫을 수 없는 우리 창으로 막아요
	fake.state = "available"
	fake.flow_result = "canceled"
	pu.check(true)
	await frames(3)
	check(pu.declined and pu.needs_dialog(), "플레이 창을 닫으면 우리 창으로 막아요")
	check(pu.can_retry_play(), "우리 창의 버튼은 플레이 창을 다시 띄워요")
	var before: int = fake.starts
	pu.check(not pu.declined)    # 앱을 다시 앞으로 가져왔을 때 (처음 화면과 같은 부름)
	await frames(3)
	check(fake.starts == before, "닫고 돌아오면 플레이 창을 계속 다시 띄우지 않고 우리 창이 막아요")
	pu.start_now()
	await frames(3)
	check(fake.starts == before + 1, "업데이트하기 버튼을 누르면 플레이 창을 다시 띄워요")

	# 5) 즉시 업데이트를 못 함 -> 스토어 페이지로
	_attach(FakePlay.new())
	var f2: FakePlay = PlayUpdateScript.plugin_override
	f2.state = "available_no_immediate"
	f2.code = AppVersion.VERSION_CODE + 3
	pu.check(true)
	await frames(3)
	check(f2.starts == 0 and pu.needs_dialog() and not pu.can_retry_play(),
		"플레이가 즉시 업데이트를 못 해 주면 우리 창이 막고 버튼은 스토어 페이지를 열어요")

	# 6) 플레이에 못 물어봄 -> 원격 설정 숫자(백업)로만
	_attach(FakePlay.new())
	var f3: FakePlay = PlayUpdateScript.plugin_override
	f3.error = "Install Error(-10): The app is not owned by any user on this device"
	pu.check(true)
	await frames(3)
	check(not pu.play_available and not pu.needs_dialog() and pu.last_error != "", "플레이에 못 물어보면 플레이 쪽은 조용해요")

	# 7) 처음 화면: 플레이 창을 닫으면 "나중에" 없는 창이 떠요
	var f4 := FakePlay.new()
	f4.state = "available"
	f4.code = AppVersion.VERSION_CODE + 1
	f4.flow_result = "canceled"
	_attach(f4)
	Remote.apply_text('{"format":1,"latest_version_code":0}')    # 숫자는 안 올렸어요
	# 처음 화면 글은 자동 로드(PlayUpdate)를 쓰니까 미리 불러오지 않고 여기서 불러요
	var TitleScript: Script = load("res://scenes/title/title_screen.gd")
	TitleScript.dialog_everywhere = true
	TitleScript._update_asked = false
	var title := await open_scene("res://scenes/title/title_screen.tscn")
	await frames(10)
	check(f4.starts == 1, "처음 화면이 켜지면 플레이에게 물어보고 업데이트 창을 띄워요")
	var dlg: Node = title.get_node_or_null("UpdateDialog")
	check(dlg != null, "플레이 창을 닫으면 처음 화면에 업데이트 창이 떠요 (원격 숫자를 안 올렸어도)")
	check(dlg != null and dlg.find_child("Btn_나중에", true, false) == null, "그 창에는 나중에 버튼이 없어요")
	var go: Button = dlg.find_child("Btn_업데이트", true, false) if dlg else null
	check(go != null, "업데이트하기 버튼이 있어요")
	if go:
		go.pressed.emit()
		await frames(3)
		check(f4.starts == 2, "업데이트하기를 누르면 플레이 업데이트 창을 다시 띄워요")

	# 8) 플레이 쪽이 조용해도(예전 폰처럼) 원격 숫자가 크면 예전 창이 그대로 떠요
	change_scene_to_file("res://scenes/title/loading_screen.tscn")
	await frames(3)
	_attach(null)
	Remote.apply_text('{"format":1,"latest_version_code":%d}' % (AppVersion.VERSION_CODE + 1))
	var t2 := await open_scene("res://scenes/title/title_screen.tscn")
	TitleScript._update_asked = false
	t2._check_update()
	await frames(3)
	check(t2.get_node_or_null("UpdateDialog") != null, "원격 설정 숫자가 크면 예전처럼 업데이트 창이 떠요 (백업)")

	# 9) 숫자는 큰데 플레이는 받을 게 없다고 함 -> 막지 않아요 (무한 반복 방지)
	var f5 := FakePlay.new()
	f5.state = "none"
	change_scene_to_file("res://scenes/title/loading_screen.tscn")
	await frames(3)
	_attach(f5)
	TitleScript._update_asked = false
	var t3 := await open_scene("res://scenes/title/title_screen.tscn")
	await frames(10)
	check(pu.says_latest(), "플레이가 받을 새 버전이 없다고 답했어요")
	check(t3.get_node_or_null("UpdateDialog") == null or t3.get_node("UpdateDialog").is_queued_for_deletion(),
		"숫자가 커도 플레이에 받을 게 없으면 업데이트 창으로 막지 않아요 (무한 반복 안 함)")

	TitleScript.dialog_everywhere = false
	_attach(null)
	DirAccess.remove_absolute(Remote.cache_path)


func _attach(p: Object) -> void:
	PlayUpdateScript.plugin_override = p
	pu.start()
