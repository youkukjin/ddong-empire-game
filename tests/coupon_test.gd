extends "res://tests/test_base.gd"
## 쿠폰 확인: 서버 대답 읽기·상한·틀리면 쉬기·서버 주소 검사·화면. 진짜 서버 없이 이 컴퓨터의 가짜 서버로 확인해요.
## 실행: python3 tests/fake_coupon_server.py & godot --headless --path . -s tests/coupon_test.gd

const Coupon := preload("res://scripts/coupon.gd")
const CouponUI := preload("res://scenes/title/coupon_ui.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Runes := preload("res://scenes/survivor/runes.gd")


func _run() -> void:
	check(Coupon.normalize("abcd efgh-jklm") == "ABCDEFGHJKLM", "소문자·공백·줄은 정리돼요")
	var d := Coupon.device_id()
	check(d.length() == 12 and Coupon.device_id() == d, "기기 번호는 한 번 만들면 그대로예요")
	# 서버 주소 검사
	Remote.cache_path = "user://test_remote_coupon.json"
	Remote.reset()
	check(Remote.apply_text('{"format":1,"coupon_url":"https://script.google.com/macros/s/AKfy/exec"}') and Remote.coupon_url().ends_with("/exec"), "구글 Apps Script 주소만 받아요")
	Remote.reset()
	check(not Remote.apply_text('{"format":1,"coupon_url":"https://evil.example.com/x"}'), "다른 주소는 파일째 무시해요")
	Remote.reset()
	check(not Coupon.enabled(), "주소가 비어 있으면 쿠폰은 꺼져 있어요")
	check(FileAccess.get_file_as_string("res://config/remote_config.json").contains("coupon_url"), "원격 설정 파일에 coupon_url 칸이 있어요")
	# 서버 대답 읽기
	var r := Coupon.apply_reply('{"ok":true,"coins":999999,"rune_grade":3,"rune_n":9}')
	check(r.ok and r.coins == Coupon.MAX_COINS and r.runes.size() == Coupon.MAX_RUNES, "받은 보상은 상한으로 잘려요")
	check(Save.survivor_coins() == Coupon.MAX_COINS, "똥전이 더해져요")
	var n := 0
	for rid in Runes.owned():
		n += int(rid[1])
	check(n == 3, "룬이 주머니에 들어가요")
	check(not Coupon.apply_reply('{"ok":false,"msg":"이미 쓴 쿠폰이에요"}').ok and Save.survivor_coins() == Coupon.MAX_COINS, "안 되는 대답엔 안 줘요")
	check(not Coupon.apply_reply("<html>").ok, "이상한 대답은 안전하게 막아요")
	Coupon.fails = 0
	for i in Coupon.LOCK_AFTER:
		r = Coupon.apply_reply('{"ok":false,"bad":true,"msg":"없는 코드예요"}')
	check("쉬어요" in r.msg, "틀린 코드를 여러 번 치면 잠깐 쉬어요")
	var got := []
	Coupon.redeem(self, "ABCD-EFGH-JKLM", func(x: Dictionary) -> void: got.append(x), "http://127.0.0.1:8765/exec")
	check(got.size() == 1 and "쉬" in got[0].msg, "쉬는 동안엔 서버에 묻지 않아요")
	Coupon.locked_until = 0.0
	# 진짜로 HTTP 주고받기 (가짜 서버)
	Coupon.redeem(self, "ABCD-EFGH-JKLM", func(x: Dictionary) -> void: got.append(x), "http://127.0.0.1:8765/exec")
	for i in 200:
		if got.size() > 1:
			break
		await create_timer(0.05).timeout
	check(got.size() > 1 and got[1].ok and got[1].coins == 1000, "서버에서 받은 보상을 줘요 " + str(got))
	# 화면
	var scene := Node.new()
	root.add_child(scene)
	var ui := CouponUI.open(scene, "http://127.0.0.1:8765/exec")
	check(ui != null and ui.find_child("CodeEdit", true, false) != null and CouponUI.open(scene) == ui, "쿠폰 창이 열리고 하나만 떠요")
	ui.find_child("CodeEdit", true, false).text = "short"
	ui.find_child("Btn_받기", true, false).emit_signal("pressed")
	check("12글자" in ui.find_child("Msg", true, false).text, "짧은 코드는 알려 줘요")
	scene.queue_free()
