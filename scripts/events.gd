extends RefCounted
## 이벤트 (2026-12-25 둘째 의견: 공개 뒤 "다운 수 10만 이벤트" 같은 감사 이벤트 목록에서 보상 받기).
## 이벤트 하나는 보상을 한 번만 받아요. 받은 번호는 save.cfg [events] 에 남아서 클라우드 저장 없이도 기기에 그대로예요.
##  - 지금은 꺼져 있어요: 원격 설정 switches.events 가 true 이고, events_open 에 번호가 있을 때만 그 이벤트가 목록에 나와요.
##    (공개 뒤 다운로드 수가 되면 config/remote_config.json 만 고쳐서 하나씩 열어요. 새 빌드 필요 없음)
##  - 이벤트 글·똥전 수는 [제안]. 똥전 수는 원격 설정 event_coins {"번호": 수} 로 바꿀 수 있어요.

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")

const SECTION := "events"
const MAX_COINS := 100000

## 이벤트 목록: 번호, 제목, 짧은 감사 글, 기본 똥전
const LIST := [
	{"id": "open", "title": "오픈 기념 이벤트", "text": "똥제국의 위기를 찾아와 주셔서 고마워요! 첫 선물이에요.", "coins": 1000},
	{"id": "dl_100k", "title": "다운 수 10만 이벤트", "text": "10만 명이 함께해 주셨어요! 고마운 마음을 담았어요.", "coins": 2000},
	{"id": "dl_300k", "title": "다운 수 30만 이벤트", "text": "30만 다운로드 감사해요! 앞으로도 열심히 만들게요.", "coins": 3000},
	{"id": "dl_500k", "title": "다운 수 50만 이벤트", "text": "세상에, 50만 다운로드예요! 모두 고마워요.", "coins": 5000},
	{"id": "content", "title": "새 콘텐츠 추가 이벤트", "text": "새 콘텐츠를 추가했어요! 즐겁게 놀아 주세요.", "coins": 1500},
]


static func enabled() -> bool:
	return Remote.on("events")


static func info(id: String) -> Dictionary:
	for e in LIST:
		if e.id == id:
			return e
	return {}


## 이 이벤트로 받는 똥전 (원격 설정 값이 있으면 그것, 0~MAX)
static func coins(id: String) -> int:
	var e := info(id)
	if e.is_empty():
		return 0
	var over: Dictionary = Remote.event_coins()
	return clampi(int(over.get(id, e.coins)), 0, MAX_COINS)


## 지금 열려 있는 이벤트 (원격 설정 events_open 에 든 것, LIST 순서)
static func open_list() -> Array:
	var out: Array = []
	if not enabled():
		return out
	var open: Array = Remote.events_open()
	for e in LIST:
		if open.has(e.id):
			out.append(e)
	return out


static func claimed_ids() -> Array:
	return Save.get_value("done", [], SECTION)


static func is_claimed(id: String) -> bool:
	return claimed_ids().has(id)


static func can_claim(id: String) -> bool:
	return enabled() and Remote.events_open().has(id) and not info(id).is_empty() and not is_claimed(id)


## 받을 보상이 하나라도 있으면 true (처음 화면 빨간 점)
static func has_news() -> bool:
	for e in open_list():
		if not is_claimed(e.id):
			return true
	return false


## 보상 받기. 받은 똥전을 돌려줘요 (못 받으면 0). 같은 이벤트는 한 번만.
static func claim(id: String) -> int:
	if not can_claim(id):
		return 0
	var n := coins(id)
	var done: Array = claimed_ids().duplicate()
	done.append(id)
	Save.set_value("done", done, SECTION)
	Save.set_value("coins", Save.survivor_coins() + n, "survivor")
	return n
