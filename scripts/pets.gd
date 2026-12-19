extends RefCounted
## 펫 (2026-12-19 오빠 "펫 뽑기·펫 바꾸기" 아드님 아이디어 [제안]): 8종, 뽑기로 모으고 하나를 영웅 옆에 데리고 다녀요.
## 끼운 펫의 능력치가 판 시작부터 더해져요. 똥전으로 뽑거나, 광고를 보면 하루 한 번 공짜. 확률은 뽑기 창에 공개해요.
## 중복이 나오면 그 펫 Lv +1 (최고 Lv 5, 효과 최대 2배), 최고 Lv 에서 또 나오면 똥전을 조금 돌려줘요.
## 저장: save.cfg [pets] lv_<id> (0 = 없음) / equipped / ad_date / ad_n
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const SECTION := "pets"
const GRADES := ["일반", "희귀", "영웅", "전설"]
const GRADE_COLORS := [Color(0.62, 0.62, 0.66), Color(0.32, 0.58, 1.0), Color(0.7, 0.4, 0.95), Color(1.0, 0.74, 0.15)]
const MAX_LV := 5
## 등급 가중치 (합 100). 등급을 먼저 고르고 그 안에서 펫을 고르게 뽑아요
const GRADE_W := [55.0, 30.0, 12.0, 3.0]
## 키는 몸 색 효과(Skins)와 같아요: regen·speed·armor·xp·luck·dmg·cool·hp·crit·area·coin
const LIST := [
	{"id": "fly", "grade": 0, "name": "꼬마 변기", "fx": {"speed": 0.04}, "desc": "날개 달고 붕붕 빨라져요"},
	{"id": "snail", "grade": 0, "name": "뚜껑 변기", "fx": {"armor": 0.04}, "desc": "뚜껑을 꼭 닫아 막아 줘요"},
	{"id": "worm", "grade": 0, "name": "물방울 변기", "fx": {"regen": 0.3}, "desc": "맑은 물로 몸을 낫게 해 줘요"},
	{"id": "bee", "grade": 1, "name": "꿀 변기", "fx": {"dmg": 0.05}, "desc": "꿀벌 줄무늬로 같이 싸워요"},
	{"id": "chick", "grade": 1, "name": "보물 변기", "fx": {"coin": 0.08}, "desc": "똥전을 반짝반짝 모아 와요"},
	{"id": "mole", "grade": 1, "name": "똑똑 변기", "fx": {"xp": 0.08}, "desc": "안경 쓰고 구슬을 잘 찾아요"},
	{"id": "dragon", "grade": 2, "name": "용 변기", "fx": {"dmg": 0.06, "area": 0.06}, "desc": "작지만 불을 뿜는 용 변기예요"},
	{"id": "phoenix", "grade": 3, "name": "황금 불꽃 변기", "fx": {"dmg": 0.08, "crit": 0.06, "regen": 0.3}, "desc": "불꽃 날개로 되살아나는 전설의 변기"},
]
const FX_NAMES := {"regen": "체력 회복", "speed": "이동 속도", "armor": "방어력", "xp": "경험치", "luck": "행운", "dmg": "공격력", "cool": "쿨타임 단축", "hp": "최대 체력", "crit": "치명타", "area": "공격 범위", "coin": "똥전 획득"}


static func on() -> bool:
	return Remote.on("pets")


static func get_pet(id: String) -> Dictionary:
	for p in LIST:
		if p.id == id:
			return p
	return {}


static func level(id: String) -> int:
	return clampi(int(Save.get_value("lv_" + id, 0, SECTION)), 0, MAX_LV)


static func owned(id: String) -> bool:
	return level(id) > 0


static func owned_count() -> int:
	var n := 0
	for p in LIST:
		if owned(String(p.id)):
			n += 1
	return n


## 끼운 펫 id ("" = 없음)
static func equipped() -> String:
	if not on():
		return ""
	var id := String(Save.get_value("equipped", "", SECTION))
	return id if owned(id) else ""


## 눌렀을 때: 이미 끼운 펫이면 벗고, 다른 펫이면 바꿔 끼워요
static func toggle(id: String) -> void:
	if not owned(id):
		return
	Save.set_value("equipped", "" if equipped() == id else id, SECTION)


## Lv 에 따른 효과 배수 (Lv1 = 1.0, Lv5 = 2.0)
static func lv_mult(lv: int) -> float:
	return 1.0 + 0.25 * float(maxi(lv, 1) - 1)


