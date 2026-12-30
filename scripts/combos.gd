extends RefCounted
## 합체 필살기 (2026-12-29 오빠 "둘 다": 오늘의 황당 규칙 + 합체 필살기, 조합 16가지·수치는 모두 [제안]).
## 한 판에서 영웅의 스킬 2개를 모두 가지면 둘이 합쳐져 화면을 뒤덮는 웃긴 필살기가 나와요.
## 가진 순간 한 번 바로 터지고, 그 뒤로 combo_cd 초마다 다시 나와요. 처음 보면 도감(수집 화면)에 남아요.
## kind: blast(밀쳐 날리기) / pull(빨아들였다 쾅) / freeze(꽁꽁) / rain(하늘에서 와르르)
## shape: 그림(3D) 조각 모양 ball / spike / box / drop. col 은 그림 색.
## 켜고 끄기 switches.combos, 간격 combo_cd, 세기 combo_dmg (원격 설정).
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const SECTION := "combo"

const LIST := [
	{"id": "kid_cannon", "hero": "kid", "a": "marbles", "b": "slingshot", "name": "구슬 대포 뻥!", "kind": "blast", "shape": "ball", "col": Color(1.0, 0.55, 0.75), "tip": "구슬을 새총에 끼워서 와르르!"},
	{"id": "kid_candywave", "hero": "kid", "a": "squirt", "b": "candy", "name": "달콤 물난리!", "kind": "rain", "shape": "drop", "col": Color(0.5, 0.85, 1.0), "tip": "사탕 물이 하늘에서 쏴아!"},
	{"id": "runny_plunge", "hero": "runny", "a": "flush", "b": "plunger", "name": "대왕 뚫어뻥 소용돌이!", "kind": "pull", "shape": "ball", "col": Color(0.55, 0.38, 0.15), "tip": "변기 물이 뚫어뻥을 타고 쏴아!"},
	{"id": "runny_fountain", "hero": "runny", "a": "spray", "b": "geyser", "name": "물똥 대분수쇼!", "kind": "blast", "shape": "drop", "col": Color(0.75, 0.55, 0.2), "tip": "분수가 사방에서 철퍽!"},
	{"id": "gassy_typhoon", "hero": "gassy", "a": "stink", "b": "twister", "name": "방귀 슈퍼 태풍!", "kind": "pull", "shape": "ball", "col": Color(0.72, 0.88, 0.4), "tip": "회오리가 방귀를 몽땅 빨아들여요!"},
	{"id": "gassy_balloon", "hero": "gassy", "a": "gasball", "b": "bombard", "name": "방귀 열기구 폭격!", "kind": "rain", "shape": "ball", "col": Color(0.85, 0.95, 0.5), "tip": "풍선이 하늘에서 뻥뻥뻥!"},
	{"id": "icy_zero", "hero": "icy", "a": "frost", "b": "blizzard", "name": "절대 영도 꽁꽁!", "kind": "freeze", "shape": "spike", "col": Color(0.7, 0.92, 1.0), "tip": "눈보라가 얼음 파동을 타고!"},
	{"id": "icy_avalanche", "hero": "icy", "a": "snowball", "b": "icicle", "name": "눈사태 고드름 쾅!", "kind": "rain", "shape": "spike", "col": Color(0.85, 0.95, 1.0), "tip": "눈덩이와 고드름이 와르르!"},
	{"id": "rock_landslide", "hero": "rock", "a": "boulder", "b": "quake", "name": "산사태 대지진!", "kind": "blast", "shape": "box", "col": Color(0.62, 0.55, 0.5), "tip": "땅이 흔들리고 바위가 데굴데굴!"},
	{"id": "rock_meteor", "hero": "rock", "a": "stomp", "b": "meteor", "name": "쿵쾅 운석 파티!", "kind": "rain", "shape": "ball", "col": Color(1.0, 0.5, 0.2), "tip": "발을 구르면 운석이 와르르!"},
	{"id": "prince_thunder", "hero": "prince", "a": "sword", "b": "lightning", "name": "천둥 대검 폭풍!", "kind": "blast", "shape": "spike", "col": Color(1.0, 0.9, 0.3), "tip": "검에 번개가 번쩍!"},
	{"id": "prince_rainbow", "hero": "prince", "a": "beam", "b": "bomb", "name": "무지개 대폭탄!", "kind": "rain", "shape": "ball", "col": Color(0.85, 0.5, 1.0), "tip": "광선이 폭탄을 무지개로 물들여요!"},
	{"id": "gun_getgeun", "hero": "ddonggun", "a": "barbell", "b": "pushup", "name": "득근 쿵쿵 대폭발!", "kind": "blast", "shape": "box", "col": Color(0.95, 0.4, 0.3), "tip": "아령을 들고 팔굽혀 쿵!"},
	{"id": "gun_flyarmy", "hero": "ddonggun", "a": "dungfly", "b": "tackle", "name": "똥파리 대군 돌진!", "kind": "pull", "shape": "ball", "col": Color(0.4, 0.35, 0.25), "tip": "파리 떼를 몰고 어깨 쿵!"},
	{"id": "yeon_blackhole", "hero": "ddongyeon", "a": "ufo", "b": "gravity", "name": "UFO 블랙홀 납치!", "kind": "pull", "shape": "ball", "col": Color(0.55, 0.4, 0.95), "tip": "UFO가 블랙홀로 싹 빨아가요!"},
	{"id": "yeon_galaxy", "hero": "ddongyeon", "a": "saber", "b": "stardust", "name": "은하수 광선검!", "kind": "blast", "shape": "spike", "col": Color(1.0, 0.55, 0.85), "tip": "별가루가 광선검에 묻어 반짝!"},
]


static func on() -> bool:
	return Remote.on("combos")


static func info(id: String) -> Dictionary:
	for c in LIST:
		if c.id == id:
			return c
	return {}


static func for_hero(hid: String) -> Array:
	var out: Array = []
	for c in LIST:
		if c.hero == hid:
			out.append(c)
	return out


## 이 스킬과 짝이 되는 합체 (영웅 기준). 없으면 빈 사전
static func partner_of(hid: String, weapon: String) -> Dictionary:
	for c in for_hero(hid):
		if c.a == weapon or c.b == weapon:
			return c
	return {}


static func other(c: Dictionary, weapon: String) -> String:
	return String(c.b) if c.a == weapon else String(c.a)


static func seen(id: String) -> bool:
	return bool(Save.get_value("seen_" + id, false, SECTION))


static func mark_seen(id: String) -> bool:
	if seen(id):
		return false
	Save.set_value("seen_" + id, true, SECTION)
	return true


static func seen_count() -> int:
	var n := 0
	for c in LIST:
		if seen(String(c.id)):
			n += 1
	return n
