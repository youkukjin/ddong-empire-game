extends RefCounted
## 똥 모양 스킨 (2026-12-13 수집 6/6 [제안]): 영웅 몸 색 12가지 + 장식 모양 6가지.
## 능력치는 없는 꾸미기만이에요. 돈으로 사지 않고, 보스를 물리치면 가끔 나와요(확률은 수집 화면에 공개).
## 몸 색(color)은 영웅마다 하나, 장식(deco)도 영웅마다 하나 골라요. 스킨은 계정 전체에서 공유해서 어느 영웅에게나 입혀요.
## 금똥왕(똥 왕자)은 몸이 달라 이번엔 빼요. 저장: save.cfg [skins] own_<id> / col_<영웅> / deco_<영웅>
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const I18n := preload("res://scripts/i18n.gd")
const SECTION := "skins"
const GRADES := ["일반", "희귀", "영웅", "전설"]
const GRADE_COLORS := [Color(0.62, 0.62, 0.66), Color(0.32, 0.58, 1.0), Color(0.7, 0.4, 0.95), Color(1.0, 0.74, 0.15)]
const NO_SKIN := ["prince"]

## kind: color(몸 색 col, cols 가 있으면 세 겹을 각각 다른 색으로) / deco(장식 모양 shape)
const LIST := [
	{"id": "c_pink", "kind": "color", "grade": 0, "fx": {"regen": 0.25}, "name": "딸기 우유 똥", "col": Color(0.95, 0.55, 0.65)},
	{"id": "c_blue", "kind": "color", "grade": 0, "fx": {"speed": 0.03}, "name": "블루베리 똥", "col": Color(0.45, 0.55, 0.9)},
	{"id": "c_green", "kind": "color", "grade": 0, "fx": {"armor": 0.03}, "name": "말차 똥", "col": Color(0.55, 0.78, 0.4)},
	{"id": "c_yellow", "kind": "color", "grade": 0, "fx": {"xp": 0.05}, "name": "레몬 똥", "col": Color(0.95, 0.85, 0.35)},
	{"id": "c_purple", "kind": "color", "grade": 1, "fx": {"luck": 0.06}, "name": "포도 똥", "col": Color(0.65, 0.4, 0.8)},
	{"id": "c_orange", "kind": "color", "grade": 1, "fx": {"dmg": 0.03}, "name": "오렌지 똥", "col": Color(0.98, 0.6, 0.2)},
	{"id": "c_mint", "kind": "color", "grade": 1, "fx": {"cool": 0.03}, "name": "민트 초코 똥", "col": Color(0.5, 0.88, 0.78)},
	{"id": "c_white", "kind": "color", "grade": 2, "fx": {"hp": 3.0}, "name": "마시멜로 똥", "col": Color(0.97, 0.95, 0.95)},
	{"id": "c_black", "kind": "color", "grade": 2, "fx": {"crit": 0.03}, "name": "흑임자 똥", "col": Color(0.2, 0.18, 0.22)},
	{"id": "c_silver", "kind": "color", "grade": 2, "fx": {"area": 0.05}, "name": "은빛 똥", "col": Color(0.78, 0.82, 0.9)},
	{"id": "c_gold", "kind": "color", "grade": 3, "fx": {"coin": 0.06}, "name": "황금 똥", "col": Color(1.0, 0.8, 0.2)},
	{"id": "c_sunset", "kind": "color", "grade": 3, "fx": {"dmg": 0.03, "speed": 0.03}, "name": "노을 똥", "col": Color(0.98, 0.55, 0.4), "cols": [Color(0.5, 0.35, 0.75), Color(0.95, 0.45, 0.5), Color(1.0, 0.75, 0.3)]},
	## 황당 규칙 도장 보상 전용(보스 드랍에는 안 나와요: stamp true) [제안]
	{"id": "c_rainbow", "kind": "color", "grade": 2, "stamp": true, "fx": {"luck": 0.05, "xp": 0.03}, "name": "무지개 똥", "col": Color(0.9, 0.5, 0.7), "cols": [Color(0.4, 0.6, 0.95), Color(0.5, 0.85, 0.5), Color(1.0, 0.8, 0.3)]},
	{"id": "c_clown", "kind": "color", "grade": 3, "stamp": true, "fx": {"dmg": 0.03, "coin": 0.04}, "name": "광대 똥", "col": Color(0.95, 0.35, 0.4), "cols": [Color(0.95, 0.3, 0.35), Color(1.0, 0.95, 0.9), Color(0.3, 0.55, 0.95)]},
	{"id": "d_stars", "kind": "deco", "grade": 0, "name": "별가루 장식", "shape": "stars"},
	{"id": "d_heart", "kind": "deco", "grade": 0, "name": "하트 장식", "shape": "hearts"},
	{"id": "d_flower", "kind": "deco", "grade": 1, "name": "꽃핀 장식", "shape": "flower"},
	{"id": "d_ribbon", "kind": "deco", "grade": 1, "name": "리본 장식", "shape": "ribbon"},
	{"id": "d_halo", "kind": "deco", "grade": 2, "name": "천사 고리", "shape": "halo"},
	{"id": "d_wings", "kind": "deco", "grade": 3, "name": "아기 날개", "shape": "wings"},
]


