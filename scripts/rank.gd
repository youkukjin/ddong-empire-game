extends RefCounted
## 서버 순위표 (2026-12-11 주인님: "순위표도 서버에 넣어서 닉네임으로 나오게, 시즌으로 해서 ~%는 똥전").
## 구글 Apps Script 순위표 서버(tools/rank-server/Code.gs, 무료)가 구글 시트에 기록을 모아요.
##  - 일주일이 한 시즌 (한국 시간 매주 월요일 0시). 시즌이 끝나면 20개 순위표 중 가장 좋은 상위 %로 똥전 보상을 한 번 받아요.
##  - 주소는 원격 설정 rank_url, 스위치 switches.rank_server. 주소가 비면 구글 Play 게임즈 순위표(leaderboard.gd)를 써요.
##  - 서버로는 무작위 기기 번호, 닉네임, 영웅, 나라, 시간만 보내요. 점수에는 서명을 달고, 서버가 이상한 값은 버려요.
##  - 못 올렸으면 무대마다 가장 좋은 기록 하나를 모아 두었다가 다음에 다시 올려요.

const Save := preload("res://scripts/save_data.gd")
const NickPick := preload("res://scripts/nick_pick.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Coupon := preload("res://scripts/coupon.gd")
const Daily := preload("res://scripts/daily_missions.gd")

const SALT := "ddong-rank-v1"    # 서버(Code.gs)와 같아야 해요. 앱 안에 들어 있어서 완벽한 보안은 아니에요(간단한 막이)
const SECTION := "rank"
const TIMEOUT := 12.0
const MIN_MS := 5000
const TOWER_STAGE := 10    # 무한의 탑 순위표 번호 (무대 0~9 다음). 점수는 깬 층수(밀리초 자리에 층수를 넣어요)
const TIERS := ["top1", "top10", "top30", "top50", "join"]
const TIER_NAMES := {"top1": "상위 1%", "top10": "상위 10%", "top30": "상위 30%", "top50": "상위 50%", "join": "참여"}

static var url_override := ""
static var busy := false
static var _after: Array = []    # 올리기가 끝나면 부를 것들 (순위표가 방금 올린 기록을 포함해 받으려고)


static func url() -> String:
	return url_override if url_override != "" else Remote.rank_url()


static func enabled() -> bool:
	return Remote.on("rank_server") and url() != ""


static func epoch() -> int:
	return int(Remote.num("rank_epoch"))


static func make_sig(dev: String, stage: int, hard: int, ms: int) -> String:
	return ("%s|%s|%d|%d|%d" % [SALT, dev, stage, hard, ms]).sha256_text().left(16)


static func _base() -> String:
	var u := url()
	return u + ("&" if "?" in u else "?")


static func _call(tree: SceneTree, query: String, done: Callable) -> void:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	tree.root.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		var data: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
		done.call(data if data is Dictionary and bool(data.get("ok", false)) else {}))
	if http.request(_base() + query + "&ep=%d" % epoch()) != OK:
		http.queue_free()
		done.call({})


## 이번 주(한국 시간, 월요일 시작) 번호 = 월요일 날짜의 날 수. 모아 둔 기록이 지난 주 것이면 새 시즌에 올리지 않으려고 써요.
static func _ym() -> String:
	var days := int(floor((Time.get_unix_time_from_system() + 9 * 3600) / 86400.0))
	return str(days - (days + 3) % 7)    # 1970-01-01 은 목요일


static func _key(stage: int, diff: int) -> String:
	return "%d|%d" % [stage, diff]


## 한 판이 끝나면 불러요. 서버에 올리고, 실패하면 모아 둬요.
static func submit(tree: SceneTree, stage: int, time_sec: float, hero: String, country: String, diff_in: Variant = 0) -> void:
	var diff := int(diff_in)    # 예전 호출(true/false)도 받아요
	if not enabled() or int(time_sec * 1000.0) < MIN_MS:
		return
	var pend: Dictionary = Save.get_value("pending", {}, SECTION)
	var k := _key(stage, diff)
	var ms := int(time_sec * 1000.0)
	if not pend.has(k) or int(pend[k].ms) < ms or String(pend[k].ym) != _ym():
		pend[k] = {"ms": ms, "hero": hero, "country": country, "ym": _ym()}
		Save.set_value("pending", pend, SECTION)
	flush(tree)


