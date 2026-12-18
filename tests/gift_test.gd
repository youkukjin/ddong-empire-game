extends "res://tests/test_base.gd"
## 운영 선물: 한 번만 받기·상한·이상한 대답 무시·서버 알림. 진짜 서버 없이 가짜 서버로 확인해요.
## 실행: python3 tests/fake_gift_server.py & godot --headless --path . -s tests/gift_test.gd

const Gift := preload("res://scripts/gift.gd")
const Remote := preload("res://scripts/remote_config.gd")


func _run() -> void:
	Save.set_value("coins", 0, "survivor")
	var list := [{"id": "AAAA2222", "coins": 5000, "memo": "고마워요"}, {"id": "BBBB3333", "coins": 9999999, "memo": ""}]
	var got := Gift.apply_list(list)
	check(got.size() == 2 and got[0].coins == 5000, "선물을 받아요")
	check(got[1].coins == Gift.MAX_COINS, "한 건 상한(10만)으로 잘려요")
	check(Save.survivor_coins() == 5000 + Gift.MAX_COINS, "똥전이 더해져요")
	var skipped: Array = []
	var again := Gift.apply_list(list, skipped)
	check(again.is_empty() and skipped.size() == 2, "같은 선물은 두 번 안 줘요")
	check(Save.survivor_coins() == 5000 + Gift.MAX_COINS, "다시 불러도 똥전이 그대로예요")
	check(Gift.apply_list("<html>").is_empty() and Gift.apply_list([{"id": "bad!", "coins": 50}, {"id": "CCCC4444", "coins": -5}, 7]).is_empty(), "이상한 대답은 무시해요")
	var many: Array = []
	for i in 9:
		many.append({"id": "EEEE222" + "ABCDEFGHJ"[i], "coins": 10})
	check(Gift.apply_list(many).size() == 5, "한 번에 5개까지만 받아요")
	# 서버 (가짜 서버가 켜져 있을 때만)
	Remote.cache_path = "user://test_remote_gift.json"
	Remote.reset()
	check(not Gift.enabled(), "서버 주소가 비면 선물을 안 물어봐요")
	Save.set_value("done", [], "gift")
	Save.set_value("coins", 0, "survivor")
	check(Remote.apply_text('{"format":1,"rank_url":"https://script.google.com/macros/s/AKfy/exec"}') and Gift.enabled(), "주소가 있으면 켜져요")
	Remote.reset()
	check(FileAccess.get_file_as_string("res://tools/ops-server/Code.gs").contains("var MAX_COINS = 100000;      // 선물"), "서버 상한이 게임과 같아요")
