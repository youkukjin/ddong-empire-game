extends "res://tests/test_base.gd"
## 30일 출석 똥통 확인: 하루 한 번, 빠진 날은 벌 없음, 30일 뒤 새 판, 원격 설정.
## 실행: godot --headless --path . -s tests/attendance_test.gd

const Attendance := preload("res://scripts/attendance.gd")
const Remote := preload("res://scripts/remote_config.gd")
const AttendanceUI := preload("res://scenes/title/attendance_ui.gd")


func _run() -> void:
	Remote.cache_path = "user://test_remote_attend.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote.reset()
	Attendance.fake_today = "2026-11-30"
	check(Attendance.can_claim() and Attendance.next_day() == 1, "처음엔 1일째 똥통을 열 수 있어요")
	var r := Attendance.claim()
	check(r.day == 1 and r.coins == Attendance.REWARDS[0] and Save.survivor_coins() == Attendance.REWARDS[0], "1일째 똥전을 받아요")
	check(Attendance.claim().is_empty() and not Attendance.can_claim(), "같은 날엔 다시 못 열어요")
	Attendance.fake_today = "2026-11-29"
	check(not Attendance.can_claim(), "시계를 뒤로 돌려도 못 열어요")
	Attendance.fake_today = "2026-12-05"
	r = Attendance.claim()
	check(r.day == 2, "며칠 빠져도 끊기지 않고 다음 칸(2일째)이에요")
	# 30일 채우기
	var total := Attendance.REWARDS[0] + Attendance.REWARDS[1]
	for i in range(3, 31):
		Attendance.fake_today = "2027-01-%02d" % i
		r = Attendance.claim()
		total += int(r.coins)
	check(r.day == 30 and r.coins == 4000 and Attendance.claimed() == 30, "30일째는 큰 똥통 4000")
	check(Save.survivor_coins() == total, "받은 똥전이 모두 더해졌어요 (%d)" % total)
	check(Attendance.board_claimed() == 30, "30일째 받은 날은 판이 꽉 찬 채로 보여요")
	Attendance.fake_today = "2027-02-01"
	check(Attendance.board_claimed() == 0 and Attendance.next_day() == 1, "다음 날은 새 판 1일째부터")
	r = Attendance.claim()
	check(r.day == 1 and Attendance.claimed() == 1, "새 판 1일째를 받아요")
	check(Attendance.is_milestone(7) and Attendance.is_milestone(14) and not Attendance.is_milestone(8), "7·14·21·30일째가 큰 날")

	# 원격 설정
	check(Remote.apply_text(FileAccess.get_file_as_string("res://config/remote_config.json")) and Remote.attend_rewards() == Attendance.REWARDS and Remote.on("attendance"), "저장소 설정 파일의 출석 똥전은 게임 기본값과 같아요")
	var rw := []
	for i in 30:
		rw.append(10 * (i + 1))
	check(Remote.apply_text(JSON.stringify({"format": 1, "attend_rewards": rw})), "원격 설정 30칸을 받아요")
	check(Attendance.reward(1) == 10 and Attendance.reward(30) == 300, "원격 설정 똥전 수를 써요")
	check(not Remote.apply_text(JSON.stringify({"format": 1, "attend_rewards": [1, 2, 3]})), "30칸이 아니면 파일 전체를 무시해요")
	check(Remote.apply_text(JSON.stringify({"format": 1, "switches": {"attendance": false}})), "끄기 스위치를 받아요")
	check(not Attendance.enabled() and not Attendance.can_claim() and Attendance.reward(2) == Attendance.REWARDS[1], "끄면 못 열고, 칸 수는 기본값")
	var title = await open_scene("res://scenes/title/title_screen.tscn")
	check(title.find_child("Btn_출석", true, false) == null, "끄면 처음 화면에 출석 단추가 없어요")
	Remote.reset()
	DirAccess.remove_absolute(Remote.cache_path)

	# 처음 화면: 빨간 점, 창 열고 똥통 열기
	Attendance.fake_today = "2027-02-02"
	var before := Save.survivor_coins()
	title = await open_scene("res://scenes/title/title_screen.tscn")
	var btn: Control = title.find_child("Btn_출석", true, false)
	check(btn != null and btn.get_node("Badge").visible, "오늘 안 열었으면 단추에 빨간 점")
	(btn as Button).pressed.emit()
	await frames(3)
	var ui = title.get_node_or_null("Attendance")
	check(ui != null, "단추를 누르면 출석판이 열려요")
	(ui.find_child("Btn_똥통열기", true, false) as Button).pressed.emit()
	await create_timer(2.0).timeout
	check(Save.survivor_coins() == before + Attendance.REWARDS[1] and Attendance.claimed() == 2, "똥통을 열면 2일째 똥전이 들어와요")
	check(ui.open_btn.disabled, "연 뒤에는 열기 단추가 잠겨요")
	ui.close_ui()
	await frames(2)
	check(not btn.get_node("Badge").visible, "창을 닫으면 빨간 점이 사라져요")

	# 출석 시즌: 정식 오픈 때 모두 1일째로
	Attendance.fake_today = "2027-02-03"
	Attendance.claim()
	var coins_now := Save.survivor_coins()
	check(Attendance.claimed() == 3, "시즌 1에서 3일째까지 받았어요")
	check(Remote.apply_text(JSON.stringify({"format": 1, "attendance_season": 2})), "시즌 2를 받아요")
	check(Attendance.claimed() == 0 and Save.survivor_coins() == coins_now, "시즌이 올라가면 출석 칸만 0, 똥전은 그대로")
	check(not Attendance.can_claim(), "오늘 이미 열었으면 오늘은 못 열어요")
	Attendance.fake_today = "2027-02-04"
	check(Attendance.claim().day == 1, "다음 날 1일째를 받아요")
	check(Attendance.claimed() == 1, "같은 시즌에선 다시 안 지워져요")
	# 클라우드에서 예전 시즌 기록을 받아도 맞춰져요
	var old := ConfigFile.new()
	old.set_value("attend", "day", 20)
	old.set_value("attend", "last_date", "2027-01-01")
	check(Save.import_text(old.encode_to_text()), "클라우드의 예전 기록(시즌 표시 없음, 20일째)을 받아요")
	check(Attendance.claimed() == 0, "예전 시즌 기록은 읽을 때 1일째로 돌아가요")
	# 예전 설정 사본(시즌 1)이면 지우지 않아요
	Attendance.fake_today = "2027-02-05"
	Attendance.claim()
	Remote.reset()
	check(Remote.apply_text(JSON.stringify({"format": 1, "attendance_season": 1})) and Attendance.claimed() == 1, "시즌 숫자가 내려가도 지우지 않아요")
	Remote.reset()
	Attendance.fake_today = ""