## 무한의 탑이 끝나면 불러요: 최고로 깬 층을 서버 순위표(탑)에 올려요 [제안: 2026-12-14 "무한의 탑도 순위표에, 시즌 똥전"]
static func submit_tower(tree: SceneTree, floors: int, hero: String, country: String) -> void:
	if not enabled() or floors < 1:
		return
	var pend: Dictionary = Save.get_value("pending", {}, SECTION)
	var k := _key(TOWER_STAGE, 0)
	if not pend.has(k) or int(pend[k].ms) < floors or String(pend[k].ym) != _ym():
		pend[k] = {"ms": floors, "hero": hero, "country": country, "ym": _ym()}
		Save.set_value("pending", pend, SECTION)
	flush(tree)


## 모아 둔 기록을 하나씩 올려요 (앱을 켤 때, 한 판이 끝날 때)
static func flush(tree: SceneTree) -> void:
	if busy or not enabled():
		return
	var pend: Dictionary = Save.get_value("pending", {}, SECTION)
	for k in pend.keys():
		if String(pend[k].ym) != _ym():
			pend.erase(k)    # 지난 주 기록은 새 시즌에 안 올려요
	Save.set_value("pending", pend, SECTION)
	if pend.is_empty():
		return
	busy = true
	_send_next(tree, pend.keys(), 0)


## 올릴 기록이 있으면 다 올린 뒤(실패해도) done을 불러요. 없으면 바로 불러요.
static func when_synced(tree: SceneTree, done: Callable) -> void:
	if not enabled() or (not busy and Save.get_value("pending", {}, SECTION).is_empty()):
		done.call()
		return
	_after.append(done)
	flush(tree)


static func _finish() -> void:
	busy = false
	var cbs := _after
	_after = []
	for c in cbs:
		c.call()


static func _send_next(tree: SceneTree, keys: Array, i: int) -> void:
	if i >= keys.size():
		_finish()
		return
	var k: String = keys[i]
	var pend: Dictionary = Save.get_value("pending", {}, SECTION)
	if not pend.has(k):
		_send_next(tree, keys, i + 1)
		return
	var e: Dictionary = pend[k]
	var parts := k.split("|")
	var stage := int(parts[0])
	var hard := int(parts[1])
	var dev := Coupon.device_id()
	var q := "action=submit&dev=%s&stage=%d&hard=%d&ms=%d&nick=%s&hero=%s&country=%s&sig=%s" % [dev, stage, hard, int(e.ms),
		Save.nickname().uri_encode(), String(e.hero).uri_encode(), String(e.country).uri_encode(), make_sig(dev, stage, hard, int(e.ms))]
	_call(tree, q, func(r: Dictionary) -> void:
		if r.is_empty():
			_finish()    # 실패: 그대로 두고 다음에 다시
			return
		var p2: Dictionary = Save.get_value("pending", {}, SECTION)
		if p2.has(k) and int(p2[k].ms) == int(e.ms):
			p2.erase(k)
			Save.set_value("pending", p2, SECTION)
		_send_next(tree, keys, i + 1))


## 마지막으로 받은 순위표 (메모리 + 기기 저장). 창을 열 때 바로 보여 주고 뒤에서 새로 받아요.
const CACHE_PATH := "user://rank_cache.json"
static var cache := {}
static var _cache_loaded := false


static func _ckey(stage: int, diff: int) -> String:
	return "%d_%d_%d" % [epoch(), stage, diff]


static func cached(stage: int, diff: int) -> Dictionary:
	if not _cache_loaded:
		_cache_loaded = true
		if FileAccess.file_exists(CACHE_PATH):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CACHE_PATH))
			if d is Dictionary:
				cache = d
	var r: Variant = cache.get(_ckey(stage, diff))
	return r if r is Dictionary else {}


static func _store(stage: int, diff: int, r: Dictionary) -> void:
	cached(stage, diff)
	cache[_ckey(stage, diff)] = r
	var f := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(cache))


