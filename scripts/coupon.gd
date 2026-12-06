extends RefCounted
## 쿠폰 (2026-12-06 주인님 "쿠폰 줄 수 있는 운영 웹 만들어줘").
## 운영 웹(tools/coupon-admin)이 저장소의 config/coupons.json 에 쿠폰을 올리고, 게임은 코드를 입력받아 받아 와서 맞춰 봐요.
##  - 파일에는 코드 그대로가 아니라 "해시(암호처럼 섞은 값)"만 있어서, 파일을 열어 봐도 코드를 알 수 없어요.
##  - 보상 상한은 게임이 다시 한 번 잘라요 (파일을 잘못 써도 MAX_* 를 못 넘어요).
##  - 한 기기(저장 기록)당 쿠폰 하나는 한 번. 전체 사용 횟수는 서버가 없어 셀 수 없어요 (기한·끄기로 관리).
##  - 개인 정보는 주고받지 않아요.

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Runes := preload("res://scenes/survivor/runes.gd")

const URL := "https://raw.githubusercontent.com/youkukjin/ddong-empire-game/main/config/coupons.json"
const FORMAT := 1
const PEPPER := "ddong-coupon-v1:"    # 운영 웹(tools/coupon-admin/index.html)과 똑같아야 해요
const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"    # 헷갈리는 0 O 1 I 는 뺐어요
const CODE_LEN := 12
const MAX_COINS := 20000      # 쿠폰 하나가 주는 똥전 상한
const MAX_RUNE_GRADE := 2     # 룬 등급 상한 (0 일반, 1 고급, 2 희귀). 영웅·전설은 쿠폰으로 안 줘요
const MAX_RUNES := 3          # 룬 개수 상한
const MAX_COUPONS := 500
const TIMEOUT := 10.0
const LOCK_AFTER := 5         # 틀린 코드를 이만큼 치면
const LOCK_SECONDS := 60      # 이 시간(초) 쉬어요

static var fails := 0
static var locked_until := 0.0


static func enabled() -> bool:
	return Remote.on("coupon")


## 입력을 코드 모양으로: 대문자로 바꾸고, 공백·줄(-)·코드에 안 쓰는 글자는 빼요
static func normalize(raw: String) -> String:
	var out := ""
	for ch in raw.to_upper():
		if ALPHABET.contains(ch):
			out += ch
	return out


static func hash_of(norm: String) -> String:
	return (PEPPER + norm).sha256_text()


## 파일 글을 검사해요. 쿠폰 하나라도 모양이 틀리면 그 쿠폰만 빼요. 파일 모양이 틀리면 null.
static func parse(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	var raw: Dictionary = json.data
	if int(raw.get("format", -1)) != FORMAT or typeof(raw.get("coupons", null)) != TYPE_ARRAY:
		return null
	var out: Array = []
	for c in raw.coupons:
		if out.size() >= MAX_COUPONS:
			break
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var id := String(c.get("id", ""))
		var h := String(c.get("h", "")).to_lower()
		if id == "" or id.length() > 32 or h.length() != 64 or not h.is_valid_hex_number():
			continue
		var exp := String(c.get("exp", ""))
		if exp != "" and not _is_date(exp):
			continue
		out.append({
			"id": id, "h": h,
			"coins": clampi(int(c.get("coins", 0)), 0, MAX_COINS),
			"rune_grade": clampi(int(c.get("rune_grade", 0)), 0, MAX_RUNE_GRADE),
			"rune_n": clampi(int(c.get("rune_n", 0)), 0, MAX_RUNES),
			"exp": exp,
			"off": bool(c.get("off", false)),
		})
	return out


static func _is_date(s: String) -> bool:
	var p := s.split("-")
	return p.size() == 3 and p[0].length() == 4 and p[1].length() == 2 and p[2].length() == 2 \
		and p[0].is_valid_int() and p[1].is_valid_int() and p[2].is_valid_int()


static func used(id: String) -> bool:
	return bool(Save.get_value("used_" + id, false, "coupon"))


## 코드를 맞춰 보고 보상을 줘요. 결과: {ok, msg, coins, runes:[룬 이름...]}
static func redeem(raw_code: String, list: Array, today := "") -> Dictionary:
	var now := Time.get_ticks_msec() / 1000.0
	if now < locked_until:
		return {"ok": false, "msg": "잠깐 쉬었다 다시 해 주세요 (%d초)" % ceili(locked_until - now)}
	var norm := normalize(raw_code)
	if norm.length() != CODE_LEN:
		return _wrong("코드는 12글자예요 (예: ABCD-EFGH-JKLM)")
	var h := hash_of(norm)
	for c: Dictionary in list:
		if c.h != h:
			continue
		if c.off:
			return {"ok": false, "msg": "이 쿠폰은 더 쓸 수 없어요"}
		if today == "":
			today = Time.get_date_string_from_system()
		if c.exp != "" and today > c.exp:
			return {"ok": false, "msg": "기한이 지난 쿠폰이에요"}
		if used(c.id):
			return {"ok": false, "msg": "이미 쓴 쿠폰이에요"}
		fails = 0
		return _give(c)
	return _wrong("없는 코드예요. 다시 확인해 주세요")


static func _wrong(msg: String) -> Dictionary:
	fails += 1
	if fails >= LOCK_AFTER:
		fails = 0
		locked_until = Time.get_ticks_msec() / 1000.0 + LOCK_SECONDS
		msg += "\n여러 번 틀려서 %d초 쉬어요" % LOCK_SECONDS
	return {"ok": false, "msg": msg}


static func _give(c: Dictionary) -> Dictionary:
	Save.set_value("used_" + String(c.id), true, "coupon")
	var coins := int(c.coins)
	if coins > 0:
		Save.set_value("coins", Save.survivor_coins() + coins, "survivor")
	var names: Array = []
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in int(c.rune_n):
		var kind: String = Runes.KIND_ORDER[rng.randi() % Runes.KIND_ORDER.size()]
		var rid := "%s:%d" % [kind, int(c.rune_grade)]
		Runes.add(rid, 1)
		names.append("%s %s" % [Runes.grade_name(rid), Runes.name_of(rid)])
	return {"ok": true, "msg": "쿠폰을 받았어요!", "coins": coins, "runes": names}


## 쿠폰 목록 받기 (입력창에서 '받기'를 누를 때만). done(ok, list)
static func fetch(tree: SceneTree, done: Callable, url := URL) -> void:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	tree.root.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		var list = null
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			list = parse(body.get_string_from_utf8())
		http.queue_free()
		done.call(list != null, list if list != null else []))
	var tail := ("&" if "?" in url else "?") + "t=%d" % Time.get_unix_time_from_system()
	if http.request(url + tail) != OK:
		http.queue_free()
		done.call(false, [])
