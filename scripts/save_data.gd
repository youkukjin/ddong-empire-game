extends RefCounted
## 기기에 남는 기록이에요: 장마다 최고 별, 다음 장 열림, 어려움 모드 열림.
## 키 이름: chapterN_best_stars, chapterN_unlocked (1장은 처음부터 열려 있어요),
## last_chapter (이어하기로 갈 장), [session] 중간 저장 (앱을 껐다 켜도 남아요)

const NickPick := preload("res://scripts/nick_pick.gd")

static var path := "user://save.cfg"


## 저장 파일을 매번 다시 읽으면 강화창처럼 값을 수백 번 읽는 화면이 느려져서(렉),
## 읽은 것을 기억해 두고 파일이 바뀐 것이 보일 때만 다시 읽어요. (2026-12-14)
static var _cache: ConfigFile = null
static var _cache_path := ""
static var _cache_mtime := -1


static func _load() -> ConfigFile:
	var mt := int(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else 0
	if _cache == null or _cache_path != path or _cache_mtime != mt:
		var cfg := ConfigFile.new()
		cfg.load(path)  # 파일이 없으면 빈 상태로 시작해요
		_cache = cfg
		_cache_path = path
		_cache_mtime = mt
	return _cache


static func get_value(key: String, default_value: Variant, section := "progress") -> Variant:
	var cfg := _load()
	if default_value == null and not cfg.has_section_key(section, key):
		return null    # ConfigFile은 기본값이 null이면 "기본값 없음" 오류를 찍어요 (옷 칸처럼 없으면 null로 묻는 곳이 많아 로그가 넘쳤어요)
	return cfg.get_value(section, key, default_value)


static func set_value(key: String, value: Variant, section := "progress") -> void:
	var cfg := _load()
	cfg.set_value(section, key, value)
	_store(cfg)


## 저장할 때마다 저장 시각을 같이 적고, 클라우드 저장에 "바뀌었어요"라고 알려요.
## 시각은 기기 두 대의 저장 중 어느 쪽이 최신인지 비교할 때 써요 (scripts/cloud_save.gd).
static var on_saved := Callable()


static func _store(cfg: ConfigFile) -> void:
	cfg.set_value("meta", "saved_at", int(Time.get_unix_time_from_system()))
	cfg.save(path)
	_cache = cfg
	_cache_path = path
	_cache_mtime = int(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else 0
	if on_saved.is_valid():
		on_saved.call()


## 이 기기 저장의 저장 시각 (초). 시각이 없던 예전 저장은 파일이 바뀐 시각을 써요. 저장이 없으면 0.
static func saved_at() -> int:
	if not FileAccess.file_exists(path):
		return 0
	var t := int(_load().get_value("meta", "saved_at", 0))
	if t <= 0:
		t = int(FileAccess.get_modified_time(path))
	return t


## 클라우드에서 받은 저장 글의 저장 시각. 읽을 수 없으면 -1.
static func saved_at_of_text(text: String) -> int:
	var cfg := ConfigFile.new()
	if text.is_empty() or cfg.parse(text) != OK:
		return -1
	return int(cfg.get_value("meta", "saved_at", 0))


## 클라우드에 올릴 저장 글 (save.cfg 통째로)
static func export_text() -> String:
	if not FileAccess.file_exists(path):
		return ""
	return _load().encode_to_text()


## 실제로 놀아서 생긴 기록이 있는지 (이야기 진행, 서바이버 똥전·기록). 새로 깐 폰이면 false.
static func has_any_progress() -> bool:
	return has_progress() or survivor_coins() > 0 or survivor_best() > 0.0


## 놀이 기록(이야기 진행, 서바이버 캐릭터·스킬·똥전·옷장 등)이 하나라도 있는지.
## 새로 깐 폰은 설정(sound)·선물(gift)·meta 만 있을 수 있어서, 이것만 보고 "새 폰"인지 판단해요.
static func has_game_progress() -> bool:
	var cfg := _load()
	for section in ["progress", "survivor"]:
		if cfg.has_section(section) and not cfg.get_section_keys(section).is_empty():
			return true
	return false


## 저장이 얼마나 "키워졌는지" 점수 (기기에서 처음 클라우드와 맞출 때 더 키운 쪽을 고르려고 써요).
## 강화·캐릭터 Lv·해금·무대·이야기 진행을 크게 치고, 똥전은 조금만 쳐요 (선물 똥전만 있는 새 폰이 이기지 않게).
static func progress_score_of(cfg: ConfigFile) -> int:
	var score := 0
	for section in ["progress", "survivor"]:
		if not cfg.has_section(section):
			continue
		for key in cfg.get_section_keys(section):
			var v: Variant = cfg.get_value(section, key)
			if key == "coins":
				score += int(v) / 1000
			elif key in ["hero", "stage", "best_time", "last_chapter", "hard"]:
				continue
			elif v is bool:
				score += 10 if v else 0
			elif v is int:
				score += clampi(v, 0, 1000) * 10
	return score


static func progress_score() -> int:
	return progress_score_of(_load())


## 클라우드 글의 점수. 읽을 수 없으면 -1.
static func progress_score_of_text(text: String) -> int:
	var cfg := ConfigFile.new()
	if text.is_empty() or cfg.parse(text) != OK:
		return -1
	return progress_score_of(cfg)


## 이 기기에서 클라우드와 한 번이라도 맞춰 봤는지 (처음 맞출 때는 새 폰의 빈 저장이 클라우드를 덮지 않게 해요)
static func cloud_synced() -> bool:
	return bool(get_value("cloud_synced", false, "meta"))


static func set_cloud_synced() -> void:
	var cfg := _load()
	cfg.set_value("meta", "cloud_synced", true)
	cfg.save(path)    # 저장 시각은 그대로 둬요 (놀이 기록이 바뀐 게 아니라서)


## meta 칸에 표시만 남겨요 (저장 시각은 그대로: 놀이 기록이 바뀐 게 아니라서 클라우드 비교에 안 끼어요)
static func set_meta_flag(key: String, value: Variant) -> void:
	var cfg := _load()
	cfg.set_value("meta", key, value)
	cfg.save(path)


## 클라우드 저장으로 이 기기 저장을 통째로 바꿔요. 글이 깨졌으면 아무것도 안 하고 false.
static func import_text(text: String) -> bool:
	var cfg := ConfigFile.new()
	if text.is_empty() or cfg.parse(text) != OK:
		return false
	# 받은 저장에 없는 진행(해금 깃발·산 옷·열린 무대)은 이 기기 것을 지켜요: 다른 기기의 옛 저장이 덮어써도 안 사라지게 (2026-12-18)
	var old := _load()
	if old.has_section("survivor"):
		for k in old.get_section_keys("survivor"):
			var key := String(k)
			var mine: Variant = old.get_value("survivor", k)
			var theirs: Variant = cfg.get_value("survivor", k, null)
			if key == "eq_split_v1":
				continue
			var keep_true := key.begins_with("eq_own_") or key.begins_with("eq_dup_") or key in ["normal_all_clear", "hard_all_clear"]
			if keep_true and mine is bool and bool(mine) and not (theirs is bool and bool(theirs)):
				cfg.set_value("survivor", k, true)
			elif key in ["stages_open", "hard_stages_open", "hell_stages_open"] and mine is int and (theirs == null or int(theirs) < int(mine)):
				cfg.set_value("survivor", k, mine)
	_cache = null
	return cfg.save(path) == OK


static func hard_unlocked() -> bool:
	return bool(get_value("hard_unlocked", false))


static func is_unlocked(n: int) -> bool:
	return n == 1 or bool(get_value("chapter%d_unlocked" % n, false))


static func best_stars(n: int) -> int:
	return int(get_value("chapter%d_best_stars" % n, 0))


## 1장 결과를 저장하고, 이번에 새로 열린 것을 알려줘요.
static func record_chapter1_win(stars: int, hard: bool) -> Dictionary:
	var key := "chapter1_hard_best_stars" if hard else "chapter1_best_stars"
	var best := int(get_value(key, 0))
	var result := {
		"new_best": stars > best,
		"chapter2_new": not bool(get_value("chapter2_unlocked", false)),
		"hard_new": false,
	}
	if stars > best:
		set_value(key, stars)
	set_value("chapter2_unlocked", true)
	if stars >= 3 and not hard_unlocked():
		set_value("hard_unlocked", true)
		result["hard_new"] = true
	return result


## 2장부터: 장 결과를 저장하고, 다음 장이 이번에 처음 열렸는지 알려줘요.
static func record_chapter_win(n: int, stars: int) -> Dictionary:
	var best := best_stars(n)
	var next_key := "chapter%d_unlocked" % (n + 1)
	var result := {
		"new_best": stars > best,
		"next_new": not bool(get_value(next_key, false)),
	}
	if stars > best:
		set_value("chapter%d_best_stars" % n, stars)
	set_value(next_key, true)
	# 스토리를 끝까지(8장) 깨면 서바이버에 돌 똥이 공짜로 열려요 (2026-11-28 사용자: "다 깨면 캐릭터 하나 해금",
	# "똥 왕자는 너무 쉬워져서 안 돼" → 똥 왕자는 똥전으로만)
	if n >= 8 and not bool(get_value("hero_rock", false, "survivor")):
		set_value("hero_rock", true, "survivor")
		result["hero_new"] = true
	return result


## 이어하기: 마지막으로 하던 장 (없으면 0)
static func last_chapter() -> int:
	return int(get_value("last_chapter", 0))


static func set_last_chapter(n: int) -> void:
	if n != last_chapter():
		set_value("last_chapter", n)


## 이어할 기록이 있는지 (한 번이라도 장을 시작했거나 2장이 열렸으면)
static func has_progress() -> bool:
	return last_chapter() > 0 or is_unlocked(2)


## 이어하기로 갈 장: 열린 장 중 가장 뒤 장 (지금까지 간 곳)
static func continue_chapter(count: int) -> int:
	for i in range(count, 0, -1):
		if is_unlocked(i):
			return i
	return 1


# ------------------------------------------------------------------ 서바이버 (제안)

static func survivor_coins() -> int:
	return int(get_value("coins", 0, "survivor"))


# ------------------------------------------------------------------ 혼자 하는 레이드 (제안)
## 하루 도전 횟수는 보스마다 기기의 오늘 날짜로 세요 (날짜가 바뀌면 0). 보스마다 하루 첫 도전(raid_free)은 무료, 나머지는 광고를 보고 시작해요.

## 횟수는 보스마다 따로 세요 (2026-12-06 주인님 "보스마다로"). 돌연변이는 옛 저장 키(date·tries)를 그대로 써서 옛 기록이 안 깨져요.
static func _raid_key(kind: String, base: String) -> String:
	return base if kind == "mutant" else base + "_" + kind


static func raid_tries_today(kind := "mutant") -> int:
	if String(get_value(_raid_key(kind, "date"), "", "raid")) != Time.get_date_string_from_system():
		return 0
	return int(get_value(_raid_key(kind, "tries"), 0, "raid"))


## 무한의 탑 저장 ([tower]): 하루 도전 횟수·최고 층·체크포인트(다음 도전 시작 층)
static func tower_tries_today() -> int:
	if String(get_value("date", "", "tower")) != Time.get_date_string_from_system():
		return 0
	return int(get_value("tries", 0, "tower"))


static func tower_best() -> int:
	return int(get_value("best", 0, "tower"))    # 지금까지 깬 가장 높은 층


static func tower_start_floor() -> int:
	return maxi(int(get_value("start", 1, "tower")), 1)


## 체크포인트에서 저장한 스킬 세트 (같은 영웅으로 그 층에서 시작할 때만 써요)
static func tower_snapshot() -> Dictionary:
	var v: Variant = get_value("snap", {}, "tower")
	return v if v is Dictionary else {}


static func tower_set_snapshot(snap: Dictionary) -> void:
	if not snap.is_empty():
		set_value("snap", snap, "tower")


static func tower_begin() -> void:
	var n := tower_tries_today() + 1
	var cfg := _load()
	cfg.set_value("tower", "date", Time.get_date_string_from_system())
	cfg.set_value("tower", "tries", n)
	_store(cfg)


## 한 도전이 끝났어요: cleared = 이번에 깬 층 수 위치(마지막으로 깬 층), checkpoint = 새 시작 층(없으면 0)
static func tower_end(last_cleared: int, checkpoint: int) -> void:
	if last_cleared > tower_best():
		set_value("best", last_cleared, "tower")
	if checkpoint > tower_start_floor():
		set_value("start", checkpoint, "tower")


static func raid_clears() -> int:
	return int(get_value("clears", 0, "raid"))


## 보스 체력을 가장 많이 깎은 비율 (0~1)
static func raid_best(kind := "mutant") -> float:
	return float(get_value("best" if kind == "mutant" else "best_" + kind, 0.0, "raid"))


## 도전 시작: 오늘 횟수를 하나 올려요.
static func raid_begin(kind := "mutant") -> void:
	var n := raid_tries_today(kind) + 1
	var cfg := _load()
	cfg.set_value("raid", _raid_key(kind, "date"), Time.get_date_string_from_system())
	cfg.set_value("raid", _raid_key(kind, "tries"), n)
	_store(cfg)


## 도전이 끝났어요: 이긴 횟수와 깎은 비율 기록을 남겨요 (보상 룬은 화면이 줘요).
static func raid_end(win: bool, dealt: float, kind := "mutant") -> void:
	if win:
		set_value("clears", raid_clears() + 1, "raid")
	if dealt > raid_best(kind):
		set_value("best" if kind == "mutant" else "best_" + kind, dealt, "raid")


static func survivor_best() -> float:
	return float(get_value("best_time", 0.0, "survivor"))


## 판이 끝나면 똥전을 더하고 가장 오래 버틴 시간을 남겨요. 새 기록이면 true.
static func record_survivor(coins: int, survived: float, cleared: bool) -> bool:
	set_value("coins", survivor_coins() + coins, "survivor")
	if cleared:
		set_value("clears", int(get_value("clears", 0, "survivor")) + 1, "survivor")
	if survived > survivor_best():
		set_value("best_time", survived, "survivor")
		return true
	return false


## 서바이버 무대: 고른 무대와 열린 무대 수 (처음엔 1곳)
static func survivor_stage() -> int:
	return int(get_value("stage", 0, "survivor"))


static func set_survivor_stage(i: int) -> void:
	set_value("stage", i, "survivor")


static func survivor_stages_open() -> int:
	return int(get_value("stages_open", 1, "survivor"))


## 이 무대에서 대마왕을 물리쳤으면 다음 무대를 열어요. 새로 열렸으면 true.
static func clear_survivor_stage(i: int, count: int) -> bool:
	if i + 1 >= count:    # 마지막(10번) 무대를 깼어요 → 어려움 난이도가 열려요 (예전엔 저장하지 않았어요)
		set_value("normal_all_clear", true, "survivor")
		return false
	if i + 2 > survivor_stages_open():
		set_value("stages_open", i + 2, "survivor")
		return true
	return false


## 어려움 난이도에서 열린 무대 수 (어려움 1장은 처음부터 열려 있고, 어려움에서 N번을 깨야 N+1번이 열려요, 2026-12-06 주인님).
## 예전에 어려움을 이미 깬 기록(무대별 순위표)이 있으면 그 무대 다음까지는 열린 것으로 쳐요.
static func hard_stages_open() -> int:
	var n := int(get_value("hard_stages_open", 1, "survivor"))
	var best: Dictionary = get_value("board", {}, "survivor")
	for k in best:
		var e: Dictionary = best[k]
		if bool(e.get("hard", false)) and bool(e.get("cleared", false)):
			n = maxi(n, int(e.get("stage", 0)) + 2)
	return mini(n, 10)


## 어려움에서 이 무대를 깼을 때 다음 무대를 열어요. 새로 열렸으면 true. (count = 전체 무대 수)
static func clear_hard_stage(i: int, count: int) -> bool:
	if i + 1 >= count:    # 어려움 10번 무대를 깼어요 → 지옥 난이도가 열려요 (2026-12-13)
		set_value("hard_all_clear", true, "survivor")
	var open := mini(hard_stages_open(), count)
	if i + 2 > open and i + 1 < count:
		set_value("hard_stages_open", i + 2, "survivor")
		return true
	return false


## 일반 난이도 전 무대(1~10번)를 클리어했는지 → 어려움 난이도 열림
static func survivor_hard_open() -> bool:
	if bool(get_value("normal_all_clear", false, "survivor")):
		return true
	# 깃발이 저장에서 빠졌어도 (옛 저장·클라우드 덮어쓰기) 다른 기록으로 알아봐요 (2026-12-18)
	if bool(get_value("hard_all_clear", false, "survivor")) or int(get_value("hard_stages_open", 1, "survivor")) > 1:
		return true
	var best: Dictionary = get_value("board", {}, "survivor")
	for k in best:
		var e: Dictionary = best[k]
		if bool(e.get("hard", false)) or (bool(e.get("cleared", false)) and int(e.get("stage", 0)) >= 9):
			return true
	var cfg := _load()
	if cfg.has_section("survivor"):
		for key in cfg.get_section_keys("survivor"):
			if String(key).begins_with("eq_own_hat_h_") or String(key).begins_with("eq_own_hat_x_"):
				if bool(cfg.get_value("survivor", key)):
					return true
	return false


## 지금 고른 난이도가 어려움인지 (잠겨 있으면 항상 일반)
static func survivor_hard() -> bool:
	return survivor_hard_open() and bool(get_value("hard", false, "survivor")) and preload("res://scripts/remote_config.gd").on("hard_mode")


static func set_survivor_hard(on: bool) -> void:
	set_value("hard", on and survivor_hard_open(), "survivor")
	set_value("hell", false, "survivor")    # 일반·어려움을 고르면 지옥은 꺼요


## 지옥 난이도 (2026-12-13 주인님, [제안]): 어려움 10번 무대를 깨면 열려요. 일반 > 어려움 > 지옥
static func survivor_hell_open() -> bool:
	if bool(get_value("hard_all_clear", false, "survivor")):
		return true
	var best: Dictionary = get_value("board", {}, "survivor")    # 예전에 어려움 10번을 깬 기록이 있으면 열려요
	for k in best:
		var e: Dictionary = best[k]
		if bool(e.get("hard", false)) and not bool(e.get("hell", false)) and bool(e.get("cleared", false)) and int(e.get("stage", 0)) >= 9:
			return true
	return false


## 지금 고른 난이도가 지옥인지 (어려움도 같이 켜져 있어야 해요)
static func survivor_hell() -> bool:
	return survivor_hard() and survivor_hell_open() and bool(get_value("hell", false, "survivor")) and preload("res://scripts/remote_config.gd").on("hell_mode")


static func set_survivor_hell(on: bool) -> void:
	if on and survivor_hell_open():
		set_value("hard", true, "survivor")
		set_value("hell", true, "survivor")
	else:
		set_value("hell", false, "survivor")


## 지옥에서 열린 무대 수 (지옥 1장은 처음부터, N번을 깨야 N+1번)
static func hell_stages_open() -> int:
	var n := int(get_value("hell_stages_open", 1, "survivor"))
	var best: Dictionary = get_value("board", {}, "survivor")
	for k in best:
		var e: Dictionary = best[k]
		if bool(e.get("hell", false)) and bool(e.get("cleared", false)):
			n = maxi(n, int(e.get("stage", 0)) + 2)
	return mini(n, 10)


static func clear_hell_stage(i: int, count: int) -> bool:
	var open := mini(hell_stages_open(), count)
	if i + 2 > open and i + 1 < count:
		set_value("hell_stages_open", i + 2, "survivor")
		return true
	return false


## 지금 고른 난이도의 열린 무대 수
static func diff_stages_open() -> int:
	if survivor_hell():
		return hell_stages_open()
	return hard_stages_open() if survivor_hard() else survivor_stages_open()


## 내 이름(닉네임)과 나라 (순위표에 보여요). 이름은 정해진 낱말로만 만들어요 (scripts/nick_pick.gd)
static func nickname() -> String:
	var n := String(get_value("nickname", "", "profile"))
	if not NickPick.is_valid(n):    # 옛 자유 입력 이름은 새 이름으로 바꿔요
		n = NickPick.roll()
		set_value("nickname", n, "profile")
	return n


static func set_nickname(n: String) -> void:
	set_value("nickname", n if NickPick.is_valid(n) else NickPick.roll(), "profile")


static func country() -> String:
	return String(get_value("country", "KR", "profile"))


static func set_country(c: String) -> void:
	set_value("country", c, "profile")


## 서바이버 캐릭터: 고른 캐릭터와 해금한 캐릭터 (처음엔 꼬마 똥)
static func survivor_hero() -> String:
	return String(get_value("hero", "kid", "survivor"))


static func set_survivor_hero(id: String) -> void:
	set_value("hero", id, "survivor")


static func hero_unlocked(id: String, cost: int) -> bool:
	return cost <= 0 or bool(get_value("hero_" + id, false, "survivor"))


## 똥전이 충분하면 빼고 캐릭터를 열어요. 열었으면 true.
static func unlock_hero(id: String, cost: int) -> bool:
	if hero_unlocked(id, cost):
		return true
	if survivor_coins() < cost:
		return false
	set_value("coins", survivor_coins() - cost, "survivor")
	set_value("hero_" + id, true, "survivor")
	return true


## 캐릭터 Lv (1부터). 캐릭터마다 따로 올라요.
static func hero_level(hid: String) -> int:
	return maxi(1, int(get_value("hero_lv_" + hid, 1, "survivor")))


## 스킬 강화 Lv (캐릭터마다, 스킬마다 따로)
static func skill_level(hid: String, sid: String) -> int:
	return int(get_value("sk_%s_%s" % [hid, sid], 0, "survivor"))


static func level_up_skill(hid: String, sid: String, cost: int) -> bool:
	if survivor_coins() < cost:
		return false
	set_value("coins", survivor_coins() - cost, "survivor")
	set_value("sk_%s_%s" % [hid, sid], skill_level(hid, sid) + 1, "survivor")
	return true


## 똥전이 충분하면 빼고 Lv을 하나 올려요. 올렸으면 true.
static func level_up_hero(hid: String, cost: int) -> bool:
	if survivor_coins() < cost:
		return false
	set_value("coins", survivor_coins() - cost, "survivor")
	set_value("hero_lv_" + hid, hero_level(hid) + 1, "survivor")
	return true


## 초월 (2026-12-13): 스킬 Lv50 다음 ★1~5, 캐릭터 Lv100 다음 ★1~3
static func skill_star(hid: String, sid: String) -> int:
	return int(get_value("star_%s_%s" % [hid, sid], 0, "survivor"))


static func star_up_skill(hid: String, sid: String, cost: int) -> bool:
	if survivor_coins() < cost:
		return false
	set_value("coins", survivor_coins() - cost, "survivor")
	set_value("star_%s_%s" % [hid, sid], skill_star(hid, sid) + 1, "survivor")
	return true


static func hero_star(hid: String) -> int:
	return int(get_value("hstar_" + hid, 0, "survivor"))


static func star_up_hero(hid: String, cost: int) -> bool:
	if survivor_coins() < cost:
		return false
	set_value("coins", survivor_coins() - cost, "survivor")
	set_value("hstar_" + hid, hero_star(hid) + 1, "survivor")
	return true


## 대장간이 빠졌으니 거기에 쓴 똥전을 한 번 돌려줘요. 돌려준 똥전 수.
static func refund_forge(costs: Dictionary) -> int:
	var back := 0
	for id in costs:
		var lv := forge_level(id)
		for i in lv:
			back += int(costs[id]) * (i + 1)
		if lv > 0:
			set_value("forge_" + id, 0, "survivor")
	if back > 0:
		set_value("coins", survivor_coins() + back, "survivor")
	return back


## 똥 대장간: 똥전으로 산 영구 강화 단계 (0부터)
static func forge_level(id: String) -> int:
	return int(get_value("forge_" + id, 0, "survivor"))


## 똥전이 충분하면 빼고 한 단계 올려요. 샀으면 true.
static func buy_forge(id: String, cost: int) -> bool:
	if survivor_coins() < cost:
		return false
	set_value("coins", survivor_coins() - cost, "survivor")
	set_value("forge_" + id, forge_level(id) + 1, "survivor")
	return true


## 똥 옷장 장비: 샀는지, 칸마다 무엇을 끼웠는지
static func equip_owned(id: String) -> bool:
	return bool(get_value("eq_own_" + id, false, "survivor"))


## 옷을 얻었어요 (보스 드랍). 이미 있으면 false
static func grant_equip(id: String) -> bool:
	if equip_owned(id):
		return false
	set_value("eq_own_" + id, true, "survivor")
	return true


## 전설 옷을 또 얻은 횟수 (2026-12-15 오빠 "옷도 전설 똑같이": 전설 룬처럼 같은 전설 옷을 또 얻으면 레벨업)
static func equip_dup(id: String) -> int:
	return int(get_value("eq_dup_" + id, 0, "survivor"))


static func add_equip_dup(id: String, max_dup: int) -> bool:
	if equip_dup(id) >= max_dup:
		return false
	set_value("eq_dup_" + id, equip_dup(id) + 1, "survivor")
	return true


## 옷 강화 단계 (0부터, 2026-12-06 주인님 "옷도 강화 가능하게"). 옛 저장엔 없으니 0.
static func equip_level(id: String) -> int:
	return int(get_value("eq_lv_" + id, 0, "survivor"))


## 똥전이 충분하고 옷이 있으면 빼고 한 단계 올려요. 올렸으면 true.
static func buy_equip_up(id: String, cost: int) -> bool:
	if not equip_owned(id) or survivor_coins() < cost:
		return false
	set_value("coins", survivor_coins() - cost, "survivor")
	set_value("eq_lv_" + id, equip_level(id) + 1, "survivor")
	return true


## 2026-12-04 "각 캐릭마다 옷장 다르게": 없어진 공용 장비는 산 값 그대로 똥전으로 돌려주고 벗겨요. 한 번만.
## retired: [{id, cost}] 목록. 돌려준 똥전 수를 돌려줘요.
static func migrate_equip_split(retired: Array) -> int:
	if bool(get_value("eq_split_v1", false, "survivor")):
		return 0
	var refund := 0
	for r in retired:
		var id := String(r.id)
		if equip_owned(id):
			refund += int(r.cost)
			set_value("eq_own_" + id, false, "survivor")
	var cfg := _load()
	if cfg.has_section("survivor"):
		for k in cfg.get_section_keys("survivor"):
			if String(k).begins_with("eq_") and not String(k).begins_with("eq_own_") and String(k) != "eq_split_v1":
				var v = cfg.get_value("survivor", k)
				for r in retired:
					if v is String and String(v) == String(r.id):
						set_value(k, "", "survivor")
	if refund > 0:
		set_value("coins", survivor_coins() + refund, "survivor")
	set_value("eq_split_v1", true, "survivor")
	return refund


## 캐릭터마다 따로 끼워요 (2026-11-29 사용자: "똥옷장도 캐릭마다 따로"). hid가 없으면 예전처럼 하나.
## 따로 끼운 적이 없으면 예전에 끼우던 것을 그대로 보여 줘요.
static func equipped(slot: String, hid := "") -> String:
	if hid != "":
		var v = get_value("eq_%s_%s" % [hid, slot], null, "survivor")
		if v != null:
			return String(v)
	return String(get_value("eq_" + slot, "", "survivor"))


static func set_equipped(slot: String, id: String, hid := "") -> void:
	if hid != "":
		set_value("eq_%s_%s" % [hid, slot], id, "survivor")
	else:
		set_value("eq_" + slot, id, "survivor")


## 버틴 시간 순위표 (위에서부터 오래 버틴 순, 10개까지). 각 칸: {time, level, kills, cleared, date}
static func survivor_ranks() -> Array:
	sync_board_season()
	return get_value("ranks", [], "survivor")


## 순위표에 넣고 몇 위인지 돌려줘요 (1부터, 10위 밖이면 0)
static func add_survivor_rank(entry: Dictionary) -> int:
	var ranks: Array = survivor_ranks()
	ranks.append(entry)
	ranks.sort_custom(func(a, b): return float(a.time) > float(b.time))
	var place := ranks.find(entry) + 1
	if ranks.size() > 10:
		ranks.resize(10)
	set_value("ranks", ranks, "survivor")
	_add_board(entry)
	return place if place <= 10 else 0


## 무대별 순위표: 같은 무대·같은 캐릭터는 가장 오래 버틴 기록 하나만 (2026-11-29 사용자 요청)
static func _add_board(entry: Dictionary) -> bool:
	sync_board_season()
	if not entry.has("hero"):
		return false
	var best: Dictionary = get_value("board", {}, "survivor")
	var key := "%s%d|%s" % [("x" if entry.get("hell", false) else "h") if entry.get("hard", false) else "", int(entry.get("stage", 0)), String(entry.hero)]
	if best.has(key) and float(best[key].time) >= float(entry.time):
		return false
	best[key] = entry
	set_value("board", best, "survivor")
	return true


## 순위표 시즌 (2026-12-06 주인님: 오픈 때 순위표 초기화). 원격 설정 leaderboard_season 이 저장된 시즌보다 크면
## 이 기기의 무대별 기록·최근 기록만 비워요 (똥전·강화 등은 그대로). 시즌이 내려가도 되돌리지 않아요.
static func sync_board_season() -> bool:
	var want := int(preload("res://scripts/remote_config.gd").num("leaderboard_season"))
	var cfg := _load()
	var have := int(cfg.get_value("survivor", "board_season", 1))
	if want <= have:
		return false
	cfg.set_value("survivor", "board_season", want)
	cfg.set_value("survivor", "board", {})
	cfg.set_value("survivor", "ranks", [])
	_store(cfg)
	return true


## 한 무대의 순위 (오래 버틴 순, 캐릭터마다 한 줄)
static func survivor_board(stage: int, hard := false, hell := false) -> Array:
	sync_board_season()
	var best: Dictionary = get_value("board", {}, "survivor")
	var out: Array = []
	for k in best:
		if int(best[k].get("stage", 0)) == stage and bool(best[k].get("hard", false)) == hard and bool(best[k].get("hell", false)) == (hard and hell):
			out.append(best[k])
	out.sort_custom(func(a, b): return float(a.time) > float(b.time))
	return out


## 이번 판이 무대 순위에서 몇 위인지 (이 캐릭터 최고 기록일 때만, 아니면 0)
static func board_place(entry: Dictionary) -> int:
	var board := survivor_board(int(entry.get("stage", 0)), bool(entry.get("hard", false)), bool(entry.get("hell", false)))
	for i in board.size():
		var e: Dictionary = board[i]
		if String(e.get("hero", "")) == String(entry.get("hero", "")) and is_equal_approx(float(e.time), float(entry.time)):
			return i + 1
	return 0


# ------------------------------------------------------------------ 테스터 감사 선물 (2026-11-30 사용자: "다음 업데이트에서 테스터전용 똥전 보상 지급하자")
## 게임은 누가 플레이 비공개 테스트에 들어 있는지 알 수 없어요. 그래서 "이 버전 전에 이미 기록이 있던 기기"에
## 한 번만 줘요. 새로 깐 기기는 기록 파일이 없으니 받지 않고, 받았다는 표시(tester_gift_given)를 남겨 다시 안 줘요.
const TESTER_GIFT_COINS := 10000    # 2026-11-30 사용자: "금액 만원" (만 개)


## 앱을 켤 때 맨 먼저(다른 저장보다 앞서) 불러요. 이번에 선물을 줬으면 준 똥전 수, 아니면 0.
static func grant_tester_gift() -> int:
	if not preload("res://scripts/remote_config.gd").on("tester_gift"):
		return 0    # 원격 설정으로 꺼 두면 주지 않아요 (받았다는 표시도 안 남겨서, 다시 켜면 받아요)
	# 파일이 있는지만 보면 안 돼요: 새로 깐 폰도 켜자마자 구글 로그인 횟수(meta) 등으로 파일이 생겨요.
	# 그러면 새 폰이 선물을 받고, 그 똥전 때문에 "기록 있는 최신 폰"으로 보여 클라우드 기록을 덮었어요 (2026-12-01).
	var had_save := has_game_progress()
	var cfg := _load()
	if bool(cfg.get_value("gift", "tester_gift_given", false)):
		return 0
	var give := TESTER_GIFT_COINS if had_save else 0
	cfg.set_value("survivor", "coins", int(cfg.get_value("survivor", "coins", 0)) + give)
	cfg.set_value("gift", "tester_gift_given", true)
	_store(cfg)
	return give