## 끼운 펫의 효과 (Lv 배수 x 원격 pet_fx_mult). 없으면 빈 사전
static func fx(id := "") -> Dictionary:
	var out := {}
	var pid := equipped() if id == "" else id
	var p := get_pet(pid)
	if p.is_empty() or not owned(pid):
		return out
	var m := lv_mult(level(pid)) * Remote.num("pet_fx_mult")
	for k in p.fx:
		out[k] = float(p.fx[k]) * m
	return out


static func fx_text(pet: Dictionary, lv := 1) -> String:
	var parts: Array = []
	var m := lv_mult(lv) * Remote.num("pet_fx_mult")
	for k in pet.fx:
		var v := float(pet.fx[k]) * m
		var s := ""
		if String(k) == "regen":
			s = "%s +%s/초" % [FX_NAMES[k], String.num(snappedf(v, 0.01), 2).trim_suffix("0")]
		else:
			s = "%s +%s%%" % [FX_NAMES[k], String.num(snappedf(v * 100.0, 0.1), 1).trim_suffix(".0")]
		parts.append(s)
	return ", ".join(parts)


# ------------------------------------------------------------------ 뽑기

static func cost() -> int:
	return int(Remote.num("pet_cost"))


## 등급 확률 줄 (확률 창). 등급 확률 뒤에 펫마다 확률(등급 확률 / 그 등급 펫 수)을 보여요
static func odds_lines() -> Array:
	var out: Array = []
	var tot := 0.0
	for w in GRADE_W:
		tot += float(w)
	for g in 4:
		var names: Array = []
		for p in LIST:
			if int(p.grade) == g:
				names.append(String(p.name))
		if names.is_empty():
			continue
		var pct := float(GRADE_W[g]) / tot * 100.0
		var each := String.num(snappedf(pct / names.size(), 0.1), 1).trim_suffix(".0")
		var parts: Array = []
		for n in names:
			parts.append("%s %s%%" % [n, each])
		out.append("%s %d%%: %s" % [GRADES[g], roundi(pct), ", ".join(parts)])
	return out


## 하루 광고 뽑기 (오늘 쓴 횟수)
static func ad_used_today() -> int:
	if String(Save.get_value("ad_date", "", SECTION)) != Time.get_date_string_from_system():
		return 0
	return int(Save.get_value("ad_n", 0, SECTION))


static func ad_left() -> int:
	return maxi(int(Remote.num("pet_ad_daily")) - ad_used_today(), 0)


static func mark_ad_used() -> void:
	Save.set_value("ad_date", Time.get_date_string_from_system(), SECTION)
	Save.set_value("ad_n", ad_used_today() + 1, SECTION)


## 한 번 뽑기 (결과만 정해요, 저장은 grant). rng 를 받아서 확인할 수 있어요
static func roll(rng: RandomNumberGenerator) -> String:
	var tot := 0.0
	for w in GRADE_W:
		tot += float(w)
	var r := rng.randf() * tot
	var g := 0
	for i in 4:
		r -= float(GRADE_W[i])
		if r <= 0.0:
			g = i
			break
	var pool: Array = []
	for p in LIST:
		if int(p.grade) == g:
			pool.append(String(p.id))
	return String(pool[rng.randi() % pool.size()])


## 얻기: {id, new, lv, refund}. 새 펫이면 Lv1(하나도 안 끼웠으면 바로 끼움), 가진 펫이면 Lv+1, 최고 Lv 면 똥전 환급
static func grant(id: String) -> Dictionary:
	var res := {"id": id, "new": false, "lv": 0, "refund": 0}
	if get_pet(id).is_empty():
		return res
	var lv := level(id)
	if lv <= 0:
		Save.set_value("lv_" + id, 1, SECTION)
		res.new = true
		res.lv = 1
		if equipped() == "":
			Save.set_value("equipped", id, SECTION)
	elif lv < MAX_LV:
		Save.set_value("lv_" + id, lv + 1, SECTION)
		res.lv = lv + 1
	else:
		res.lv = lv
		res.refund = int(Remote.num("pet_max_refund"))
		Save.set_value("coins", Save.survivor_coins() + int(res.refund), "survivor")
	return res


## 똥전으로 뽑기. 똥전이 모자라면 빈 사전
static func pull_paid(rng: RandomNumberGenerator) -> Dictionary:
	var c := cost()
	if Save.survivor_coins() < c:
		return {}
	Save.set_value("coins", Save.survivor_coins() - c, "survivor")
	return grant(roll(rng))


## 광고를 다 본 뒤 뽑기 (하루 횟수 안에서만)
static func pull_ad(rng: RandomNumberGenerator) -> Dictionary:
	if ad_left() <= 0:
		return {}
	mark_ad_used()
	return grant(roll(rng))