## 몸 색 효과 (2026-12-15 오빠 "똥색에도 효과를 주자" [제안]): 끼면 그 영웅의 판 시작부터 작게 더해져요. 장식은 꾸미기만.
## 키: regen 초당 회복 / speed 이동 속도 / armor 방어 / xp 경험치 / luck 행운 / dmg 공격력 / cool 쿨타임 감소 / hp 체력(기본의 %) / crit 치명타 / area 범위 / coin 똥전 획득
const FX_NAMES := {"regen": "체력 회복", "speed": "이동 속도", "armor": "방어력", "xp": "경험치", "luck": "행운", "dmg": "공격력", "cool": "쿨타임 단축", "hp": "최대 체력", "crit": "치명타", "area": "공격 범위", "coin": "똥전 획득"}


static func on() -> bool:
	return Remote.on("skins")


static func get_skin(id: String) -> Dictionary:
	for s in LIST:
		if s.id == id:
			return s
	return {}


static func owned(id: String) -> bool:
	return bool(Save.get_value("own_" + id, false, SECTION))


static func owned_count() -> int:
	var n := 0
	for s in LIST:
		if owned(String(s.id)):
			n += 1
	return n


static func supports(hid: String) -> bool:
	return not NO_SKIN.has(hid)


## 이 영웅이 끼운 스킨 id ("" = 없음). kind = "color" | "deco"
static func equipped(hid: String, kind: String) -> String:
	if not on() or not supports(hid):
		return ""
	var id := String(Save.get_value("%s_%s" % ["col" if kind == "color" else "deco", hid], "", SECTION))
	return id if id != "" and owned(id) else ""


## 눌렀을 때: 이미 끼운 것이면 벗고, 아니면 같은 종류를 바꿔 끼워요
static func toggle(hid: String, id: String) -> void:
	var s := get_skin(id)
	if s.is_empty() or not owned(id) or not supports(hid):
		return
	var k := String(s.kind)
	var key := "%s_%s" % ["col" if k == "color" else "deco", hid]
	Save.set_value(key, "" if equipped(hid, k) == id else id, SECTION)


## 스킨 몸 색 (없으면 투명) / 세 겹 색 목록(없으면 빈 배열)
static func body_color(hid: String) -> Color:
	var s := get_skin(equipped(hid, "color"))
	return Color(0, 0, 0, 0) if s.is_empty() else s.col


static func body_cols(hid: String) -> Array:
	var s := get_skin(equipped(hid, "color"))
	return [] if s.is_empty() else s.get("cols", [])


static func deco_shape(hid: String) -> String:
	var s := get_skin(equipped(hid, "deco"))
	return "" if s.is_empty() else String(s.shape)


