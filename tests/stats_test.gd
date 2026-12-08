extends "res://tests/test_base.gd"
## 익명 통계: 모으기·보내기·끄기·실패해도 남기기. 가짜 서버(tests/fake_stats_server.py)로 확인해요.
## 실행: python3 tests/fake_stats_server.py & godot --headless --path . -s tests/stats_test.gd

const Stats := preload("res://scripts/stats.gd")
const Remote := preload("res://scripts/remote_config.gd")
const PORT := 8766


func _run() -> void:
	Save.path = "user://test_stats_save.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	Stats.today_override = "2026-12-08"
	Stats.count("ad_revive")
	Stats.count("ad_revive")
	Stats.count("run")
	var pend: Dictionary = Save.get_value("pending", {}, "stats")
	check(int(pend["2026-12-08"]["ad_revive"]) == 2 and int(pend["2026-12-08"]["run"]) == 1, "횟수를 모아 둬요")
	Remote.cache_path = "user://test_remote_stats.json"
	Remote.reset()
	check(Remote.apply_text('{"format":1,"stats_url":"https://script.google.com/macros/s/AKfy/exec"}') and Remote.stats_url().ends_with("/exec"), "통계 주소를 받아요")
	Remote.reset()
	check(not Remote.apply_text('{"format":1,"stats_url":"https://evil.example.com/x"}'), "다른 주소는 파일째 무시해요")
	Remote.reset()
	check(not Stats.enabled(), "주소가 비어 있으면 안 보내요")
	Stats.flush(self)
	check(not Stats.busy, "꺼져 있으면 아무것도 안 해요")
	# 연결 안 되는 주소: 모아 둔 게 그대로 남아야 해요
	Stats.url_override = "http://127.0.0.1:%d/exec" % (PORT + 1)
	Stats.flush(self)
	await create_timer(1.5).timeout
	pend = Save.get_value("pending", {}, "stats")
	check(int(pend["2026-12-08"]["ad_revive"]) == 2 and not Stats.busy, "실패하면 그대로 남겨요")
	# 가짜 서버: 보내면 비워요
	Stats.url_override = "http://127.0.0.1:%d/exec" % PORT
	Stats.flush(self)
	await create_timer(2.0).timeout
	pend = Save.get_value("pending", {}, "stats")
	check(pend.is_empty(), "보내고 나면 비워요")
	check(String(Save.get_value("active_day", "", "stats")) == "2026-12-08", "오늘 켠 걸 적어 둬요")
	Stats.flush(self)
	await create_timer(1.0).timeout
	check(not Stats.busy, "같은 날 다시 켜도 또 보내지 않아요")
