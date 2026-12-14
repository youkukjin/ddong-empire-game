extends RefCounted
## 칭호 미션 (2026-12-06 주인님 "개그 요소로 칭호 효과 미션") [제안]
## 미션을 채우면 칭호를 얻고, 하나를 골라 달면 작은 능력치와 개그 한마디가 생겨요.
## 모은 숫자(판 끝날 때 더함)는 save.cfg 의 [titles] 칸에 저장돼서 클라우드 저장에 그대로 같이 가요. 옛 저장엔 없으니 0부터.
## 능력치는 소폭이고 원격 설정 title_power(기본 1.0)로 전체 크기를 조절, switches.titles 로 끌 수 있어요.
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Daily := preload("res://scripts/daily_missions.gd")
const SECTION := "titles"

## 모으는 숫자 (key -> 쉬운 이름)
## 깔끔한 판 = 1분 이상 버티고 받은 피해 합이 이 값 이하 (2026-12-06 주인님 "한 대도 안 맞기는 못할 것 같다")
const CLEAN_MAX_TAKEN := 60.0
const COUNTERS := {
	"farts": "방귀", "kills": "물리친 적", "bosses": "보스 처치", "clears": "대마왕 처치", "clean": "거의 안 맞은 판",
	"taken": "받은 피해", "runs": "도전한 판", "falls": "쓰러진 횟수", "minutes": "버틴 시간(분)", "storms": "똥 폭풍 만난 판",
}

## 칭호 목록. need = 채울 숫자, fx = 달면 생기는 능력치(Rules의 apply와 같은 이름), gag = 달았을 때 한마디
const LIST := [
	{"id": "fart1", "name": "방귀 꿈나무", "key": "farts", "need": 500, "fx": {"speed": 0.02}, "gag": "뿌웅~ 연습 중!"},
	{"id": "fart2", "name": "방귀 대장", "key": "farts", "need": 5000, "fx": {"area": 0.03}, "gag": "내 방귀는 우렁차다!"},
	{"id": "fart3", "name": "방귀 폭격기", "key": "farts", "need": 50000, "fx": {"area": 0.04, "dmg": 0.02}, "gag": "지구가 흔들린다, 뿡!"},
	{"id": "kill1", "name": "똥 청소부", "key": "kills", "need": 5000, "fx": {"dmg": 0.02}, "gag": "빗자루 들고 출동!"},
	{"id": "kill2", "name": "파리대왕", "key": "kills", "need": 100000, "fx": {"dmg": 0.04}, "gag": "파리들아, 짐을 따르라!"},
	{"id": "boss1", "name": "보스 사냥꾼", "key": "bosses", "need": 100, "fx": {"crit": 0.03}, "gag": "보스? 간식이지!"},
	{"id": "clear1", "name": "똥제국의 구세주", "key": "clears", "need": 30, "fx": {"hp_flat": 10.0}, "gag": "제국이 나를 부른다!"},
	{"id": "clean1", "name": "거의 안 맞은 깔끔쟁이", "key": "clean", "need": 20, "fx": {"armor": 0.03}, "gag": "옷에 흙 묻히기 싫어!"},
	{"id": "tank1", "name": "엉덩이 맷집왕", "key": "taken", "need": 100000, "fx": {"hp_flat": 12.0}, "gag": "아야! 안 아파요!"},
	{"id": "run1", "name": "개근상 똥", "key": "runs", "need": 300, "fx": {"xp": 0.03}, "gag": "오늘도 출석 완료!"},
	{"id": "fall1", "name": "넘어지기 달인", "key": "falls", "need": 200, "fx": {"hp_flat": 8.0}, "gag": "괜찮아, 또 일어나면 돼!"},
	{"id": "time1", "name": "화장실 단골손님", "key": "minutes", "need": 1800, "fx": {"regen": 0.15}, "gag": "여기가 우리 집이야~"},
]


static func on() -> bool:
	return Remote.on("titles")


static func count(key: String) -> int:
	return int(Save.get_value(key, 0, SECTION))


static func get_title(id: String) -> Dictionary:
	for t in LIST:
		if t.id == id:
			return t
	return {}


static func unlocked(id: String) -> bool:
	var t := get_title(id)
	return not t.is_empty() and count(String(t.key)) >= int(t.need)


static func equipped() -> String:
	var id := String(Save.get_value("equipped", "", SECTION))
	return id if unlocked(id) else ""


static func set_equipped(id: String) -> void:
	if id == "" or unlocked(id):
		Save.set_value("equipped", id, SECTION)


## 얻은 칭호 id 목록
static func unlocked_ids() -> Array:
	var out: Array = []
	for t in LIST:
		if unlocked(String(t.id)):
			out.append(String(t.id))
	return out


## 판이 끝났어요: stats = {farts, kills, bosses, cleared, taken, time(초)}. 새로 얻은 칭호 이름 목록을 돌려줘요.
static func record_run(stats: Dictionary) -> Array:
	var before := unlocked_ids()
	var add := {
		"farts": int(stats.get("farts", 0)), "kills": int(stats.get("kills", 0)), "bosses": int(stats.get("bosses", 0)),
		"clears": 1 if bool(stats.get("cleared", false)) else 0,
		"clean": 1 if float(stats.get("taken", 0.0)) <= CLEAN_MAX_TAKEN and float(stats.get("time", 0.0)) >= 60.0 else 0,
		"taken": int(round(float(stats.get("taken", 0.0)))), "runs": 1,
		"falls": 0 if bool(stats.get("cleared", false)) else 1, "storms": 1 if bool(stats.get("storm", false)) else 0, "minutes": int(float(stats.get("time", 0.0)) / 60.0),
	}
	Daily.record(add)    # 매일 미션도 같은 숫자로
	for k in add:
		if int(add[k]) != 0:
			Save.set_value(k, count(String(k)) + int(add[k]), SECTION)
	var out: Array = []
	for id in unlocked_ids():
		if not before.has(id):
			out.append(String(get_title(id).name))
	return out


## 지금 단 칭호의 능력치 (꺼져 있으면 빈 사전)
static func current_fx() -> Dictionary:
	if not on():
		return {}
	var t := get_title(equipped())
	return {} if t.is_empty() else t.fx


static func power() -> float:
	return Remote.num("title_power")


static func current_gag() -> String:
	var t := get_title(equipped()) if on() else {}
	return "" if t.is_empty() else String(t.gag)


static func current_name() -> String:
	var t := get_title(equipped()) if on() else {}
	return "" if t.is_empty() else String(t.name)