## 순위표 받기. done(결과): {} (실패) 또는 {season, days_left, total, top:[...], me}
static func load_board(tree: SceneTree, stage: int, diff: int, done: Callable) -> void:
	_call(tree, "action=top&stage=%d&hard=%d&dev=%s" % [stage, diff, Coupon.device_id()], func(r: Dictionary) -> void:
		if not r.is_empty():
			_store(stage, diff, r)
		done.call(r))


## 게임을 켤 때 모든 무대(일반 → 어려움 → 지옥) 순위표를 하나씩 미리 받아 두기
static func prefetch(tree: SceneTree, count := 10) -> void:
	if enabled():
		_prefetch_next(tree, 0, count)


static func _prefetch_next(tree: SceneTree, i: int, count: int) -> void:
	if i >= count * 3 or not tree:
		if i == count * 3 and tree:
			load_board(tree, TOWER_STAGE, 0, func(_r: Dictionary) -> void: pass)    # 무한의 탑 순위표도 미리
		return
	load_board(tree, i % count, i / count, func(r: Dictionary) -> void:
		if r.is_empty() and i > 0:
			return    # 서버가 안 되면 그만 받아요
		_prefetch_next(tree, i + 1, count))


## 서버 대답을 순위표 화면이 쓰는 모양으로: {top:[{rank,name,time,hero,country,mine}], me:{} }
static func parse(r: Dictionary) -> Dictionary:
	var out := {"top": [], "me": {}}
	var me: Dictionary = _entry(r.me) if r.get("me") is Dictionary else {}
	var seen := {}
	var dropped: Array = []
	for e in r.get("top", []):
		if e is Dictionary:
			var row := _entry(e)
			# 같은 닉네임은 첫 줄(가장 좋은 기록)만, 욕 닉네임은 기본 이름으로
			var nm := String(row.name)
			if not NickPick.is_valid(nm):    # 목록 이름이 아닌 옛 자유 입력 이름은 가려요
				nm = "똥 용사"
				row["name"] = nm
			if nm != "똥 용사" and seen.has(nm.to_lower()):
				dropped.append(int(row.rank))
				continue
			if nm != "똥 용사":
				seen[nm.to_lower()] = true
			row["mine"] = not me.is_empty() and int(row.rank) == int(me.rank)
			row["server_rank"] = int(row.rank)
			out.top.append(row)
	# 빠진 줄이 있어도 등수가 건너뛰지 않게 다시 매겨요 (2026-12-13 "2등은 왜 안 보여")
	for i in out.top.size():
		out.top[i]["rank"] = i + 1
	if not me.is_empty():
		var shift := 0
		for d in dropped:
			if d < int(me.rank):
				shift += 1
		me["rank"] = maxi(int(me.rank) - shift, 1)
	out.me = me
	return out


static func _entry(e: Dictionary) -> Dictionary:
	return {"rank": int(e.get("rank", 0)), "name": String(e.get("name", "")), "time": float(e.get("score", 0)) / 1000.0,
		"hero": String(e.get("hero", "")), "country": String(e.get("country", "")), "floor": int(e.get("score", 0))}


## 이 등급의 보상 똥전 (원격 설정)
static func reward_coins(tier: String) -> int:
	return int(Remote.num("season_reward_" + tier)) if TIERS.has(tier) else 0


## 끝난 시즌 보상이 있는지 서버에 물어보고 똥전을 줘요. done(결과): {season, tier, pct, coins} 또는 {} (보상 없음)
static func claim_reward(tree: SceneTree, done: Callable) -> void:
	if not enabled():
		done.call({})
		return
	_call(tree, "action=reward&dev=%s" % Coupon.device_id(), func(r: Dictionary) -> void:
		if not bool(r.get("found", false)):
			done.call({})
			return
		var season := String(r.get("season", ""))
		var claimed: Array = Save.get_value("claimed", [], SECTION)
		var tier := String(r.get("tier", "join"))
		if claimed.has(season) or not TIERS.has(tier):
			done.call({})
			return
		claimed.append(season)
		Save.set_value("claimed", claimed, SECTION)
		var coins := reward_coins(tier)
		if coins > 0:
			Save.set_value("coins", Save.survivor_coins() + coins, "survivor")
		done.call({"season": season, "tier": tier, "pct": float(r.get("pct", 0)), "coins": coins}))
