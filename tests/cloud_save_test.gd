extends "res://tests/test_base.gd"
## 클라우드 저장(구글 Play 게임즈 저장된 게임) 흐름 자동 확인이에요.
## 진짜 Play 게임즈 대신 가짜 플러그인(신호만 같아요)을 끼워요. 클라우드는 글 하나로 흉내 내요.
## 실행: godot --headless --path . -s tests/cloud_save_test.gd
const CloudConfig := preload("res://scripts/cloud_config.gd")
const CloudSaveScript := preload("res://scripts/cloud_save.gd")


class FakePgs extends Object:
	signal signed_in(ok: bool)
	signal cloud_loaded(data: String, found: bool)
	signal cloud_saved
	signal cloud_failed(op: String, message: String)

	var logged_in := true
	var allow_signin := true   # sign_in()(로그인 창)이 성공하는지
	var sign_in_calls := 0
	var cloud := ""        # 클라우드에 있는 저장 글
	var fail_load := false
	var loads := 0
	var saves := 0

	func check_signed_in() -> void:
		signed_in.emit.call_deferred(logged_in)

	func sign_in() -> void:
		sign_in_calls += 1
		logged_in = allow_signin
		signed_in.emit.call_deferred(logged_in)

	func load_cloud(_slot: String) -> void:
		loads += 1
		if fail_load:
			cloud_failed.emit.call_deferred("load", "network")
		else:
			cloud_loaded.emit.call_deferred(cloud, not cloud.is_empty())

	func save_cloud(_slot: String, data: String, _desc: String) -> void:
		saves += 1
		cloud = data
		cloud_saved.emit.call_deferred()


var cs: Node
var _restored := 0


