extends "res://tests/test_base.gd"
## 보상형 광고 흐름 자동 확인이에요. 진짜 애드몹 대신 가짜 플러그인(신호만 같아요)을 끼워요.
## 끝까지 보면 보상, 중간에 닫거나 광고가 없으면 보상 없음.
## 실행: godot --headless --path . -s tests/ads_test.gd
const Ads := preload("res://scripts/ads.gd")
const AdConfig := preload("res://scripts/ad_config.gd")


class FakeAdMob extends Object:
	signal initialized
	signal rewarded_loaded
	signal rewarded_failed_to_load(code: int, message: String)
	signal rewarded_shown
	signal rewarded_failed_to_show(code: int, message: String)
	signal rewarded_earned(type: String, amount: int)
	signal rewarded_closed

	var mode := "watch"    # watch: 끝까지 봄, close: 중간에 닫음, nofill: 광고 없음
	var loaded := false
	var inits := 0
	var loads: Array = []
	var shows := 0

	func initialize() -> void:
		inits += 1
		initialized.emit()

	func load_rewarded(unit: String) -> void:
		loads.append(unit)
		if mode == "nofill":
			rewarded_failed_to_load.emit(3, "No fill")
		else:
			loaded = true
			rewarded_loaded.emit()

	func is_rewarded_loaded() -> bool:
		return loaded

	func show_rewarded() -> void:
		shows += 1
		loaded = false
		rewarded_shown.emit()
		if mode == "watch":
			rewarded_earned.emit("coins", 1)
		rewarded_closed.emit()


var _got: Array = []


func _run() -> void:
	check(not AdConfig.use_test(), "진짜 광고 ID를 써요 (시험 광고 끔)")
	check(AdConfig.app_id() == AdConfig.PROD_APP_ID and AdConfig.PROD_APP_ID.contains("~"), "앱 ID는 진짜예요")
	for pl in ["revive", "double_coins", "reroll", "raid", "tower", "stamina"]:
		var u := AdConfig.rewarded_unit(pl)
		check(u.begins_with("ca-app-pub-7483366124661064/"), "%s 광고 단위가 진짜 ID예요" % pl)
		check(u != AdConfig.TEST_REWARDED, "%s 가 시험용이 아니에요" % pl)

	var root_node := Node.new()
	root.add_child(root_node)
	var fake := FakeAdMob.new()
	Ads.plugin_override = fake
	check(Ads.is_real(), "플러그인이 있으면 진짜 광고 길로 가요")

	# 1) 끝까지 보면 보상
	Ads.warm_up()
	check(fake.inits == 1 and fake.loaded, "판을 시작할 때 광고 SDK를 켜고 광고를 미리 불러요")
	Ads.show_rewarded(root_node, "revive", _on_done)
	await frames(6)
	check(_got == [true], "끝까지 보면 보상을 받아요")
	check(fake.shows == 1, "광고를 한 번 보여 줘요")
	check(fake.loaded, "다 본 뒤 다음 광고를 미리 불러 둬요")
	check(root_node.get_child_count() == 0 or root_node.get_child(0).is_queued_for_deletion(), "기다림 화면이 사라져요")

	# 2) 중간에 닫으면 보상 없음
	_got.clear()
	fake.mode = "close"
	Ads.show_rewarded(root_node, "double_coins", _on_done)
	await frames(6)
	check(_got == [false], "중간에 닫으면 보상이 없어요")
	check(fake.inits == 1, "광고 SDK는 한 번만 켜요")

	# 3) 광고가 없으면 잠깐 알려 주고 보상 없음
	_got.clear()
	fake.mode = "nofill"
	fake.loaded = false
	Ads.show_rewarded(root_node, "revive", _on_done)
	await frames(3)
	check(_got.is_empty(), "광고가 없으면 바로 끝내지 않고 알려 줘요")
	await create_timer(2.0).timeout
	check(_got == [false], "광고가 없으면 보상 없이 돌아가요")

	# 4) 서바이버: 쓰러져서 광고를 끝까지 보면 다시 일어나요
	_got.clear()
	fake.mode = "watch"
	var sel = await open_scene("res://scenes/title/chapter_select.tscn")
	sel.find_child("Btn_서바이버", true, false).pressed.emit()
	await frames(3)
	var s = current_scene
	s.skip_intro()
	await frames(2)
	s.rules.hp = 0.0
	await frames(3)
	s.find_overlay_button("광고 보고 이어하기").pressed.emit()
	await frames(8)
	check(s.phase == s.Phase.PLAY and s.rules.hp > 0.0 and s.rules.revived, "서바이버: 광고를 끝까지 보면 다시 일어나요")

	# 5) 서바이버: 광고를 닫으면 결과 창으로 (이어하기 없음)
	fake.mode = "close"
	s.rules.revived = false
	s.rules.hp = 0.0
	await frames(3)
	var b = s.find_overlay_button("광고 보고 이어하기")
	if b:
		b.pressed.emit()
		await frames(8)
	check(s.phase == s.Phase.RESULT, "서바이버: 광고를 닫으면 보상 없이 결과 창")

	Ads.plugin_override = null
	fake.free()
	root_node.queue_free()


func _on_done(ok: bool) -> void:
	_got.append(ok)
