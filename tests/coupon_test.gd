extends "res://tests/test_base.gd"
## 쿠폰 확인: 코드 맞추기·보상 상한·한 번만·기한·끄기·틀린 코드 잠깐 쉬기·화면.
## 실행: godot --headless --path . -s tests/coupon_test.gd

const Coupon := preload("res://scripts/coupon.gd")
const CouponUI := preload("res://scenes/title/coupon_ui.gd")
const Runes := preload("res://scenes/survivor/runes.gd")


func _run() -> void:
	var code := "ABCD-EFGH-JKLM"
	var h := Coupon.hash_of(Coupon.normalize(code))
	check(Coupon.normalize("abcd efgh-jklm") == "ABCDEFGHJKLM", "소문자·공백·줄은 정리돼요")
	check(h == ("ddong-coupon-v1:ABCDEFGHJKLM").sha256_text(), "해시는 운영 웹과 같은 방식이에요")
	var text := JSON.stringify({"format": 1, "coupons": [
		{"id": "t1", "h": h, "coins": 999999, "rune_grade": 3, "rune_n": 9, "exp": "2026-12-31"},
		{"id": "bad", "h": "xyz"},
		{"id": "old", "h": Coupon.hash_of("AAAAAAAAAAAA"), "coins": 5, "exp": "2026-01-01"},
		{"id": "off", "h": Coupon.hash_of("BBBBBBBBBBBB"), "coins": 5, "off": true},
	]})
	var list = Coupon.parse(text)
	check(list != null and list.size() == 3, "모양이 틀린 쿠폰만 빠져요")
	check(Coupon.parse("{") == null and Coupon.parse('{"format":2,"coupons":[]}') == null, "파일이 틀리면 무시해요")
	check(list[0].coins == Coupon.MAX_COINS and list[0].rune_grade == Coupon.MAX_RUNE_GRADE and list[0].rune_n == Coupon.MAX_RUNES, "보상은 상한으로 잘려요")
	var r := Coupon.redeem(code, list, "2026-12-10")
	check(r.ok and r.coins == Coupon.MAX_COINS and r.runes.size() == 3, "맞는 코드는 똥전과 룬을 줘요")
	check(Save.survivor_coins() == Coupon.MAX_COINS, "똥전이 더해져요")
	var n := 0
	for rid in Runes.owned():
		n += int(rid[1])
	check(n == 3, "룬 3개가 주머니에 들어가요")
	r = Coupon.redeem(code, list, "2026-12-10")
	check(not r.ok and "이미" in r.msg and Save.survivor_coins() == Coupon.MAX_COINS, "같은 쿠폰은 한 번만")
	check(not Coupon.redeem("AAAA-AAAA-AAAA", list, "2026-12-10").ok, "기한 지난 쿠폰은 안 돼요")
	check(not Coupon.redeem("BBBB-BBBB-BBBB", list, "2026-12-10").ok, "끈 쿠폰은 안 돼요")
	Coupon.fails = 0
	for i in Coupon.LOCK_AFTER:
		r = Coupon.redeem("CCCC-CCCC-CCCC", list, "2026-12-10")
	check("쉬어요" in r.msg, "틀린 코드를 여러 번 치면 잠깐 쉬어요")
	check(not Coupon.redeem(code, list, "2026-12-10").ok and "초" in Coupon.redeem(code, list).msg, "쉬는 동안엔 맞는 코드도 안 돼요")
	Coupon.locked_until = 0.0
	# 화면
	var scene := Node.new()
	root.add_child(scene)
	var ui := CouponUI.open(scene, [])
	check(ui != null and ui.find_child("CodeEdit", true, false) != null, "쿠폰 창이 열려요")
	var again := CouponUI.open(scene, [])
	check(again == ui, "두 번 눌러도 창은 하나")
	ui.find_child("CodeEdit", true, false).text = "ABCD-EFGH-JKLM"
	ui.find_child("Btn_받기", true, false).emit_signal("pressed")
	check("없는 코드" in ui.find_child("Msg", true, false).text, "없는 코드는 알려 줘요")
	scene.queue_free()
