extends RefCounted
## 배지 (2026-12-13 수집 4/6 [제안]): 업적 11가지 x 동·은·금 3단계 = 33개. 모으면 3D 메달이 열리고,
## 마음에 드는 3개를 프로필(이름과 나라 화면)과 수집 화면 맨 위 진열대에 올려 둬요. 능력치는 없고 자랑용이에요.
## 모으는 숫자는 칭호 미션(titles.gd) 카운터 + 도감·옷·부적·사용자 레벨·무대 진행을 그대로 읽어요. 저장: save.cfg [badges]
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Titles := preload("res://scripts/titles.gd")
const Codex := preload("res://scripts/codex.gd")
const Charms := preload("res://scenes/survivor/charms.gd")
const UserLevel := preload("res://scripts/user_level.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const SECTION := "badges"
const SHOW_MAX := 3
const TIERS := ["동", "은", "금"]
const TIER_COLORS := [Color(0.82, 0.52, 0.3), Color(0.8, 0.84, 0.9), Color(1.0, 0.8, 0.25)]

## key = 모으는 숫자 이름, need = 동·은·금 목표, shape = 3D 무늬
const GROUPS := [
	{"id": "fart", "name": "방귀", "key": "farts", "need": [500, 5000, 50000], "unit": "번", "shape": "cloud", "text": "방귀 뀌기"},
	{"id": "kill", "name": "청소", "key": "kills", "need": [3000, 30000, 200000], "unit": "마리", "shape": "broom", "text": "적 물리치기"},
	{"id": "boss", "name": "보스 사냥", "key": "bosses", "need": [10, 50, 200], "unit": "마리", "shape": "swords", "text": "보스 처치"},
	{"id": "clear", "name": "구세주", "key": "clears", "need": [1, 10, 50], "unit": "번", "shape": "trophy", "text": "대마왕 처치"},
	{"id": "run", "name": "개근", "key": "runs", "need": [10, 100, 500], "unit": "판", "shape": "shoe", "text": "도전한 판"},
	{"id": "time", "name": "버티기", "key": "minutes", "need": [100, 1000, 5000], "unit": "분", "shape": "clock", "text": "버틴 시간"},
	{"id": "codex", "name": "똥 박사", "key": "codex", "need": [10, 30, 57], "unit": "칸", "shape": "book", "text": "도감 채우기"},
	{"id": "outfit", "name": "옷 부자", "key": "outfits", "need": [10, 60, 150], "unit": "벌", "shape": "hat", "text": "옷 모으기"},
	{"id": "charm", "name": "부적 수집가", "key": "charms", "need": [3, 8, 15], "unit": "개", "shape": "clover", "text": "부적 열기"},
	{"id": "level", "name": "레벨왕", "key": "level", "need": [5, 20, 50], "unit": "레벨", "shape": "star", "text": "사용자 레벨"},
	{"id": "stage", "name": "탐험가", "key": "stages", "need": [3, 6, 10], "unit": "곳", "shape": "flag", "text": "열린 무대"},
]


static func on() -> bool:
	return Remote.on("badges")


## 모은 숫자 (key -> 지금 값)
static func metric(key: String) -> int:
	match key:
		"codex":
			return Codex.found()
		"outfits":
			var n := 0
			for hid in Rules.HEROES:
				for id in Rules.EQUIP:
					if Rules.equip_fits(String(id), String(hid)) and Save.equip_owned(String(id)):
						n += 1
			return n
		"charms":
			return Charms.unlocked_ids().size()
		"level":
			return UserLevel.level()
		"stages":
			return Save.survivor_stages_open()
	return Titles.count(key)


## 배지 목록 (그룹 x 3단계). id = "그룹_단계번호(0~2)"
static func all() -> Array:
	var out: Array = []
	for g in GROUPS:
		for t in 3:
			out.append({"id": "%s_%d" % [g.id, t], "group": g.id, "tier": t, "name": "%s %s 배지" % [TIERS[t], g.name],
				"key": g.key, "need": int(g.need[t]), "shape": g.shape, "col": TIER_COLORS[t],
				"text": "%s %s%s" % [g.text, _comma(int(g.need[t])), g.unit]})
	return out


static func get_badge(id: String) -> Dictionary:
	for b in all():
		if b.id == id:
			return b
	return {}


static func earned(b: Dictionary) -> bool:
	return metric(String(b.key)) >= int(b.need) or bool(Save.get_value("got_" + String(b.id), false, SECTION))


static func progress(b: Dictionary) -> int:
	return mini(metric(String(b.key)), int(b.need))


static func earned_count() -> int:
	var n := 0
	for b in all():
		if earned(b):
			n += 1
	return n


## 새로 얻은 배지를 저장하고 이름 목록을 돌려줘요 (판 끝에서 불러요). 한 번 얻으면 숫자가 줄어도(옷 환불 등) 그대로예요.
static func check_new() -> Array:
	var out: Array = []
	if not on():
		return out
	for b in all():
		if not bool(Save.get_value("got_" + String(b.id), false, SECTION)) and metric(String(b.key)) >= int(b.need):
			Save.set_value("got_" + String(b.id), true, SECTION)
			out.append(String(b.name))
	return out


## 진열대 (최대 3개, 얻은 것만)
static func showcase() -> Array:
	var out: Array = []
	for id in Save.get_value("show", [], SECTION):
		var b := get_badge(String(id))
		if not b.is_empty() and earned(b) and out.size() < SHOW_MAX:
			out.append(String(id))
	return out


## 진열대에 올리기/내리기 (가득 차면 가장 오래된 것이 내려가요)
static func toggle_show(id: String) -> void:
	var cur := showcase()
	if cur.has(id):
		cur.erase(id)
	else:
		var b := get_badge(id)
		if b.is_empty() or not earned(b):
			return
		cur.append(id)
		while cur.size() > SHOW_MAX:
			cur.pop_front()
	Save.set_value("show", cur, SECTION)


## 진열대가 가득 찼을 때 한 칸을 골라 바꾸기 (자리는 그대로)
static func replace_show(old_id: String, new_id: String) -> void:
	var cur := showcase()
	var i := cur.find(old_id)
	var b := get_badge(new_id)
	if i < 0 or b.is_empty() or not earned(b) or cur.has(new_id):
		return
	cur[i] = new_id
	Save.set_value("show", cur, SECTION)


static func _comma(n: int) -> String:
	var t := str(n)
	var out := ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0:
			out += ","
		out += t[i]
	return out
