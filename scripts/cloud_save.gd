extends Node
## 클라우드 저장 (구글 Play 게임즈 서비스 "저장된 게임", 2026-11-30 사용자: 클라우드 저장 별도로).
## 자동 로드(CloudSave)로 늘 켜져 있어요. save.cfg 를 통째로 구글 계정의 저장 슬롯 하나에 올려요.
##
## 흐름
##   1) 앱을 켜면 Play 게임즈 자동 로그인을 확인해요.
##   2) 로그인되어 있으면 클라우드 저장을 받아서 이 기기 저장과 비교해요.
##      - 클라우드가 더 최근이면 이 기기 저장을 바꾸고 restored 신호 (처음 화면이 다시 그려져요).
##      - 이 기기가 더 최근이면 클라우드에 올려요.
##      - 이 기기에서 처음 맞출 때는, 놀아서 생긴 기록이 없는 새 폰 저장이 클라우드를 덮지 않아요.
##   3) 그 뒤로는 저장이 바뀌면 조금 모았다가(UPLOAD_DELAY) 올리고, 앱을 내릴 때도 올려요.
##   4) 클라우드를 한 번도 못 읽었으면 절대 올리지 않아요 (더 최근 클라우드 저장을 덮지 않게).
## note 는 처음 화면 아래의 한 줄 상태예요 (문제 찾기용).
## 켤 때마다 로그인이 안 되어 있으면 구글 로그인 창을 한 번 자동으로 띄워요 (최대 AUTO_SIGNIN_MAX 번, meta.cloud_asks 로 세요).
## 그 뒤로는 상태 줄과 "구글 연동" 버튼으로만 다시 로그인할 수 있어요.
## 로그인이 안 되거나 인터넷이 없거나 플러그인이 없으면(컴퓨터, 웹) 기기 저장만 써요.

signal restored
signal status_changed
## 구글 계정 저장과 맞췄어요 (처음 화면에 "구글 연동됨" 알림을 잠깐 띄워요). got_cloud = 클라우드 기록을 받았는지
signal synced_now(got_cloud: bool)

const CloudConfig := preload("res://scripts/cloud_config.gd")
const Save := preload("res://scripts/save_data.gd")
const AgeGate := preload("res://scripts/age_gate.gd")
const SINGLETON := "DdongPgs"
const UPLOAD_DELAY := 5.0
const RETRY_DELAY := 60.0
const AUTO_SIGNIN_MAX := 5
## 이미 연동했던 폰은 켤 때 로그인 확인이 늦게 끝날 수 있어요. 창을 띄우지 않고 이만큼 다시 조용히 확인해요.
const RECHECK_MAX := 3
const RECHECK_DELAY := 2.0
## 로그인이 안 된 채로 있으면 뒤에서 조용히 다시 확인해요 (구글 자동 로그인이 늦게 끝나는 경우). 창은 안 띄워요.
const BG_CHECK_DELAY := 6.0
const BG_CHECK_MAX := 5

## 시험할 때 가짜 플러그인을 끼워 넣는 자리 (tests/cloud_save_test.gd)
static var plugin_override: Object = null

var signed_in := false
var synced := false        # 이번에 켠 뒤 클라우드를 한 번 읽어서 맞췄는지
var busy := false
var dirty := false
var last_error := ""
var note := "클라우드 꺼짐 (이 기기에서는 쓸 수 없어요)"    # 화면에 보여 주는 한 줄 상태 (문제를 찾을 때 봐요)
var _p: Object = null
var _upload_wait := 0.0
var _auto_tried := false    # 이번 실행에서 자동 로그인 창을 이미 띄웠는지 (실행마다 한 번)
var _retry_wait := 0.0
var _rechecks := 0
var _bg_checks := 0
var _bg_wait := BG_CHECK_DELAY
## 처음 화면에 띄울 "구글 연동됨" 알림 (""이면 없음). 클라우드 기록을 받으면 화면이 다시 그려지므로 여기 남겨 둬요.
var welcome := ""


func _ready() -> void:
	start()


