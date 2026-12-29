extends RefCounted
## 오늘의 황당 규칙 (2026-12-29 오빠 "매일 하고 싶은 새 놀이" → 둘 다 하기로, 규칙 7가지·도장·보상은 모두 [제안]).
## 날마다(요일마다) 규칙이 바뀌는 3분짜리 특별 판. 3분을 버티면 그날 도장 1개와 똥전을 받아요.
## 빠진 날이 있어도 벌은 없어요. 도장을 모으면 특별한 똥 모양(몸 색)도 받아요.
## 하루에 몇 번이든 할 수 있지만 보상과 도장은 그날 첫 성공 한 번만이에요 (똥전 수급을 낮추라는 지시).
## 켜고 끄기: 원격 설정 switches.odd_day, 시간 odd_secs, 보상 odd_coins.
## 저장은 [odd] 칸(도장 수·마지막 성공 날짜·받은 도장 보상) 이라 기기에 그대로 남아요.
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Skins := preload("res://scripts/skins.gd")
const SECTION := "odd"

## 요일(Godot weekday: 0 일 ~ 6 토)마다 하나. effects 는 survivor_rules.gd 의 odd_* 가 읽어요.
const RULES := {
	"kingfart": {"weekday": 1, "name": "왕방귀 날", "short": "방귀 범위가 3배!", "desc": "방귀가 화면을 덮을 만큼 커져요.\n방귀 범위 3배, 대신 적도 조금 많아요.", "color": Color(0.95, 0.75, 0.3)},
	"tiny": {"weekday": 2, "name": "꼬마 나라 날", "short": "나는 작고 빨라, 적은 거대!", "desc": "나는 작고 빨라요.\n적은 몸이 커지고 느려져요.", "color": Color(0.55, 0.85, 0.5)},
	"slippery": {"weekday": 3, "name": "미끌미끌 날", "short": "바닥이 전부 얼음!", "desc": "바닥이 얼음이라 멈추기 힘들어요.\n미끄러지며 적을 쓸어요.", "color": Color(0.55, 0.8, 0.98)},
	"rain": {"weekday": 4, "name": "똥비 날", "short": "하늘에서 아이템이 와르르!", "desc": "하늘에서 아이템이 비처럼 쏟아져요.\n부지런히 주워 먹어요.", "color": Color(0.6, 0.65, 0.95)},
	"slow": {"weekday": 5, "name": "느릿느릿 날", "short": "적이 느려졌지만 떼로 와요!", "desc": "적이 아주 느려요.\n대신 두 배로 몰려와요.", "color": Color(0.75, 0.6, 0.9)},
	"feast": {"weekday": 6, "name": "빵빵 잔칫날", "short": "경험치 2배, 레벨업 팡팡!", "desc": "구슬이 두 배로 들어와요.\n카드를 쑥쑥 골라요.", "color": Color(1.0, 0.6, 0.65)},
	"sweep": {"weekday": 0, "name": "쓱싹 쓱싹 날", "short": "적이 약해서 우르르 쓸려요!", "desc": "적이 물렁물렁해요.\n한 번에 와르르 쓸어 담아요.", "color": Color(1.0, 0.85, 0.4)},
}
const ORDER := ["kingfart", "tiny", "slippery", "rain", "slow", "feast", "sweep"]

## 도장 보상 [제안]: 도장 수 -> {coins, skin}
const STAMP_REWARDS := [
	{"need": 3, "coins": 300, "skin": ""},
	{"need": 7, "coins": 500, "skin": "c_rainbow"},
	{"need": 14, "coins": 800, "skin": ""},
	{"need": 21, "coins": 1000, "skin": "c_clown"},
	{"need": 30, "coins": 1500, "skin": ""},
]

## 확인용: 비워 두면 기기의 오늘
static var fake_today := ""
static var fake_weekday := -1


static func on() -> bool:
	return Remote.on("odd_day")


static func today() -> String:
	return fake_today if fake_today != "" else Time.get_date_string_from_system()


static func weekday() -> int:
	if fake_weekday >= 0:
		return fake_weekday
	return int(Time.get_date_dict_from_system().weekday)


static func rule_for_weekday(wd: int) -> String:
	for id in ORDER:
		if int(RULES[id].weekday) == wd:
			return String(id)
	return "kingfart"


static func today_rule() -> String:
	return rule_for_weekday(weekday())


static func secs() -> float:
	return Remote.num("odd_secs")


static func info(id: String) -> Dictionary:
	return RULES.get(id, {})


static func stamps() -> int:
	return int(Save.get_value("stamps", 0, SECTION))


## 오늘 이미 도장을 받았는지
static func done_today() -> bool:
	return String(Save.get_value("last", "", SECTION)) == today()


## 이 도장 수의 보상을 이미 받았는지
static func reward_taken(need: int) -> bool:
	return bool(Save.get_value("r%d" % need, false, SECTION))


## 어떤 규칙을 몇 번 깼는지 (도감 느낌의 작은 기록)
static func cleared_times(id: String) -> int:
	return int(Save.get_value("c_" + id, 0, SECTION))


## 3분을 버텼어요: 오늘 첫 성공이면 도장 +1, 똥전, 도장 보상. 돌려주는 값: {first, coins, stamps, rewards:[{need,coins,skin_name}]}
static func clear(id: String) -> Dictionary:
	Save.set_value("c_" + id, cleared_times(id) + 1, SECTION)
	if done_today():
		return {"first": false, "coins": 0, "stamps": stamps(), "rewards": []}
	var n := stamps() + 1
	Save.set_value("stamps", n, SECTION)
	Save.set_value("last", today(), SECTION)
	var coins := int(Remote.num("odd_coins"))
	var rewards: Array = []
	for r in STAMP_REWARDS:
		var need := int(r.need)
		if n >= need and not reward_taken(need):
			Save.set_value("r%d" % need, true, SECTION)
			coins += int(r.coins)
			var sk := ""
			if String(r.skin) != "":
				var got := Skins.grant([String(r.skin)])
				sk = String(got[0]) if not got.is_empty() else ""
			rewards.append({"need": need, "coins": int(r.coins), "skin": sk})
	Save.set_value("coins", Save.survivor_coins() + coins, "survivor")
	return {"first": true, "coins": coins, "stamps": n, "rewards": rewards}


## 다음 도장 보상까지 (없으면 빈 사전)
static func next_reward() -> Dictionary:
	for r in STAMP_REWARDS:
		if not reward_taken(int(r.need)):
			return r
	return {}
