extends "res://tests/test_base.gd"
## 운영자 모드 확인: 코드가 맞으면 광고 없이 바로 보상, 다시 넣으면 꺼져요.
## 실행: godot --headless --path . -s tests/operator_test.gd
const Ads := preload("res://scripts/ads.gd")
const Operator := preload("res://scripts/operator_mode.gd")


class FakeAd extends Object:
	var inits := 0
	func initialize() -> void:
		inits += 1
	func is_rewarded_loaded() -> bool:
		return false
	func load_rewarded(_u: String) -> void:
		inits += 100
	func show_rewarded() -> void:
		inits += 1000


func _run() -> void:
	var fake := FakeAd.new()
	Ads.plugin_override = fake
	check(not Operator.is_on(), "처음엔 꺼져 있어요")
	check(Operator.try_code("ABCDEFGHJKLM") == "", "틀린 코드는 아무 일 없어요")
	check(not Operator.is_on(), "틀린 코드로 안 켜져요")
	var f := FileAccess.open("res://tests/operator_code.txt", FileAccess.READ) if FileAccess.file_exists("res://tests/operator_code.txt") else null
	if f:
		check(Operator.try_code(f.get_as_text().strip_edges()) != "", "맞는 코드는 켜져요")
		var got: Array = []
		var n := Node.new()
		root.add_child(n)
		Ads.show_rewarded(n, "revive", func(ok: bool) -> void: got.append(ok))
		check(got == [true], "광고 없이 바로 보상")
		check(fake.inits == 0, "광고 SDK를 건드리지 않아요")
		Operator.try_code(f.get_as_text().strip_edges())
		check(not Operator.is_on(), "다시 넣으면 꺼져요")
	check(Operator.hash_of("x") != Operator.CODE_HASH, "해시가 코드 글자 그대로가 아니에요")
