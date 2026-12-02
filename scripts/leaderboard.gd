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


static func plugin() -> Object:
	return CloudSaveScript._find_plugin()


static func board_id(stage: int) -> String:
	var ids: Array = ids_override if not ids_override.is_empty() else CloudConfig.BOARD_IDS
	return String(ids[stage]) if stage >= 0 and stage < ids.size() else ""


## 이 무대의 세계 순위표를 쓸 수 있는지 (플러그인 있음 + 순위표 ID 있음)
static func available(stage: int) -> bool:
	return plugin() != null and board_id(stage) != ""


static func make_tag(hero: String, country: String) -> String:
	return ("%s|%s" % [hero, country]).left(64)


static func parse_tag(tag: String) -> Dictionary:
	var parts := tag.split("|")
	return {"hero": parts[0] if parts.size() > 0 else "", "country": parts[1] if parts.size() > 1 else ""}


## 한 판이 끝나면 불러요. 더 좋은 점수일 때만 구글에 남아요 (순위표가 알아서 가장 좋은 점수를 지켜요).
static func submit(stage: int, time_sec: float, hero: String, country: String) -> void:
	if not available(stage) or time_sec <= 0.0:
		return
	plugin().submit_score(board_id(stage), int(time_sec * 1000.0), make_tag(hero, country))


static func load_board(stage: int) -> void:
	if available(stage):
		plugin().load_board(board_id(stage), TOP_COUNT)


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