## 플러그인을 찾아 연결하고 로그인을 확인해요 (시험에서는 가짜를 끼운 뒤 다시 불러요).
func start() -> void:
	var p := _find_plugin()
	if p == _p:
		return
	_disconnect()
	_p = p
	signed_in = false
	synced = false
	busy = false
	dirty = false
	_auto_tried = false
	_rechecks = 0
	_bg_checks = 0
	_bg_wait = BG_CHECK_DELAY
	if _p == null:
		note = "클라우드 꺼짐 (이 기기에서는 쓸 수 없어요)"
		Save.on_saved = Callable()
		status_changed.emit()
		return
	_p.connect("signed_in", _on_signed_in)
	_p.connect("cloud_loaded", _on_loaded)
	_p.connect("cloud_saved", _on_saved)
	_p.connect("cloud_failed", _on_failed)
	Save.on_saved = mark_dirty
	busy = true
	note = "구글 로그인 확인 중"
	_p.check_signed_in()


func _disconnect() -> void:
	if _p == null:
		return
	for pair in [["signed_in", _on_signed_in], ["cloud_loaded", _on_loaded],
			["cloud_saved", _on_saved], ["cloud_failed", _on_failed]]:
		if _p.is_connected(pair[0], pair[1]):
			_p.disconnect(pair[0], pair[1])


static func _find_plugin() -> Object:
	if plugin_override != null:
		return plugin_override
	if not AgeGate.adult():    # 13세 미만·미확인: 구글 로그인·클라우드 저장 없이 기기 저장만 (가족 정책)
		return null
	if CloudConfig.enabled() and Engine.has_singleton(SINGLETON):
		return Engine.get_singleton(SINGLETON)
	return null


## 이 기기에서 클라우드 저장을 쓸 수 있는지 (안드로이드 + 프로젝트 ID 있음)
func available() -> bool:
	return _p != null


## "구글에 저장하기" 버튼: 로그인 창을 띄워요.
func sign_in() -> void:
	if _p == null:
		return
	# 바쁜 상태(처음 로그인 확인 중 등)여도 버튼은 항상 로그인 창을 띄우게 해요.
	# 예전에는 busy 가 남아 있으면 버튼이 아무 일도 안 했어요.
	busy = true
	note = "구글 로그인 창을 여는 중"
	status_changed.emit()
	_p.sign_in()


## 저장이 바뀌었어요 (save_data.gd 가 불러요).
func mark_dirty() -> void:
	dirty = true
	_upload_wait = UPLOAD_DELAY


## 기다리지 않고 지금 올려요 (앱을 내릴 때).
func flush() -> void:
	if dirty and _can_upload():
		_upload()


func _can_upload() -> bool:
	return _p != null and signed_in and synced and not busy


func _process(delta: float) -> void:
	if _p == null or busy:
		return
	if not signed_in:
		# 2026-12-01: '구글 연동 실패: unknown'이 떠도 실제로는 조금 뒤 로그인이 끝나 있었어요. 뒤에서 다시 확인해요.
		if _bg_checks < BG_CHECK_MAX:
			_bg_wait -= delta
			if _bg_wait <= 0.0:
				_bg_checks += 1
				_bg_wait = BG_CHECK_DELAY
				busy = true
				_p.check_signed_in()
		return
	if not synced:
		_retry_wait -= delta
		if _retry_wait <= 0.0:
			_load_cloud()
		return
	if dirty:
		_upload_wait -= delta
		if _upload_wait <= 0.0:
			_upload()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		flush()
	elif what == NOTIFICATION_APPLICATION_RESUMED and _p != null and not signed_in:
		# 다른 앱(구글 로그인 창 등)에서 돌아오면 곧 다시 확인해요
		_bg_checks = 0
		_bg_wait = 1.0


func _load_cloud() -> void:
	busy = true
	_retry_wait = RETRY_DELAY
	_p.load_cloud(CloudConfig.SLOT)


func _upload() -> void:
	var text := Save.export_text()
	if text.is_empty():
		dirty = false
		return
	busy = true
	dirty = false
	_p.save_cloud(CloudConfig.SLOT, text, "똥제국의 위기 저장")


