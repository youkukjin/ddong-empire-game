extends "res://tests/test_base.gd"
## 나라 잠금 확인 (원격 설정 open_countries)
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Remote._ensure_cache()
	check(Remote.country_open("US", "KR"), "목록 비면 전부 열림")
	Remote._data["open_countries"] = ["KR"]
	check(Remote.country_open("KR", "KR") and not Remote.country_open("US", "KR"), "KR만 열면 US 잠김")
	check(Remote.country_open("JP", "JP"), "이미 고른 나라는 계속 열림")
	var s := await open_scene("res://scenes/title/profile.tscn")
	await frames(3)
	check(s.get_node("Flag_US").has_node("Lock") and not s.get_node("Flag_KR").has_node("Lock"), "화면에 자물쇠")
	s.get_node("Flag_US").pressed.emit()
	check(s.chosen == "KR", "잠긴 나라는 못 고름")
