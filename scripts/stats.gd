extends RefCounted
## 익명 통계 (2026-12-08 주인님: 사용자 수와 광고 시청 횟수를 보고 싶어요).
## 구글 Apps Script 통계 서버(tools/stats-server/Code.gs, 무료)가 구글 시트에 일별로 모아요.
##  - 서버 주소는 원격 설정 stats_url, 스위치 switches.stats. 주소가 비거나 스위치가 꺼지면 아무것도 안 보내요.
##  - 보내는 것: 무작위 기기 번호(개인 정보 아님, 쿠폰과 같은 번호), 앱 버전, 날짜, 광고 종류별 횟수, 서바이버 판 수. 그게 전부예요.
##  - 인터넷이 없거나 서버가 안 돼도 게임엔 영향이 없어요. 모아 두었다가 다음에 보내요.
## 쓰는 법: Stats.count("ad_revive") / Stats.count("run"),  앱을 켤 때 Stats.flush(tree)

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Coupon := preload("res://scripts/coupon.gd")
const AppVersion := preload("res://scripts/app_version.gd")

const SECTION := "stats"
const TIMEOUT := 10.0
const MAX_DAYS := 14       # 이보다 오래 못 보낸 날은 버려요
const MAX_COUNT := 100000

static var busy := false
## 시험용: 오늘 날짜를 고정해요
static var today_override := ""
## 시험용: 주소를 직접 줘요
static var url_override := ""


static func url() -> String:
	return url_override if url_override != "" else Remote.stats_url()


static func enabled() -> bool:
	return Remote.on("stats") and url() != ""


static func today() -> String:
	if today_override != "":
		return today_override
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]


## 모아 둔 숫자를 하나 올려요 (서버 주소가 없어도 모아 둬요. 나중에 주소가 생기면 보내요)
static func count(key: String, n := 1) -> void:
	var pend: Dictionary = Save.get_value("pending", {}, SECTION)
	var day := today()
	var row: Dictionary = pend.get(day, {})
	row[key] = mini(int(row.get(key, 0)) + n, MAX_COUNT)
	pend[day] = row
	Save.set_value("pending", _trim(pend), SECTION)


static func _trim(pend: Dictionary) -> Dictionary:
	var days := pend.keys()
	days.sort()
	while days.size() > MAX_DAYS:
		pend.erase(days.pop_front())
	return pend


## 보낼 날짜 목록 (옛날 것부터). 오늘은 앱을 처음 켠 날이면 숫자가 없어도 들어가요(사용자 수 때문에)
static func _days_to_send(pend: Dictionary) -> Array:
	var days := pend.keys()
	var t := today()
	if String(Save.get_value("active_day", "", SECTION)) != t and not days.has(t):
		days.append(t)
	days.sort()
	return days


## 앱을 켤 때 부르세요. 모아 둔 날짜를 하나씩 서버로 보내요.
static func flush(tree: SceneTree) -> void:
	if busy or not enabled():
		return
	var pend: Dictionary = Save.get_value("pending", {}, SECTION)
	var days := _days_to_send(pend)
	if days.is_empty():
		return
	busy = true
	_send_next(tree, days, 0)


static func _send_next(tree: SceneTree, days: Array, i: int) -> void:
	if i >= days.size():
		busy = false
		return
	var day: String = days[i]
	var pend: Dictionary = Save.get_value("pending", {}, SECTION)
	var row: Dictionary = pend.get(day, {})
	var first_day := String(Save.get_value("first_day", "", SECTION))
	var q := "?action=stats&dev=%s&ver=%d&day=%s" % [Coupon.device_id(), AppVersion.VERSION_CODE, day]
	if String(Save.get_value("active_day", "", SECTION)) != day and day == today():
		q += "&dau=1"
	if first_day == "":
		q += "&fresh=1"
	for k in row:
		q += "&%s=%d" % [String(k).uri_encode(), int(row[k])]
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	tree.root.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not _ok(body.get_string_from_utf8()):
			busy = false    # 실패: 모아 둔 걸 그대로 두고 다음에 다시 보내요
			return
		var p2: Dictionary = Save.get_value("pending", {}, SECTION)
		# 보내는 동안 더 쌓인 숫자는 남겨요
		var cur: Dictionary = p2.get(day, {})
		for k in row:
			cur[k] = int(cur.get(k, 0)) - int(row[k])
			if int(cur[k]) <= 0:
				cur.erase(k)
		if cur.is_empty():
			p2.erase(day)
		else:
			p2[day] = cur
		Save.set_value("pending", p2, SECTION)
		if day == today():
			Save.set_value("active_day", day, SECTION)
		if first_day == "":
			Save.set_value("first_day", day, SECTION)
		_send_next(tree, days, i + 1))
	if http.request(url() + q) != OK:
		http.queue_free()
		busy = false


static func _ok(text: String) -> bool:
	var json := JSON.new()
	return json.parse(text) == OK and typeof(json.data) == TYPE_DICTIONARY and bool(json.data.get("ok", false))