func _on_signed_in(ok: bool) -> void:
	if not ok and linked_before() and _rechecks < RECHECK_MAX:
		# 2026-12-01 주인님: "껐다 켤 때마다 연동창 뜨네". 연동했던 폰은 창 대신 잠깐 뒤 조용히 다시 확인해요.
		_rechecks += 1
		note = "구글 로그인 확인 중"
		get_tree().create_timer(RECHECK_DELAY).timeout.connect(func() -> void:
			if _p != null:
				_p.check_signed_in())
		return
	busy = false
	signed_in = ok
	if ok and not linked_before():
		Save.set_meta_flag("cloud_linked", true)
	note = "구글 로그인 됨, 클라우드 확인 중" if ok else "구글 연동 안 됨 (위의 구글 연동 버튼)"
	if ok and not synced:
		_load_cloud()
	elif not ok and not _auto_tried and not linked_before() and _auto_signin_left() > 0:
		# 켤 때마다 한 번씩 구글 로그인 창을 자동으로 띄워요 (최대 AUTO_SIGNIN_MAX 번, 연동될 때까지)
		_auto_tried = true
		Save.set_value("cloud_asks", int(Save.get_value("cloud_asks", 0, "meta")) + 1, "meta")
		busy = true
		note = "구글 로그인 창을 여는 중"
		_p.sign_in()
		return
	status_changed.emit()


## 이 폰에서 구글 연동에 한 번이라도 성공했는지. 그랬으면 켤 때 로그인 창을 자동으로 띄우지 않아요 (버튼으로만).
static func linked_before() -> bool:
	return bool(Save.get_value("cloud_linked", false, "meta"))


func _auto_signin_left() -> int:
	return AUTO_SIGNIN_MAX - int(Save.get_value("cloud_asks", 0, "meta"))


func _on_loaded(data: String, found: bool) -> void:
	busy = false
	last_error = ""
	var local_t := Save.saved_at()
	var cloud_t := Save.saved_at_of_text(data) if found else -1
	var take_cloud := false
	if cloud_t >= 0:
		if not Save.has_game_progress():
			take_cloud = true      # 놀이 기록이 없는 폰(새로 깐 폰): 클라우드 기록을 그대로 받아요
		elif not Save.cloud_synced():
			# 이 기기에서 처음 맞출 때 (새로 깐 폰에서 로그인 전에 한 판 했거나 선물을 받은 경우 등):
			# 시각은 새 폰이 늘 더 최근이라 믿을 수 없어요. 더 많이 키운 쪽을 지켜요 (같으면 클라우드).
			take_cloud = Save.progress_score_of_text(data) >= Save.progress_score()
		else:
			take_cloud = cloud_t > local_t   # 이미 맞춰 본 기기: 더 최근 쪽
	synced = true
	if take_cloud and Save.import_text(data):
		Save.set_cloud_synced()
		Save.set_meta_flag("cloud_linked", true)    # 받은 글에 없을 수 있어서 다시 적어요
		dirty = false
		restored.emit()
	else:
		Save.set_cloud_synced()
		if local_t > 0 and (cloud_t < 0 or local_t > cloud_t):
			dirty = true
			_upload_wait = 0.0     # 바로 올려요
	note = "클라우드 맞춤 (%s)" % ("클라우드 기록을 받음" if take_cloud else "이 기기 기록을 씀")
	status_changed.emit()
	# 알림 띠는 이 폰에서 처음 연동했을 때나 클라우드 기록을 받았을 때만 (매번 켤 때는 조용히)
	if take_cloud:
		welcome = "구글 계정에서 기록을 불러왔어요"
	elif not bool(Save.get_value("cloud_welcomed", false, "meta")):
		welcome = "구글 연동됨! 기록이 구글 계정에 저장돼요"
	Save.set_meta_flag("cloud_welcomed", true)
	synced_now.emit(take_cloud)


func _on_saved() -> void:
	busy = false
	last_error = ""
	note = "클라우드에 저장함 (%s)" % Time.get_time_string_from_system()
	status_changed.emit()


func _on_failed(op: String, message: String) -> void:
	last_error = "%s: %s" % [op, message]
	if op == "signin":
		# 로그인 실패 이유를 상태 줄에 보여 줘요 (busy 는 signed_in 쪽이 정해요)
		note = "구글 연동 실패: %s" % message
		status_changed.emit()
		return
	busy = false
	note = "클라우드 %s 실패: %s" % ["읽기" if op == "load" else "저장", message]
	if op == "save":
		dirty = true               # 다음에 다시 올려요
		_upload_wait = RETRY_DELAY
	status_changed.emit()
