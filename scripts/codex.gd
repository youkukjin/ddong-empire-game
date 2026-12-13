extends RefCounted
## 똥 도감 (2026-12-13 오빠 "죄다 넣어줘" 수집 요소 1번) [제안]
## 처음 만난 똥(졸개·중간 보스·마지막 보스·레이드 보스)을 도감에 적어요. 만난 적 없으면 그림자 칸.
## 처음 적을 때 작은 똥전을 받아요(원격 설정 codex_coin_*). 저장은 save.cfg 의 [codex] 칸이라 클라우드 저장에 같이 가요.
## 칸 id 규칙은 survivor_rules.gd codex_id(): m_종류 / b무대번호_종류 / r_종류
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const SECTION := "codex"

const MINIONS := [
	["warrior", "똥 졸개", "가장 흔한 똥이에요. 떼로 몰려와요!"],
	["runner", "달리기 똥", "발이 빨라요. 30초쯤부터 나와요."],
	["brute", "덩치 똥", "느리지만 튼튼해요. 75초쯤부터 나와요."],
	["archer", "활 똥", "멀리서 느린 탄을 쏴요. 탄을 보고 피해요!"],
	["mortar", "포격 똥", "멀리서 내 자리에 동그란 폭격을 예고해요."],
]
const BOSS_KINDS := ["bat", "golem", "wyrm", "captain"]
const RAIDS := [["mutant", "돌연변이 똥드래곤", "혼자 하는 레이드의 대보스예요."], ["octo", "먹물 똥문어", "먹물을 뿌리는 레이드 보스예요."]]


static func on() -> bool:
	return Remote.on("codex")


## 도감 전체 목록: {id, type(minion/mid/final/raid), name, group, hint, stage, kind}
static func entries() -> Array:
	var out: Array = []
	for m in MINIONS:
		out.append({"id": "m_" + m[0], "type": "minion", "name": m[1], "group": "졸개 똥", "hint": m[2], "stage": -1, "kind": m[0]})
	for i in Rules.STAGES.size():
		var sname := String(Rules.STAGES[i].name)
		var sb: Dictionary = Rules.STAGE_BOSSES[i]
		for k in BOSS_KINDS:
			out.append({"id": "b%d_%s" % [i, k], "type": "mid", "name": String(sb[k][0]), "group": "%d. %s" % [i + 1, sname],
				"hint": String(sb[k][1]), "stage": i, "kind": k})
		var fname := String(sb["demon"][0]) if sb.has("demon") else String(Rules.BOSS_NAMES["demon"])
		out.append({"id": "b%d_demon" % i, "type": "final", "name": fname, "group": "%d. %s" % [i + 1, sname],
			"hint": "5분에 나오는 마지막 보스예요.", "stage": i, "kind": "demon"})
	for r in RAIDS:
		out.append({"id": "r_" + r[0], "type": "raid", "name": r[1], "group": "레이드 보스", "hint": r[2], "stage": -1, "kind": r[0]})
	return out


static func state(id: String) -> int:    # 0 못 만남, 1 만남, 2 물리침
	return int(Save.get_value(id, 0, SECTION))


static func found() -> int:
	var n := 0
	for e in entries():
		if state(String(e.id)) > 0:
			n += 1
	return n


static func total() -> int:
	return entries().size()


static func reward_of(type: String) -> int:
	return int(Remote.num("codex_coin_" + type))


## 판이 끝났어요: seen = {id: 1|2}. 새로 열린 칸 이름 목록과 받은 똥전을 돌려줘요. (레이드는 레이드 보스 칸만 올려요)
static func record_run(seen: Dictionary, raid: bool) -> Dictionary:
	var out := {"names": [], "coins": 0}
	if not on() or seen.is_empty():
		return out
	var cfg := Save._load()
	var coins := 0
	for e in entries():
		var id := String(e.id)
		if not seen.has(id) or (raid and e.type != "raid"):
			continue
		var cur := int(cfg.get_value(SECTION, id, 0))
		var nv := maxi(cur, int(seen[id]))
		if cur == 0:
			out.names.append(String(e.name))
			coins += reward_of(String(e.type))
		if nv != cur:
			cfg.set_value(SECTION, id, nv)
	if coins > 0:
		cfg.set_value("survivor", "coins", int(cfg.get_value("survivor", "coins", 0)) + coins)
	Save._store(cfg)
	out.coins = coins
	return out
