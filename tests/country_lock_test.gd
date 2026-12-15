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
	check(not s.flag_buttons.has("US") and s.flag_buttons.has("KR"), "열린 나라 국기만 보임")
	s.chosen = "KR"
	Remote._data["open_countries"] = ["KR", "JP"]
	var s3 := await open_scene("res://scenes/title/profile.tscn")
	await frames(3)
	check(s3.flag_buttons.has("JP") and not s3.flag_buttons.has("US"), "나라가 늘면 국기가 나타남")