func _run() -> void:
	check(CloudConfig.enabled() and CloudConfig.PROJECT_ID == "594302660415", "Play 게임즈 프로젝트 ID가 들어 있어요")
	check(CloudConfig.valid_id("123456789012") and not CloudConfig.valid_id("abc"), "프로젝트 ID는 숫자만 받아요")
	check(CloudConfig.manifest_meta().contains("android:value=\"@string/ddong_pgs_app_id\""),
		"매니페스트는 APP_ID 를 숫자 대신 글자 리소스로 가리켜요")
	check(CloudConfig.res_values_xml().contains(">594302660415</string>"), "리소스 파일에 프로젝트 ID가 글자로 들어가요")
	cs = CloudSaveScript.new()
	root.add_child(cs)
	await frames(2)
	check(not cs.available(), "컴퓨터에서는(플러그인 없음) 기기 저장만 써요")

	# 1) 예전부터 놀던 폰, 클라우드는 비어 있음 -> 이 기기 저장을 올려요
	Save.set_value("coins", 500, "survivor")
	var fake := await _attach(FakePgs.new())
	check(cs.signed_in and cs.synced, "자동 로그인 뒤 클라우드를 읽어 맞춰요")
	await _tick(0.1)
	check(fake.saves == 1 and Save.saved_at_of_text(fake.cloud) > 0, "클라우드가 비었으면 이 기기 저장을 바로 올려요")
	check(ConfigFileText.coins(fake.cloud) == 500, "올린 저장에 똥전 500이 들어 있어요")

	# 2) 저장이 바뀌면 잠깐 모았다가 올려요
	Save.set_value("coins", 700, "survivor")
	check(cs.dirty, "저장이 바뀌면 올릴 거리로 표시해요")
	await _tick(CloudSaveScript.UPLOAD_DELAY + 0.5)
	check(fake.saves == 2 and ConfigFileText.coins(fake.cloud) == 700, "조금 뒤 클라우드에 올려요")

	# 3) 새로 깐 폰(기록 없음) -> 클라우드 기록을 받아요 (새 저장이 클라우드를 덮지 않음)
	var cloud_text: String = fake.cloud
	_detach(fake)
	DirAccess.remove_absolute(Save.path)
	Save.set_value("music_volume", 0.5, "settings")    # 소리만 바꾼 새 폰 (저장 시각은 더 늦음)
	var fake2 := FakePgs.new()
	fake2.cloud = cloud_text
	_restored = 0
	fake2 = await _attach(fake2)
	check(_restored == 1, "새 폰이면 클라우드 기록으로 바꾸고 알려요")
	check(Save.survivor_coins() == 700, "새 폰에도 똥전 700이 돌아와요")
	check(fake2.saves == 0, "받아 온 뒤 바로 클라우드를 덮지 않아요")

	# 4) 이미 맞춘 폰에서 클라우드가 더 최근이면 받아요 (다른 폰에서 더 놀았음)
	_detach(fake2)
	var newer := ConfigFile.new()
	newer.parse(Save.export_text())
	newer.set_value("survivor", "coins", 9000)
	newer.set_value("meta", "saved_at", Save.saved_at() + 100)
	var fake3 := FakePgs.new()
	fake3.cloud = newer.encode_to_text()
	_restored = 0
	fake3 = await _attach(fake3)
	check(_restored == 1 and Save.survivor_coins() == 9000, "다른 폰 저장이 더 최근이면 그걸로 바꿔요")
	check(Save.cloud_synced(), "맞춘 표시가 남아요")

	# 5) 이 폰이 더 최근이면 클라우드를 덮어요
	_detach(fake3)
	var older := ConfigFile.new()
	older.parse(Save.export_text())
	older.set_value("survivor", "coins", 1)
	older.set_value("meta", "saved_at", 1)
	var fake4 := FakePgs.new()
	fake4.cloud = older.encode_to_text()
	_restored = 0
	fake4 = await _attach(fake4)
	await _tick(0.1)
	check(_restored == 0 and Save.survivor_coins() == 9000, "이 폰이 더 최근이면 이 폰 기록을 지켜요")
	check(ConfigFileText.coins(fake4.cloud) == 9000, "그리고 클라우드에 올려요")

	# 6) 클라우드를 못 읽으면 절대 올리지 않아요
	_detach(fake4)
	var fake5 := FakePgs.new()
	fake5.fail_load = true
	fake5.cloud = "x"
	fake5 = await _attach(fake5)
	Save.set_value("coins", 1234, "survivor")
	await _tick(CloudSaveScript.UPLOAD_DELAY + 0.5)
	check(fake5.saves == 0 and fake5.cloud == "x", "클라우드를 못 읽었으면 덮어쓰지 않아요")
	check(Save.survivor_coins() == 1234, "기기 저장은 그대로 돼요")
	fake5.fail_load = false
	await _tick(CloudSaveScript.RETRY_DELAY + 0.5)
	check(fake5.loads >= 2 and cs.synced, "조금 뒤 다시 읽어 봐요")

	# 7) 로그인 안 됨 -> 켤 때마다 한 번 자동 로그인 창 (최대 5번), 연동되면 클라우드에서 받아요
	_detach(fake5)
	Save.set_meta_flag("cloud_linked", false)    # 아직 한 번도 연동 못 한 폰
	var fake6 := FakePgs.new()
	fake6.logged_in = false
	fake6.allow_signin = false
	fake6 = await _attach(fake6)
	check(fake6.sign_in_calls == 1, "켤 때 구글 로그인 창을 자동으로 한 번 띄워요")
	check(not cs.signed_in and fake6.loads == 0, "로그인이 안 되면 클라우드를 건드리지 않아요")
	check(Save.get_value("cloud_asks", 0, "meta") == 1, "자동으로 띄운 횟수를 세요")
	_detach(fake6)
	var fake7 := FakePgs.new()
	fake7.logged_in = false
	fake7.allow_signin = true
	fake7 = await _attach(fake7)
	check(fake7.sign_in_calls == 1 and cs.signed_in and fake7.loads == 1,
		"다음에 켰을 때 자동 로그인이 되면 클라우드에서 받아요")
	_detach(fake7)
	# 다섯 번을 넘으면 더 이상 자동으로 띄우지 않고, 버튼으로만 해요
	Save.set_value("cloud_asks", CloudSaveScript.AUTO_SIGNIN_MAX, "meta")
	var fake8 := FakePgs.new()
	fake8.logged_in = false
	fake8.allow_signin = false
	fake8 = await _attach(fake8)
	check(fake8.sign_in_calls == 0, "다섯 번 넘게 물었으면 자동으로 띄우지 않아요")
	cs.sign_in()
	await frames(3)
	check(fake8.sign_in_calls == 1, "구글 연동 버튼은 언제든 로그인 창을 띄워요")
	_detach(fake8)

	# 9) 2026-12-01 실제 사고: 강화한 폰을 지우고 다시 깔았더니 강화가 사라지고 테스터 선물을 새로 받음.
	#    새 폰도 켜자마자 로그인 횟수(meta)로 파일이 생기고 -> 선물 똥전 -> "기록 있는 최신 폰"으로 보여 클라우드를 덮었어요.
	var strong := ConfigFile.new()
	strong.set_value("survivor", "coins", 300)
	strong.set_value("survivor", "sk_kid_fart", 5)
	strong.set_value("survivor", "hero_lv_kid", 4)
	strong.set_value("gift", "tester_gift_given", true)
	strong.set_value("meta", "saved_at", 1000)
	var strong_text := strong.encode_to_text()
	DirAccess.remove_absolute(Save.path)
	Save.set_value("cloud_asks", 1, "meta")     # 새로 깐 폰: 로그인 창을 띄우며 파일이 생김
	check(Save.grant_tester_gift() == 0 and Save.survivor_coins() == 0, "새로 깐 폰은 파일이 있어도 테스터 선물을 받지 않아요")
	Save.set_value("coins", 40, "survivor")      # 로그인 전에 한 판 놀았음 (시각은 더 최근)
	var fake9 := FakePgs.new()
	fake9.cloud = strong_text
	_restored = 0
	fake9 = await _attach(fake9)
	await _tick(0.5)
	check(_restored == 1 and Save.skill_level("kid", "fart") == 5 and Save.hero_level("kid") == 4,
		"처음 맞출 때는 시각이 아니라 더 키운 쪽(클라우드 강화)을 받아요")
	check(fake9.saves == 0 and ConfigFileText.coins(fake9.cloud) == 300, "강화 기록이 있는 클라우드를 덮지 않아요")
	check(cs.welcome != "", "처음 화면에 구글 연동 알림을 띄울 글이 있어요")
	_detach(fake9)

	# 10) 오래 놀던 폰이 처음 연동할 때 클라우드가 더 약하면 이 폰 기록을 올려요
	DirAccess.remove_absolute(Save.path)
	Save.set_value("sk_kid_fart", 8, "survivor")
	Save.set_value("hero_lv_kid", 9, "survivor")
	var fake10 := FakePgs.new()
	fake10.cloud = strong_text
	_restored = 0
	fake10 = await _attach(fake10)
	await _tick(0.5)
	check(_restored == 0 and Save.skill_level("kid", "fart") == 8, "이 폰을 더 키웠으면 이 폰 기록을 지켜요")
	check(fake10.saves == 1, "그리고 클라우드에 올려요")
	_detach(fake10)

	# 11) 2026-12-01 주인님: "껐다 켤 때마다 연동창 뜨네" -> 연동했던 폰은 로그인 창을 자동으로 띄우지 않아요
	check(CloudSaveScript.linked_before(), "연동에 성공하면 이 폰에 연동 표시가 남아요")
	Save.set_value("cloud_asks", 0, "meta")
	cs.welcome = ""    # 앞에서 처음 화면이 이미 띄웠다고 쳐요
	var fake11 := FakePgs.new()
	fake11.logged_in = false       # 켤 때 확인이 늦게 끝나서 처음엔 '아니요'
	fake11.allow_signin = true
	CloudSaveScript.plugin_override = fake11
	cs.start()
	await frames(2)
	fake11.logged_in = true        # 잠깐 뒤에는 로그인 확인됨
	await create_timer(CloudSaveScript.RECHECK_DELAY + 0.5).timeout
	await frames(3)
	check(fake11.sign_in_calls == 0, "연동했던 폰은 켤 때 로그인 창을 띄우지 않아요")
	check(cs.signed_in and cs.synced, "조용히 다시 확인해서 연동돼요")
	check(cs.welcome == "", "두 번째부터는 연동 알림 띠도 안 떠요")
	_detach(fake11)
	# 계속 로그인이 안 되면 창 대신 버튼으로만
	var fake12 := FakePgs.new()
	fake12.logged_in = false
	fake12.allow_signin = false
	CloudSaveScript.plugin_override = fake12
	cs.start()
	await create_timer((CloudSaveScript.RECHECK_DELAY + 0.2) * (CloudSaveScript.RECHECK_MAX + 1)).timeout
	await frames(3)
	check(fake12.sign_in_calls == 0 and not cs.signed_in and not cs.busy, "다시 확인해도 안 되면 창 없이 '구글 연동' 버튼으로 둬요")
	_detach(fake12)

	# 13) 2026-12-01: '구글 연동 실패: unknown'이 떠도 조금 뒤 로그인이 끝나 있던 경우 -> 뒤에서 다시 확인해서 연동돼요
	Save.set_meta_flag("cloud_linked", false)
	Save.set_value("cloud_asks", 0, "meta")
	var fake13 := FakePgs.new()
	fake13.logged_in = false
	fake13.allow_signin = false     # 자동 로그인 창은 '안 됨'으로 끝남
	fake13 = await _attach(fake13)
	check(fake13.sign_in_calls == 1 and not cs.signed_in, "처음엔 로그인 창 한 번, 실패")
	fake13.logged_in = true         # 구글 자동 로그인이 뒤늦게 끝남
	await _tick(CloudSaveScript.BG_CHECK_DELAY + 0.5)
	await frames(3)
	check(cs.signed_in and cs.synced and fake13.sign_in_calls == 1, "창을 더 띄우지 않고 뒤에서 다시 확인해 연동돼요")
	check(not cs.note.begins_with("구글 연동 실패"), "상태 줄의 '연동 실패'도 사라져요")
	_detach(fake13)
	cs.queue_free()


func _attach(fake: FakePgs) -> FakePgs:
	CloudSaveScript.plugin_override = fake
	cs.start()
	if not cs.restored.is_connected(_on_restored):
		cs.restored.connect(_on_restored)
	await frames(4)
	return fake


func _detach(fake: FakePgs) -> void:
	CloudSaveScript.plugin_override = null
	cs.start()
	fake.free()


func _on_restored() -> void:
	_restored += 1


## 시간을 흘려 보내요 (_process 를 직접 불러요)
func _tick(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		cs._process(0.25)
		left -= 0.25
		await process_frame


class ConfigFileText:
	static func coins(text: String) -> int:
		var c := ConfigFile.new()
		if c.parse(text) != OK:
			return -1
		return int(c.get_value("survivor", "coins", -1))
