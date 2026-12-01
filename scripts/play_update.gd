extends Node
## 자동 강제 업데이트 (구글 플레이 인앱 업데이트 "즉시 업데이트", 2026-12-01 주인님: "최신 버전 아래면 무조건").
## 자동 로드(PlayUpdate)로 늘 켜져 있어요.
##
## 흐름
##   1) 처음 화면이 켜질 때(앱을 켤 때, 다시 앞으로 가져올 때) 플레이 스토어에게 직접 물어봐요:
##      "이 폰에 깔린 것보다 새 버전이 플레이에 있어요?"
##   2) 있으면 플레이가 만든 전체 화면 업데이트 창을 바로 띄워요. 다 받으면 플레이가 게임을 다시 켜요.
##      → 원격 설정 숫자(latest_version_code)를 사람이 올리지 않아도 돼요.
##   3) 그 창을 뒤로 가기로 닫거나 띄우지 못하면(declined), 처음 화면이 닫을 수 없는 "새 업데이트" 창을 띄워요.
##      그 창의 버튼을 누르면 다시 플레이 업데이트 창을, 그것도 안 되면 플레이 스토어 페이지를 열어요.
##   4) 플레이에 못 물어보면(컴퓨터, 플레이에서 받지 않은 앱, 인터넷 없음) 예전처럼
##      원격 설정 latest_version_code 로만 안내해요 (title_screen.gd 의 _check_update).

signal changed

const SINGLETON := "DdongUpdate"

## 시험할 때 가짜 플러그인을 끼워 넣는 자리 (tests/play_update_test.gd)
static var plugin_override: Object = null

var play_available := false   # 플레이가 "더 새 버전이 있어요" 라고 했어요
var play_code := 0            # 플레이에 있는 가장 새 버전 번호
var declined := false         # 플레이 업데이트 창을 닫았거나 못 띄웠어요 → 우리 창으로 막아요
var last_result := ""         # 마지막 플레이 창 결과: "ok" / "canceled" / "failed"
var last_error := ""
var checking := false
var play_checked := false     # 이번에 플레이가 한 번이라도 답했는지
var flow_open := false
var _auto := false
var _p: Object = null


func _ready() -> void:
	start()


## 플러그인을 찾아 연결해요 (시험에서는 가짜를 끼운 뒤 다시 불러요).
func start() -> void:
	var p := _find_plugin()
	if p == _p:
		return
	_disconnect()
	_p = p
	play_available = false
	play_code = 0
	declined = false
	last_result = ""
	checking = false
	play_checked = false
	flow_open = false
	if _p == null:
		return
	_p.connect("update_checked", _on_checked)
	_p.connect("update_finished", _on_finished)
	_p.connect("update_error", _on_error)


func _disconnect() -> void:
	if _p == null:
		return
	for pair in [["update_checked", _on_checked], ["update_finished", _on_finished], ["update_error", _on_error]]:
		if _p.is_connected(pair[0], pair[1]):
			_p.disconnect(pair[0], pair[1])


static func _find_plugin() -> Object:
	if plugin_override != null:
		return plugin_override
	if Engine.has_singleton(SINGLETON):
		return Engine.get_singleton(SINGLETON)
	return null


## 이 기기에서 플레이에게 물어볼 수 있는지 (안드로이드 + 플러그인)
func available() -> bool:
	return _p != null


## 플레이에게 새 버전이 있는지 물어봐요. auto_start 면 있을 때 바로 플레이 업데이트 창을 띄워요.
func check(auto_start: bool = true) -> void:
	if _p == null or flow_open:
		return
	_auto = auto_start or _auto
	if checking:
		return
	checking = true
	_p.check_update()


## 처음 화면의 "업데이트하기" 버튼: 플레이 업데이트 창을 다시 띄워요 (정보가 한 번 쓰면 없어져서 다시 물어봐요).
func start_now() -> void:
	declined = false
	check(true)


## 버튼을 눌렀을 때 플레이 창을 다시 띄울 수 있는지 (아니면 스토어 페이지로 보내요)
func can_retry_play() -> bool:
	return _p != null and play_available and last_result != "failed"


## 플레이가 "이 폰에 받을 새 버전이 없어요" 라고 직접 답했는지.
## 그러면 원격 설정 숫자가 더 커도 막지 않아요 (2026-12-01 주인님 폰: 플레이엔 업데이트가 없는데 숫자만 보고 무한 반복).
func says_latest() -> bool:
	return _p != null and play_checked and not play_available


## 우리 "새 업데이트" 창으로 막아야 하는지
func needs_dialog() -> bool:
	return play_available and declined and not flow_open


func _on_checked(state: String, code: int) -> void:
	checking = false
	play_checked = true
	last_error = ""
	var auto := _auto
	_auto = false
	match state:
		"available", "in_progress":
			play_available = true
			play_code = code
			if auto:
				flow_open = true
				_p.start_immediate()
		"available_no_immediate":
			# 새 버전은 있는데 플레이가 지금 즉시 업데이트를 못 해 줘요 → 스토어 페이지로 보내요
			play_available = true
			play_code = code
			last_result = "failed"
			declined = true
		_:
			play_available = false
			play_code = 0
			declined = false
	changed.emit()


func _on_finished(result: String) -> void:
	flow_open = false
	last_result = result
	if result != "ok":
		declined = true
	changed.emit()


func _on_error(message: String) -> void:
	checking = false
	flow_open = false
	_auto = false
	last_error = message
	changed.emit()
