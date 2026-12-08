extends RefCounted
## 세계 순위표 (구글 Play 게임즈 순위표, [제안] 2026-12-02 주인님 "순위경쟁에 다른 사람 데이터가 필요해").
## 서바이버 무대마다 순위표 하나. 점수 = 버틴 시간(밀리초). 이름은 구글 Play 게임즈 이름을 써요
## (구글이 걸러 주는 이름이라 직접 닉네임 욕설 거르기가 필요 없어요). 영웅과 나라는 점수 이름표(tag)에 "영웅|나라"로 실어요.
## 플러그인(DdongPgs)이 없는 컴퓨터·웹, 로그인 안 됨, 순위표 ID 없음이면 모두 조용히 아무것도 안 해요.

const CloudConfig := preload("res://scripts/cloud_config.gd")
const CloudSaveScript := preload("res://scripts/cloud_save.gd")
const TOP_COUNT := 20
## 시험에서 가짜 순위표 ID를 끼우는 자리 (tests/leaderboard_test.gd)
static var ids_override: Array = []


## 마지막으로 점수를 올린 결과 (순위표 화면 아래 진단 줄에 보여요)
static var last_submit := ""
static var _submitted_once := false

## 마지막으로 받은 세계 순위 글 (순위표 ID → json). 순위표를 다시 열면 이걸 먼저 보여 줘요.
static var cache: Dictionary = {}


static func plugin() -> Object:
	return CloudSaveScript._find_plugin()


static func _season() -> int:
	return int(preload("res://scripts/remote_config.gd").num("leaderboard_season"))


## 어려움 시험용 가짜 ID
static var ids_override_hard: Array = []


static func board_id(stage: int, hard := false) -> String:
	var ids: Array
	if hard:
		ids = ids_override_hard if not ids_override_hard.is_empty() else CloudConfig.ids_for_season(_season(), true)
	else:
		ids = ids_override if not ids_override.is_empty() else CloudConfig.ids_for_season(_season())
	return String(ids[stage]) if stage >= 0 and stage < ids.size() else ""


## 이 무대의 세계 순위표를 쓸 수 있는지 (플러그인 있음 + 순위표 ID 있음)
static func available(stage: int, hard := false) -> bool:
	return plugin() != null and board_id(stage, hard) != ""


## 구글 점수 이름표는 "URI에 안전한 글자"(영문·숫자 - . _ ~)만 되고 64자까지예요 (2026-12-02 '|' 때문에 올리기가 거부됐어요).
## 그래서 "영웅.나라" 로 쓰고, 영웅·나라 코드에서 안전하지 않은 글자는 지워요.
static func _safe(s: String) -> String:
	var out := ""
	for ch in s:
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			out += ch
	return out


static func make_tag(hero: String, country: String) -> String:
	return ("%s.%s" % [_safe(hero), _safe(country)]).left(64)


static func parse_tag(tag: String) -> Dictionary:
	var parts := tag.split(".")
	return {"hero": parts[0] if parts.size() > 0 else "", "country": parts[1] if parts.size() > 1 else ""}


## 한 판이 끝나면 불러요. 더 좋은 점수일 때만 구글에 남아요 (순위표가 알아서 가장 좋은 점수를 지켜요).
static func submit(stage: int, time_sec: float, hero: String, country: String, hard := false) -> void:
	if not available(stage, hard) or time_sec <= 0.0:
		return    # 어려움 순위표 ID가 없으면 이 기기 기록만 남아요
	last_submit = "올리는 중"
	plugin().submit_score(board_id(stage, hard), int(time_sec * 1000.0), make_tag(hero, country))


## 이 기기에 있는 무대별 최고 기록을 순위표에 한 번 더 올려요 (순위표가 생기기 전에 한 판들은 안 올라갔어요).
## 순위표는 가장 좋은 점수만 남기니까 여러 번 불러도 괜찮아요. 순위표 화면을 열 때마다 불러요.
static func submit_local_bests(board_of: Callable) -> int:
	var n := 0
	for hard in [false, true]:
		for stage in CloudConfig.BOARD_IDS.size():
			var rows: Array = board_of.call(stage, hard)
			if rows.is_empty() or not available(stage, hard):
				continue
			var best: Dictionary = rows[0]    # 오래 버틴 순으로 정렬되어 있어요
			submit(stage, float(best.time), String(best.get("hero", "")), String(best.get("country", "KR")), hard)
			n += 1
	return n


static func load_board(stage: int, hard := false) -> void:
	if available(stage, hard):
		plugin().load_board(board_id(stage, hard), TOP_COUNT)


## 처음 화면에서 미리 받아 둬요 (순위표를 열 때 바로 뜨게). 받은 글은 cache에 쌓여요.
static var _prefetch_hooked := false


static func prefetch(stage: int, hard := false) -> void:
	if not available(stage, hard):
		return
	var pl := plugin()
	if not _prefetch_hooked and pl.has_signal("board_loaded"):
		_prefetch_hooked = true
		pl.connect("board_loaded", func(id: String, json: String) -> void:
			if not parse(json).top.is_empty():
				cache[id] = json)
	load_board(stage, hard)


## 플러그인이 준 글(json)을 화면에서 쓰기 좋게 바꿔요.
## 돌려줘요: {top: [{rank, name, time, hero, country, mine}], me: {rank, name, time, hero, country} 또는 {}}
static func parse(json: String) -> Dictionary:
	var data: Variant = JSON.parse_string(json)
	var out := {"top": [], "me": {}}
	if not (data is Dictionary):
		return out
	var me: Dictionary = _entry(data.me) if data.get("me") is Dictionary else {}
	for e in data.get("top", []):
		if not (e is Dictionary):
			continue
		var row := _entry(e)
		row["mine"] = not me.is_empty() and int(row.rank) == int(me.rank)
		out.top.append(row)
	out.me = me
	return out


static func _entry(e: Dictionary) -> Dictionary:
	var t := parse_tag(String(e.get("tag", "")))
	return {"rank": int(e.get("rank", 0)), "name": String(e.get("name", "")),
		"time": float(e.get("score", 0)) / 1000.0, "hero": t.hero, "country": t.country}
