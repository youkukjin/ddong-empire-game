extends RefCounted
## 매일 미션 (2026-12-06 주인님 "일반 미션은 없어?" → "매일 미션 3개") [제안]
## 하루(기기 날짜)마다 풀에서 3개가 정해지고(날짜로 고정, 앱을 다시 켜도 같아요), 달성하면 똥전을 조금 받아요.
## 똥전 수급을 낮추라는 지시가 있어서 보상은 작게: 한 개 100~150, 하루 세 개 다 해도 약 350 (출석 똥통과 비슷한 정도).
## 저장은 [daily] 칸(날짜·판에서 모은 숫자·받은 표시)이라 클라우드 저장에 같이 가요. 날짜가 바뀌면 0부터.
## 켜고 끄기 switches.daily, 보상 배수 원격 daily_reward_mult(기본 1.0).
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const SECTION := "daily"
const COUNT := 3

## 미션 풀: key(Titles.record_run 의 이름과 같음), need, coins, text
const POOL := [
	{"id": "d_farts", "key": "farts", "need": 400, "coins": 100, "text": "방귀 400번 뀌기"},
	{"id": "d_farts2", "key": "farts", "need": 800, "coins": 150, "text": "방귀 800번 뀌기"},
	{"id": "d_kills", "key": "kills", "need": 3000, "coins": 100, "text": "적 3,000마리 물리치기"},
	{"id": "d_kills2", "key": "kills", "need": 6000, "coins": 150, "text": "적 6,000마리 물리치기"},
	{"id": "d_boss", "key": "bosses", "need": 10, "coins": 120, "text": "보스 10마리 쓰러뜨리기"},
	{"id": "d_runs", "key": "runs", "need": 5, "coins": 100, "text": "서바이버 5판 하기"},
	{"id": "d_runs2", "key": "runs", "need": 8, "coins": 150, "text": "서바이버 8판 하기"},
	{"id": "d_time", "key": "minutes", "need": 25, "coins": 120, "text": "합쳐서 25분 버티기"},
]

## 확인용: 비워 두면 기기의 오늘 날짜
static var fake_today := ""


static func on() -> bool:
	return Remote.on("daily")


static func today() -> String:
	return fake_today if fake_today != "" else Time.get_date_string_from_system()


## 날짜가 바뀌었으면 숫자와 받은 표시를 비워요 (시계를 뒤로 돌려도 같은 날이면 그대로)
static func _sync() -> void:
	if String(Save.get_value("date", "", SECTION)) != today():
		var cfg := Save._load()
		if cfg.has_section(SECTION):
			cfg.erase_section(SECTION)
		Save._store(cfg)
		Save.set_value("date", today(), SECTION)


## 오늘의 미션 3개 (날짜 숫자로 정해서 하루 동안 같아요. 같은 종류는 한 번만)
static func todays() -> Array:
	var d := today().replace("-", "")
	var seed_n := int(d) if d.is_valid_int() else 0
	var out: Array = []
	var keys := {}
	var i := 0
	while out.size() < COUNT and i < 200:
		var m: Dictionary = POOL[(seed_n * 7 + i * 3 + i * i) % POOL.size()]
		if not keys.has(m.key):
			keys[m.key] = true
			out.append(m)
		i += 1
	return out


static func progress(m: Dictionary) -> int:
	_sync()
	return mini(int(Save.get_value(String(m.key), 0, SECTION)), int(m.need))


static func done(m: Dictionary) -> bool:
	return progress(m) >= int(m.need)


static func claimed(m: Dictionary) -> bool:
	_sync()
	return bool(Save.get_value("got_" + String(m.id), false, SECTION))


static func reward(m: Dictionary) -> int:
	return int(round(float(m.coins) * Remote.num("daily_reward_mult")))


## 달성한 미션의 똥전을 받아요. 받았으면 받은 똥전 수, 못 받으면 0
static func claim(m: Dictionary) -> int:
	if not on() or not done(m) or claimed(m):
		return 0
	var c := reward(m)
	Save.set_value("got_" + String(m.id), true, SECTION)
	Save.set_value("coins", Save.survivor_coins() + c, "survivor")
	return c


## 판이 끝났어요 (Titles.record_run 과 같은 add 사전)
static func record(add: Dictionary) -> void:
	_sync()
	for k in add:
		if int(add[k]) != 0:
			Save.set_value(String(k), int(Save.get_value(String(k), 0, SECTION)) + int(add[k]), SECTION)
