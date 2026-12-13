extends RefCounted
## 매일 미션 (2026-12-06 주인님 "일반 미션은 없어?" → "매일 미션 3개") [제안]
## 하루(기기 날짜)마다 풀에서 3개가 정해지고(날짜로 고정, 앱을 다시 켜도 같아요), 달성하면 똥전을 조금 받아요.
## 똥전 수급을 낮추라는 지시가 있어서 보상은 작게: 한 개 100~150, 하루 5개 다 해도 약 400 (2026-12-13 5개로 늘리며 보상 배수 0.7) (출석 똥통과 비슷한 정도).
## 저장은 [daily] 칸(날짜·판에서 모은 숫자·받은 표시)이라 클라우드 저장에 같이 가요. 날짜가 바뀌면 0부터.
## 켜고 끄기 switches.daily, 보상 배수 원격 daily_reward_mult(기본 1.0).
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const SECTION := "daily"
const COUNT := 5   ## 기본 개수. 원격 daily_mission_count 로 조절(1~8)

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
	## 2026-12-13 새 미션 8개 [제안] (오빠 "제안한 것 다 넣어봐"). "set": true 는 서로 다른 것의 수를 세요.
	{"id": "d_hard", "key": "hard", "need": 1, "coins": 150, "text": "어려움 모드로 한 판 하기"},
	{"id": "d_raid", "key": "raids", "need": 1, "coins": 120, "text": "레이드 보스에 도전하기"},
	{"id": "d_rune", "key": "runefull", "need": 1, "coins": 100, "text": "룬을 모두 끼우고 한 판 클리어"},
	{"id": "d_outfit", "key": "outfit", "need": 1, "coins": 80, "text": "옷 강화 한 번 하기"},
	{"id": "d_hero", "key": "heroes", "need": 2, "coins": 100, "text": "영웅 2명으로 한 판씩 하기", "set": true},
	{"id": "d_rank", "key": "rank", "need": 1, "coins": 100, "text": "순위표에 점수 올리기"},
	{"id": "d_ranged", "key": "ranged", "need": 50, "coins": 120, "text": "원거리·포격 똥 50마리 물리치기"},
	{"id": "d_stage", "key": "stages", "need": 3, "coins": 200, "text": "서로 다른 무대 3곳에서 한 판씩", "set": true},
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


## 오늘의 미션 5개(원격으로 조절) (날짜 숫자로 정해서 하루 동안 같아요. 같은 종류는 한 번만)
static func count() -> int:
	return clampi(int(Remote.num("daily_mission_count")), 1, 8)


static func todays() -> Array:
	var n := count()
	var d := today().replace("-", "")
	var seed_n := int(d) if d.is_valid_int() else 0
	var out: Array = []
	var keys := {}
	var i := 0
	while out.size() < n and i < 400:
		var m: Dictionary = POOL[(seed_n * 7 + i * 3 + i * i) % POOL.size()]
		if not keys.has(m.key):
			keys[m.key] = true
			out.append(m)
		i += 1
	return out


static func progress(m: Dictionary) -> int:
	_sync()
	var v = Save.get_value(String(m.key), 0, SECTION)
	return mini(v.size() if v is Array else int(v), int(m.need))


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


## 한 가지가 일어났어요 (레이드 도전·옷 강화·순위표 올리기 같은 것)
static func bump(key: String, n := 1) -> void:
	if on():
		record({key: n})


## 서로 다른 것을 세는 칸 (영웅·무대). 같은 값은 한 번만 들어가요. 숫자 칸과 이름이 겹치지 않아요.
static func _add_set(key: String, val: Variant) -> void:
	var arr = Save.get_value(key, [], SECTION)
	if not (arr is Array):
		arr = []
	if not arr.has(val):
		arr = arr.duplicate()
		arr.append(val)
		Save.set_value(key, arr, SECTION)


## 서바이버 한 판이 끝났어요 (레이드는 빼요): {hard, hero, stage, ranged, runefull_clear}
static func record_run_extra(x: Dictionary) -> void:
	if not on():
		return
	_sync()
	var add := {"ranged": int(x.get("ranged", 0))}
	if bool(x.get("hard", false)):
		add["hard"] = 1
	if bool(x.get("runefull_clear", false)):
		add["runefull"] = 1
	record(add)
	_add_set("heroes", String(x.get("hero", "")))
	_add_set("stages", int(x.get("stage", 0)))
