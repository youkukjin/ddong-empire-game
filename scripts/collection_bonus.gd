extends RefCounted
## 수집 보유 효과 (2026-12-14 오빠 "수집품들에도 뭔가 효과가 있어야 하지 않겠어?") [제안]
## 도감·배지·스티커·모양을 모을수록 작은 보너스를 받아요. 옷·부적은 이미 능력치가 있어서 빼요.
##  도감 칸당 공격력 / 배지 개당 방어력(받는 피해 감소) / 스티커 개당 똥전 / 모양 개당 경험치, 다 모으면 완성 보너스 한 번 더.
## 수치는 모두 원격 설정 cb_*. 집계 클래스는 순환 참조를 피하려고 필요할 때 load() 해요.
const Remote := preload("res://scripts/remote_config.gd")

## 종류 id, 이름, 효과 이름, 원격 키
const KINDS := [
	["codex", "도감", "공격력", "cb_codex"],
	["badge", "배지", "방어력", "cb_badge"],
	["sticker", "스티커", "똥전 획득", "cb_sticker"],
	["skin", "모양", "경험치", "cb_skin"],
]


static func on() -> bool:
	return Remote.on("collection_bonus")


## [가진 수, 전체 수]
static func counts(kind: String) -> Array:
	match kind:
		"codex":
			var c = load("res://scripts/codex.gd")
			return [c.found(), c.total()] if c.on() else [0, 0]
		"badge":
			var b = load("res://scripts/badges.gd")
			return [b.earned_count(), b.all().size()] if b.on() else [0, 0]
		"sticker":
			var s = load("res://scripts/stickers.gd")
			return [s.found(), s.total()] if s.on() else [0, 0]
		"skin":
			var k = load("res://scripts/skins.gd")
			return [k.owned_count(), k.LIST.size()] if k.on() else [0, 0]
	return [0, 0]


## 그 종류가 주는 보너스 (0.05 = +5%)
static func of(kind: String) -> float:
	if not on():
		return 0.0
	var key := ""
	for k in KINDS:
		if k[0] == kind:
			key = String(k[3])
	if key.is_empty():
		return 0.0
	var c := counts(kind)
	if int(c[1]) <= 0:
		return 0.0
	var v := float(c[0]) * Remote.num(key + "_each")
	if int(c[0]) >= int(c[1]):
		v += Remote.num(key + "_full")
	return v


static func atk_mult() -> float:
	return 1.0 + of("codex")


static func hurt_mult() -> float:
	return 1.0 / (1.0 + of("badge"))


static func coin_mult() -> float:
	return 1.0 + of("sticker")


static func xp_mult() -> float:
	return 1.0 + of("skin")


static func pct_text(v: float) -> String:
	return "+%s%%" % String.num(snappedf(v * 100.0, 0.1), 1).trim_suffix(".0")


## 수집 화면 합계 줄: [{kind, name, effect, got, total, bonus, full}]
static func lines() -> Array:
	var out: Array = []
	for k in KINDS:
		var c := counts(String(k[0]))
		if int(c[1]) <= 0:
			continue
		out.append({"kind": k[0], "name": k[1], "effect": k[2], "got": c[0], "total": c[1], "bonus": of(String(k[0])), "full": int(c[0]) >= int(c[1])})
	return out