## 얻기: 판 끝에 모아 둔 id 를 저장하고 이름 목록을 돌려줘요
static func grant(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		if not owned(String(id)) and not get_skin(String(id)).is_empty():
			Save.set_value("own_" + String(id), true, SECTION)
			out.append(String(get_skin(String(id)).name))
	return out


## 보스 처치 때 나오는 등급 가중치 (mid = 중간 보스, final = 마지막 보스, high = 무대 6번부터 마지막 보스)
static func grade_weights(src: String) -> Array:
	match src:
		"mid":
			return [80.0, 20.0, 0.0, 0.0]
		"final":
			return [0.0, 55.0, 45.0, 0.0]
	return [0.0, 35.0, 50.0, 15.0]


static func drop_chance(src: String) -> float:
	return Remote.num("skin_p_mid") if src == "mid" else Remote.num("skin_p_final")


## 아직 못 가진 스킨 중에서 뽑아요. rng 를 받아서 확인할 수 있게 해 뒀어요. 못 뽑으면 "".
static func roll(src: String, have: Array, rng: RandomNumberGenerator) -> String:
	if rng.randf() >= drop_chance(src):
		return ""
	var w := grade_weights(src)
	var order: Array = []
	var pool_w := w.duplicate()
	for i in 4:    # 가중치로 등급을 하나 고르고, 그 등급이 다 찼으면 다음 등급으로
		var total := 0.0
		for g in 4:
			if not order.has(g):
				total += float(pool_w[g])
		if total <= 0.0:
			break
		var r := rng.randf() * total
		for g in 4:
			if order.has(g):
				continue
			r -= float(pool_w[g])
			if r <= 0.0:
				order.append(g)
				break
	for g in order:
		var cand: Array = []
		for s in LIST:
			if int(s.grade) == g and not have.has(String(s.id)) and not bool(s.get("stamp", false)):
				cand.append(String(s.id))
		if not cand.is_empty():
			return String(cand[rng.randi() % cand.size()])
	return ""


## 수집 화면에 공개할 확률 글
static func odds_lines() -> Array:
	var out: Array = []
	for src in ["mid", "final", "high"]:
		var w := grade_weights(src)
		var tot := 0.0
		for x in w:
			tot += float(x)
		var parts: Array = []
		for g in 4:
			if float(w[g]) > 0.0:
				parts.append("%s %d%%" % [GRADES[g], roundi(float(w[g]) / tot * 100.0)])
		var name := "중간 보스" if src == "mid" else ("마지막 보스" if src == "final" else "6무대부터 마지막 보스")
		var p := drop_chance("mid" if src == "mid" else "final")
		out.append("%s: 나올 확률 %d%% → %s" % [name, roundi(p * 100.0), " · ".join(parts)])
	return out


## 이 영웅이 끼운 몸 색의 효과 (원격 skin_fx_mult 곱함). 없으면 빈 사전
static func color_fx(hid: String) -> Dictionary:
	var out := {}
	var sk := get_skin(equipped(hid, "color"))
	if sk.is_empty():
		return out
	var m := Remote.num("skin_fx_mult")
	for k in sk.get("fx", {}):
		out[k] = float(sk.fx[k]) * m
	return out


## 효과 글 한 줄 ("이동 속도 +3%") — 스킨 하나 기준
static func fx_text(sk: Dictionary) -> String:
	var parts: Array = []
	var m := Remote.num("skin_fx_mult")
	for k in sk.get("fx", {}):
		var v := float(sk.fx[k]) * m
		var val := ""
		match String(k):
			"regen":
				val = "+%s" % String.num(snappedf(v, 0.01), 2).trim_suffix("0").trim_suffix(".0")
			"hp":
				val = "+%s%%" % String.num(snappedf(v, 0.1), 1).trim_suffix(".0")
			_:
				val = "+%s%%" % String.num(snappedf(v * 100.0, 0.1), 1).trim_suffix(".0")
		parts.append("%s %s" % [I18n.t(String(FX_NAMES.get(k, k))), val])
	return ", ".join(parts)
