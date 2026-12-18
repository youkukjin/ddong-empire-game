extends RefCounted
## 운영 선물 (2026-12-18 주인님 "익명 ID로 운영 선물", 설계 docs/gift-by-id.md).
## 운영자가 운영 웹(?page=gift)에서 이 기기 번호(Coupon.device_id, 무작위·개인 정보 아님) 앞으로 똥전을 넣어 두면,
## 게임이 켜질 때 한 번 받아 적용하고 서버에 '받았어요'라고 알려요.
##  - 같은 선물은 선물 번호(id)로 한 번만: 받은 번호를 gift/done 에 저장해 두고, 알림이 못 가도 다시 안 줘요.
##  - 한 건 상한 MAX_COINS 는 서버(Code.gs Gift)와 같아야 해요.
##  - 서버 주소는 순위표와 같은 운영 서버(rank_url), 스위치 rank_server 가 꺼져 있으면 안 받아요.

const Save := preload("res://scripts/save_data.gd")
const Rank := preload("res://scripts/rank.gd")
const Coupon := preload("res://scripts/coupon.gd")

const SECTION := "gift"
const MAX_COINS := 100000
const KEEP_DONE := 200        # 받은 번호를 이만큼만 기억해요 (오래된 건 서버 기한이 이미 지났어요)
const MIN_GAP := 60.0         # 서버에 묻는 간격(초)

static var _last_ask := -1000.0


static func enabled() -> bool:
	return Rank.enabled()


static func _valid_id(s: String) -> bool:
	if s.length() < 4 or s.length() > 8:
		return false
	for ch in s:
		if not Coupon.ALPHABET.contains(ch):
			return false
	return true


static func done_ids() -> Array:
	return Save.get_value("done", [], SECTION)


## 서버가 준 목록을 적용해요. 이미 받은 번호는 건너뛰어요. 반환: 새로 준 선물 [{id, coins, memo}], skipped 에 이미 받은 번호
static func apply_list(list: Variant, skipped: Array = []) -> Array:
	var applied: Array = []
	if typeof(list) != TYPE_ARRAY:
		return applied
	var done: Array = done_ids().duplicate()
	var seen := 0
	for g in list:
		seen += 1
		if seen > 5 or typeof(g) != TYPE_DICTIONARY:
			continue
		var id := String(g.get("id", ""))
		if not _valid_id(id):
			continue
		if done.has(id):
			skipped.append(id)
			continue
		var coins := clampi(int(g.get("coins", 0)), 0, MAX_COINS)
		if coins <= 0:
			continue
		done.append(id)
		Save.set_value("coins", Save.survivor_coins() + coins, "survivor")
		applied.append({"id": id, "coins": coins, "memo": String(g.get("memo", "")).left(40)})
	while done.size() > KEEP_DONE:
		done.remove_at(0)
	if not applied.is_empty():
		Save.set_value("done", done, SECTION)
	return applied


## 켤 때 서버에 물어보고 적용해요. done(받은 선물 목록) 은 새로 받은 게 있을 때만 불려요.
static func fetch(tree: SceneTree, done: Callable) -> void:
	if not enabled():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_ask < MIN_GAP:
		return
	_last_ask = now
	var dev := Coupon.device_id()
	Rank._call(tree, "action=gifts&dev=%s" % dev, func(r: Dictionary) -> void:
		var skipped: Array = []
		var applied := apply_list(r.get("list", []), skipped)
		for id in skipped:    # 받았는데 알림이 못 갔던 것: 다시 알려 서버 목록에서 지워요
			Rank._call(tree, "action=gift_ack&dev=%s&gid=%s" % [dev, id], func(_x: Dictionary) -> void: pass)
		for g in applied:
			Rank._call(tree, "action=gift_ack&dev=%s&gid=%s" % [dev, g.id], func(_x: Dictionary) -> void: pass)
		if not applied.is_empty():
			done.call(applied))
