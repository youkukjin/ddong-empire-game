extends RefCounted
## 코믹 부적 6가지 (2026-12-06 주인님). 영웅마다 한 칸, 6가지 중 하나를 골라 끼워요.
## 얻는 법: 부적마다 미션 하나를 깨야만 열려요 (똥전 구매 없음, 주인님 결정). 미션 숫자는 칭호 미션(titles.gd)과
## 같은 [titles] 저장 칸을 써서 클라우드 저장에도 그대로 같이 가요. 미션 내용은 [제안].
## 능력치는 원격 설정 charm_* 로 조절해요 (config/README.md), switches.charms 로 끌 수 있어요.
## 판 안의 동작은 survivor_rules.gd 의 부적 부분.

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Titles := preload("res://scripts/titles.gd")

const ORDER := ["tissue", "plunger", "signal", "bidet", "freshener", "clover"]

## name 이름, short 한 줄, desc 쉬운 설명, cost 똥전 값, col 대표 색
const DATA := {
	"tissue": {"key": "falls", "need": 10, "gag": "넘어져 봐야 휴지 한 칸의 고마움을 알아요", "name": "휴지 한 칸 부적", "short": "위기 모면", "col": Color(0.96, 0.96, 0.98),
		"desc": "쓰러질 때 한 번, 체력 30%로 다시 일어나고 둘레 적을 밀쳐내요"},
	"plunger": {"key": "kills", "need": 3000, "gag": "막힌 길은 뚫어뻥으로 뻥!", "name": "황금 뚫어뻥 부적", "short": "자석 파밍", "col": Color(1.0, 0.8, 0.2),
		"desc": "구슬 끌어당기는 거리가 50% 넓어져요"},
	"signal": {"key": "storms", "need": 3, "gag": "폭풍 속에서도 속이 시원하게", "name": "쾌변 신호 부적", "short": "폭풍 폭발", "col": Color(1.0, 0.85, 0.35),
		"desc": "똥 폭풍이 시작되는 순간 황금 후광이 터지고, 15초 동안 공격력·공격 속도 30% UP"},
	"bidet": {"key": "clears", "need": 3, "gag": "큰일을 치른 뒤엔 비데가 최고!", "name": "비데 물줄기 부적", "short": "밀치기", "col": Color(0.4, 0.75, 1.0),
		"desc": "7초마다 앞으로 물줄기를 쏴서 적을 멀리 밀고 느려지게 해요"},
	"freshener": {"key": "farts", "need": 1500, "gag": "뀐 방귀는 향기로 덮어요", "name": "방향제 부적", "short": "보호막", "col": Color(0.6, 0.95, 0.75),
		"desc": "7초마다 향기 보호막이 생겨 공격 한 번을 막고, 있는 동안 체력이 천천히 차올라요"},
	"clover": {"key": "runs", "need": 30, "gag": "꾸준한 똥에게 행운이 와요", "name": "네잎클로버 똥 부적", "short": "똥전 UP", "col": Color(0.4, 0.85, 0.35),
		"desc": "한 판이 끝나고 받는 똥전이 20% 늘어요"},
}


static func exists(id: String) -> bool:
	return DATA.has(id)


## 미션: 모은 숫자가 목표를 넘으면 열려요
## 부적 미션 목표 = 기본 숫자 x 원격 설정 charm_mission_mult (기본 10배, 칭호 미션 숫자는 그대로)
static func need(id: String) -> int:
	return int(DATA[id].need) * maxi(1, roundi(Remote.num("charm_mission_mult")))


## 한 번 열린 부적은 저장해 두어, 배수를 올려도 다시 잠기지 않아요 (소급 취소 없음)
static func owned(id: String) -> bool:
	if not exists(id):
		return false
	if bool(Save.get_value("charm_got_" + id, false, "survivor")):
		return true
	if Titles.count(String(DATA[id].key)) >= need(id):
		Save.set_value("charm_got_" + id, true, "survivor")
		return true
	return false


static func progress(id: String) -> int:
	return mini(Titles.count(String(DATA[id].key)), need(id))


## 미션 글 (예: "쓰러진 횟수 10번")
static func mission_text(id: String) -> String:
	var d: Dictionary = DATA[id]
	return "%s %s" % [String(Titles.COUNTERS[d.key]), _comma(need(id))]


static func _comma(n: int) -> String:
	var t := str(n)
	var out := ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0:
			out += ","
		out += t[i]
	return out


static func unlocked_ids() -> Array:
	var out: Array = []
	for id in ORDER:
		if owned(id):
			out.append(id)
	return out


## 이 영웅이 끼운 부적 ("" = 없음). 아직 못 연 부적은 끼운 것으로 안 쳐요
static func equipped(hid: String) -> String:
	if not Remote.on("charms"):
		return ""
	var id := String(Save.get_value("charm_" + hid, "", "survivor"))
	return id if owned(id) else ""


## 이미 끼운 걸 다시 누르면 빼요
static func equip(hid: String, id: String) -> void:
	if id == "" or owned(id):
		Save.set_value("charm_" + hid, id, "survivor")


## 풀이: 원격 설정으로 바뀌는 숫자를 글에 넣어요
static func desc(id: String) -> String:
	match id:
		"tissue":
			return "쓰러질 때 한 번, 체력 %d%%로 다시 일어나고 둘레 적을 밀쳐내요" % roundi(Remote.num("charm_tissue_hp") * 100.0)
		"plunger":
			return "구슬 끌어당기는 거리가 %d%% 넓어져요" % roundi(Remote.num("charm_magnet") * 100.0)
		"signal":
			return "똥 폭풍이 시작되는 순간 황금 후광이 터지고, %d초 동안 공격력·공격 속도 %d%% UP" % [roundi(Remote.num("charm_signal_sec")), roundi(Remote.num("charm_signal_up") * 100.0)]
		"bidet":
			return "%d초마다 앞으로 물줄기를 쏴서 적을 멀리 밀고 느려지게 해요" % roundi(Remote.num("charm_bidet_cd"))
		"freshener":
			return "%d초마다 향기 보호막이 생겨 공격 한 번을 막고, 있는 동안 체력이 천천히 차올라요" % roundi(Remote.num("charm_air_cd"))
		"clover":
			return "한 판이 끝나고 받는 똥전이 %d%% 늘어요" % roundi(Remote.num("charm_clover") * 100.0)
	return ""
