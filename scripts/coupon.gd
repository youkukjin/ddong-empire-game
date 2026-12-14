extends RefCounted
## 쿠폰 (2026-12-06 주인님 "쿠폰 줄 수 있는 운영 웹" → "쉽게 만들어줘").
## 운영 화면과 코드 확인은 구글 Apps Script 쿠폰 서버(tools/coupon-server/Code.gs, 무료)가 해요.
##  - 서버 주소는 원격 설정 coupon_url (비어 있으면 쿠폰 단추가 안 나와요).
##  - 한 기기 한 번, 전체 인원 제한, 기한, 끄기는 서버가 지켜요. 게임은 받은 보상을 아래 상한으로 한 번 더 잘라요.
##  - 서버로는 코드와 기기 번호(무작위, 개인 정보 아님)만 보내요.

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Runes := preload("res://scenes/survivor/runes.gd")

const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"    # 서버(Code.gs)와 같아야 해요
const CODE_LEN := 12
const MAX_COINS := 1000000     # 쿠폰 하나가 주는 똥전 상한 (2026-12-06 10만 → 2026-12-14 주인님 "최대량 늘려줘" 100만 [제안])
const MAX_RUNE_GRADE := 2     # 룬 등급 상한 (0 일반, 1 고급, 2 희귀)
const MAX_RUNES := 3
const TIMEOUT := 15.0
const LOCK_AFTER := 5         # 틀린 코드를 이만큼 치면
const LOCK_SECONDS := 60      # 이 시간(초) 쉬어요

static var fails := 0
static var locked_until := 0.0


static func url() -> String:
	return Remote.coupon_url()


## 서버 주소가 있고 스위치가 켜져 있을 때만 쿠폰을 써요
static func enabled() -> bool:
	return Remote.on("coupon") and url() != ""


static func normalize(raw: String) -> String:
	var out := ""
	for ch in raw.to_upper():
		if ALPHABET.contains(ch):
			out += ch
	return out


## 이 기기를 알아보는 무작위 번호 (한 번 만들면 저장해 둬요)
static func device_id() -> String:
	var d := String(Save.get_value("dev", "", "coupon"))
	if d == "":
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 12:
			d += ALPHABET[rng.randi() % ALPHABET.length()]
		Save.set_value("dev", d, "coupon")
	return d


## 코드를 서버에 물어보고 보상을 줘요. done(결과) 결과: {ok, msg, coins, runes:[이름...]}
static func redeem(tree: SceneTree, raw_code: String, done: Callable, base_url := "") -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < locked_until:
		done.call({"ok": false, "msg": "잠깐 쉬었다 다시 해 주세요 (%d초)" % ceili(locked_until - now)})
		return
	var norm := normalize(raw_code)
	if norm.length() != CODE_LEN:
		done.call({"ok": false, "msg": "코드는 12글자예요 (예: ABCD-EFGH-JKLM)"})
		return
	var u := base_url if base_url != "" else url()
	if u == "":
		done.call({"ok": false, "msg": "지금은 쿠폰을 쓸 수 없어요"})
		return
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	tree.root.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			done.call({"ok": false, "msg": "쿠폰을 불러오지 못했어요.\n인터넷을 확인해 주세요"})
			return
		done.call(apply_reply(body.get_string_from_utf8())))
	var q := ("&" if "?" in u else "?") + "action=redeem&code=%s&dev=%s" % [norm, device_id()]
	if http.request(u + q) != OK:
		http.queue_free()
		done.call({"ok": false, "msg": "쿠폰을 불러오지 못했어요.\n인터넷을 확인해 주세요"})


## 서버 대답을 읽고 (상한으로 자르고) 보상을 줘요
static func apply_reply(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {"ok": false, "msg": "쿠폰 서버가 이상해요. 잠시 뒤에 다시 해 주세요"}
	var r: Dictionary = json.data
	if not bool(r.get("ok", false)):
		if bool(r.get("bad", false)):
			return _wrong(String(r.get("msg", "없는 코드예요")))
		return {"ok": false, "msg": String(r.get("msg", "쓸 수 없는 쿠폰이에요")).left(80)}
	fails = 0
	return _give(clampi(int(r.get("coins", 0)), 0, MAX_COINS), clampi(int(r.get("rune_grade", 0)), 0, MAX_RUNE_GRADE), clampi(int(r.get("rune_n", 0)), 0, MAX_RUNES))


static func _wrong(msg: String) -> Dictionary:
	fails += 1
	if fails >= LOCK_AFTER:
		fails = 0
		locked_until = Time.get_ticks_msec() / 1000.0 + LOCK_SECONDS
		msg += "\n여러 번 틀려서 %d초 쉬어요" % LOCK_SECONDS
	return {"ok": false, "msg": msg}


static func _give(coins: int, grade: int, n: int) -> Dictionary:
	if coins > 0:
		Save.set_value("coins", Save.survivor_coins() + coins, "survivor")
	var names: Array = []
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in n:
		var kind: String = Runes.KIND_ORDER[rng.randi() % Runes.KIND_ORDER.size()]
		var rid := "%s:%d" % [kind, grade]
		Runes.add(rid, 1)
		names.append("%s %s" % [Runes.grade_name(rid), Runes.name_of(rid)])
	return {"ok": true, "msg": "쿠폰을 받았어요!", "coins": coins, "runes": names}
