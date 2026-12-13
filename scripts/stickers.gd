extends RefCounted
## 무대 스티커 (2026-12-13 수집 5/6 [제안]): 무대마다 숨은 스티커 3개 x 난이도 3단계(일반·어려움·지옥) = 90개.
## 조건을 채우면 판 끝에 붙어요. 처음엔 '???'로 숨어 있다가 얻으면 이름과 조건이 보여요. 능력치 없음(자랑용).
##   1 클리어   : 무대 마지막 보스(대마왕·드래곤)를 물리침
##   2 사냥꾼   : 한 판에 적을 목표 마리 수 이상 물리침 (무대·난이도가 높을수록 많이)
##   3 보스 사냥: 그 무대 중간 보스 4마리를 한 판에 전부 물리침
## 저장: save.cfg [stickers] 의 "s무대_난이도_번호" = true (클라우드 저장에 같이 가요)
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const SECTION := "stickers"
const LEVELS := ["일반", "어려움", "지옥"]
const KINDS := ["클리어", "사냥꾼", "보스 사냥"]
const MID := ["bat", "golem", "wyrm", "captain"]


static func on() -> bool:
	return Remote.on("stickers")


static func level_of(hard: bool, hell: bool) -> int:
	return 2 if hell else (1 if hard else 0)


## 사냥꾼 스티커 목표 마리 수
static func kill_need(stage: int, lv: int) -> int:
	return int(round((300.0 + 80.0 * stage) * [1.0, 1.5, 2.0][lv] / 10.0)) * 10


static func key(stage: int, lv: int, n: int) -> String:
	return "s%d_%d_%d" % [stage, lv, n]


static func has(stage: int, lv: int, n: int) -> bool:
	return bool(Save.get_value(key(stage, lv, n), false, SECTION))


static func name_of(stage: int, n: int) -> String:
	return "%s %s" % [String(Rules.STAGES[stage].name), KINDS[n]]


static func cond_text(stage: int, lv: int, n: int) -> String:
	match n:
		0:
			return "마지막 보스 물리치기"
		1:
			return "한 판에 적 %d마리 물리치기" % kill_need(stage, lv)
	return "중간 보스 4마리 모두 물리치기"


## 한 무대·난이도에서 얻은 수 (0~3)
static func count_at(stage: int, lv: int) -> int:
	var n := 0
	for i in 3:
		if has(stage, lv, i):
			n += 1
	return n


## 한 무대 전체 (모든 난이도) 얻은 수 / 전체 수
static func count_stage(stage: int) -> int:
	var n := 0
	for lv in 3:
		n += count_at(stage, lv)
	return n


static func total() -> int:
	return Rules.STAGES.size() * 9


static func found() -> int:
	var n := 0
	for s in Rules.STAGES.size():
		n += count_stage(s)
	return n


## 판 끝: {stage, hard, hell, cleared, kills, seen(도감 seen 사전: id -> 1|2)}. 새로 붙은 스티커 이름 목록.
static func record_run(r: Dictionary) -> Array:
	var out: Array = []
	if not on():
		return out
	var stage := int(r.stage)
	var lv := level_of(bool(r.get("hard", false)), bool(r.get("hell", false)))
	var ok := [bool(r.get("cleared", false)), int(r.get("kills", 0)) >= kill_need(stage, lv), true]
	var seen: Dictionary = r.get("seen", {})
	for k in MID:
		if int(seen.get("b%d_%s" % [stage, k], 0)) < 2:
			ok[2] = false
	for n in 3:
		if ok[n] and not has(stage, lv, n):
			Save.set_value(key(stage, lv, n), true, SECTION)
			out.append("%s%s" % ["" if lv == 0 else "[%s] " % LEVELS[lv], name_of(stage, n)])
	return out
