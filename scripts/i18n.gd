extends RefCounted
## 영어·일본어 번역 (영어 2026-12-10, 일본어 2026-12-15). 게임 글은 전부 한국어로 적혀 있고, 영어·일본어일 때만 보여 줄 때 바꿔요.
##  - 번역표: assets/i18n/en.json (한국어 글 → 영어), assets/i18n/ja.json (한국어 글 → 일본어). 지금 말의 표 하나만 불러와요. 자리표시자(%d %s)가 든 글은 틀(템플릿)로 맞춰요.
##  - 라벨·버튼·RichTextLabel 은 Godot 가 알아서 번역해요(scripts/i18n_translation.gd 가 TranslationServer 에 들어가요).
##    그래서 코드는 한국어 그대로 두고, label.text 를 읽어도 한국어 원문이에요.
##  - 직접 그리는 글(draw_string, Label3D, 글자 너비 재기)은 `I18n.t("한국어")` 로 바꿔서 써요.
##  - 표에 없는 글은 짧은 조각(예: "획득: " + 이름)별로 바꿔 보고, 그래도 한국어가 남으면 그대로 보여요
##    (남은 글 찾기: tests/i18n_test.gd).
##  - 말 고르기: 설정 창 단추(한국어 → English → 日本語). 처음엔 기기 언어가 한국어면 한국어, 일본어면 일본어, 아니면 영어. 저장은 user://lang.cfg (클라우드와 따로).

const EN_PATH := "res://assets/i18n/en.json"
const JA_PATH := "res://assets/i18n/ja.json"
const LANGS := ["ko", "en", "ja"]
const CFG_PATH := "user://lang.cfg"
const Trans := preload("res://scripts/i18n_translation.gd")

static var _en: Dictionary = {}       # 한국어 글 → 지금 말 (영어 또는 일본어 표)
static var _tpl_head: Dictionary = {} # 틀: 첫 글자 → [틀...]
static var _tpl_free: Array = []      # 틀: %로 시작하는 것
static var _tpl_free_s: Array = []    # 그중 맨 앞이 %s 인 것 (줄 처음에서만 조각으로 써요)
static var _tpl_free_num: Array = []  # 그중 맨 앞이 숫자 자리표시자(%d %f)인 것
static var _bucket: Dictionary = {}   # 조각 바꾸기: 첫 글자 → [열쇠...] (긴 것 먼저)
static var _cache: Dictionary = {}
static var _loaded := false
static var _lang := "ko"
static var _misses: Dictionary = {}   # 영어인데 한국어가 남은 글 (시험용)


## 시작할 때 한 번 (LangBoot 자동 불러오기가 불러요).
static func setup() -> void:
	_lang = _saved_lang()
	_load()
	for loc in ["en", "ja"]:
		var tr_obj := Trans.new()
		tr_obj.locale = loc
		TranslationServer.add_translation(tr_obj)
	_apply_locale()


static func _saved_lang() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		var v := String(cfg.get_value("lang", "code", ""))
		if LANGS.has(v):
			return v
	var dev := OS.get_locale_language()
	if dev == "ko" or dev == "ja":
		return dev
	return "en"


static func _apply_locale() -> void:
	TranslationServer.set_locale(_lang)


static func lang() -> String:
	return _lang


static func is_en() -> bool:
	return _lang == "en"


static func is_ja() -> bool:
	return _lang == "ja"


## 한국어가 아닌 말 (영어·일본어). 글이 한국어보다 길어질 수 있어 칸에 맞춰 줄일 때 써요.
static func is_foreign() -> bool:
	return _lang != "ko"


## 설정 창 단추 글: 지금 말 이름
static func lang_button_text() -> String:
	match _lang:
		"en": return "Language: English"
		"ja": return "言語：日本語"
	return "언어: 한국어"


## 단추를 누르면 다음 말 (한국어 → English → 日本語 → 한국어)
static func next_lang() -> String:
	return LANGS[(LANGS.find(_lang) + 1) % LANGS.size()]


## 말을 바꾸고 저장해요. 화면의 라벨은 Godot 가 다시 그려 주고, 직접 그린 글은 화면을 다시 만들어야 해요.
static func set_lang(code: String) -> void:
	if not LANGS.has(code):
		return
	_lang = code
	_reset_table()
	_load()
	var cfg := ConfigFile.new()
	cfg.set_value("lang", "code", code)
	cfg.save(CFG_PATH)
	_apply_locale()


static func is_hangul(c: int) -> bool:
	return c >= 0xAC00 and c <= 0xD7A3


static func has_hangul(s: String) -> bool:
	for i in s.length():
		if is_hangul(s.unicode_at(i)):
			return true
	return false


## 한국어 글을 지금 말로 바꿔요. 한국어일 때와 한국어가 없는 글은 그대로예요.
static func t(s: String) -> String:
	if _lang == "ko" or s.is_empty():
		return s
	return to_en(s)


## 지금 말(영어 또는 일본어)로 바꾸기. 한국어 말일 때는 영어 표로 바꿔요(시험용). 시험도 이걸 불러요.
static func to_en(s: String) -> String:
	if not has_hangul(s):
		return s
	_load()
	var hit = _cache.get(s)
	if hit != null:
		return hit
	var out := _translate(s)
	if _cache.size() > 3000:
		_cache.clear()
	_cache[s] = out
	if has_hangul(out):
		_misses[s] = true
	return out


static func misses() -> Array:
	return _misses.keys()


static func _translate(s: String) -> String:
	var ex = _en.get(s)
	if ex != null:
		return ex
	var r := _by_template(s)
	if r != "":
		return r
	var a := _by_pieces(s)
	if not has_hangul(a) or not s.contains("\n"):
		return a
	# 조각 바꾸기로 남으면 줄마다 따로 (예: "혼자 하는 레이드\n" + "무료 도전 %d번")
	var outl: Array = []
	for ln in s.split("\n"):
		outl.append(_line(ln))
	var b := "\n".join(outl)
	return b if _hangul_count(b) < _hangul_count(a) else a


static func _hangul_count(s: String) -> int:
	var n := 0
	for i in s.length():
		if is_hangul(s.unicode_at(i)):
			n += 1
	return n


static func _line(s: String) -> String:
	if not has_hangul(s):
		return s
	var ex = _en.get(s)
	if ex != null:
		return ex
	var r := _by_template(s)
	if r != "":
		return r
	return _by_pieces(s)


# ---------- 번역표 읽기 ----------

static func _reset_table() -> void:
	_loaded = false
	_en = {}
	_tpl_head = {}
	_tpl_free = []
	_tpl_free_s = []
	_tpl_free_num = []
	_bucket = {}
	_cache = {}
	_misses = {}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open(JA_PATH if _lang == "ja" else EN_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return
	_en = d
	var plain: Array = []
	for k in _en:
		var key := String(k)
		var tpl := _compile(key, String(_en[k]))
		if tpl.is_empty():
			plain.append(key)
			continue
		var p0: String = tpl.parts[0]
		if p0.is_empty():
			_tpl_free.append(tpl)
			if tpl.kinds[0] != "s":
				_tpl_free_num.append(tpl)
			else:
				_tpl_free_s.append(tpl)
		else:
			var ch := p0.substr(0, 1)
			if not _tpl_head.has(ch):
				_tpl_head[ch] = []
			_tpl_head[ch].append(tpl)
	var by_len := func(a: Dictionary, b: Dictionary) -> bool: return a.weight > b.weight
	_tpl_free.sort_custom(by_len)
	_tpl_free_num.sort_custom(by_len)
	_tpl_free_s.sort_custom(by_len)
	for ch in _tpl_head:
		_tpl_head[ch].sort_custom(by_len)
	plain.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for key: String in plain:
		if key.length() == 0:
			continue
		var c := key.substr(0, 1)
		if not _bucket.has(c):
			_bucket[c] = []
		_bucket[c].append(key)


## %d %s %f(%.1f %02d 같은 것 포함)가 든 글을 틀로 만들어요. 없으면 빈 사전.
static func _compile(key: String, en: String) -> Dictionary:
	var parts: Array = []
	var kinds: Array = []
	var cur := ""
	var i := 0
	var n := key.length()
	while i < n:
		var c: String = key[i]
		if c == "%" and i + 1 < n:
			if key[i + 1] == "%":
				cur += "%"
				i += 2
				continue
			var j := i + 1
			while j < n and "-+ #0123456789.".contains(key[j]):
				j += 1
			if j < n and "dsf".contains(key[j]):
				parts.append(cur)
				kinds.append(key[j])
				cur = ""
				i = j + 1
				continue
		cur += c
		i += 1
	if kinds.is_empty():
		return {}
	parts.append(cur)
	var w := 0
	for p in parts:
		w += String(p).length()
	return {"parts": parts, "kinds": kinds, "en": en, "weight": w}


# ---------- 틀 맞추기 ----------

static func _by_template(s: String) -> String:
	var best := ""
	var best_left := 1 << 30
	var lists: Array = [_tpl_free]
	if _tpl_head.has(s.substr(0, 1)):
		lists.push_front(_tpl_head[s.substr(0, 1)])
	for lst in lists:
		for tpl in lst:
			var caps = _match(tpl, s)
			if caps == null:
				continue
			var filled := _fill(tpl.en, caps)
			var left := _hangul_count(filled)
			if left < best_left:    # 같은 글에 틀이 둘 이상 맞으면 한국어가 덜 남는 쪽 (동점이면 먼저 나온 긴 틀)
				best = filled
				best_left = left
				if left == 0:
					return best
	return best


## 뒤에 글이 없을 때 잡은 값의 끝. 글(%s)은 줄 끝까지, 바로 뒤에 숫자 자리표시자가 붙어 있으면 첫 숫자 앞까지, 숫자는 숫자 글자까지만.
static func _open_end(kinds: Array, i: int, s: String, pos: int) -> int:
	var n := s.length()
	var e := pos
	if kinds[i] == "s":
		var next_num: bool = i + 1 < kinds.size() and kinds[i + 1] != "s"
		while e < n and s[e] != "\n":
			if next_num and "0123456789".contains(s[e]):
				break
			e += 1
	else:
		while e < n and "0123456789.-+".contains(s[e]):
			e += 1
	return e



static func _numeric_ok(kind: String, cap: String) -> bool:
	if kind == "s":
		return true
	if cap.is_empty():
		return false
	var c := cap.trim_prefix("+").trim_prefix("-")
	if kind == "d":
		return c.is_valid_int()
	return c.is_valid_float()


static func _match(tpl: Dictionary, s: String) -> Variant:
	var parts: Array = tpl.parts
	var kinds: Array = tpl.kinds
	var p0: String = parts[0]
	if not s.begins_with(p0):
		return null
	var pos := p0.length()
	var caps: Array = []
	var last := kinds.size() - 1
	for i in kinds.size():
		var nxt: String = parts[i + 1]
		var end := -1
		if i == last:
			if nxt.is_empty():
				end = s.length()
			elif s.ends_with(nxt) and s.length() - nxt.length() >= pos:
				end = s.length() - nxt.length()
			else:
				return null
			if not _numeric_ok(kinds[i], s.substr(pos, end - pos)):
				return null
		else:
			if nxt.is_empty():
				end = _open_end(kinds, i, s, pos)    # 자리표시자가 붙어 있는 경우
				if not _numeric_ok(kinds[i], s.substr(pos, end - pos)):
					return null
			else:
				var from := pos
				while true:
					end = s.find(nxt, from)
					if end < 0:
						return null
					if _numeric_ok(kinds[i], s.substr(pos, end - pos)):
						break
					from = end + 1
		caps.append(s.substr(pos, end - pos))
		pos = end + nxt.length()
	return caps


static func _fill(en: String, caps: Array) -> String:
	var out := ""
	var seq := 0
	var i := 0
	var n := en.length()
	while i < n:
		var c: String = en[i]
		if c == "%" and i + 1 < n:
			if en[i + 1] == "%":
				out += "%"
				i += 2
				continue
			var j := i + 1
			while j < n and "-+ #0123456789.".contains(en[j]):
				j += 1
			if j < n and "dsf".contains(en[j]):
				if seq < caps.size():
					out += _cap(caps[seq])
				seq += 1
				i = j + 1
				continue
		elif c == "{" and i + 2 < n and en[i + 2] == "}" and en[i + 1].is_valid_int():
			var idx := int(en[i + 1]) - 1
			if idx >= 0 and idx < caps.size():
				out += _cap(caps[idx])
			i += 3
			continue
		out += c
		i += 1
	return out


static func _cap(c: String) -> String:
	return to_en(c) if has_hangul(c) else c


# ---------- 조각 바꾸기 (이어 붙인 글) ----------

## 글을 앞에서부터 훑으면서, 그 자리에서 시작하는 번역표 글(틀 포함)을 찾아 바꿔요. 못 찾는 글자는 그대로 둬요.
static func _by_pieces(s: String) -> String:
	var out := ""
	var i := 0
	var n := s.length()
	while i < n:
		var ch: String = s[i]
		var best_len := 0
		var best_rep := ""
		if _bucket.has(ch):
			for key in _bucket[ch]:
				var kl: int = key.length()
				if i + kl > n or s.substr(i, kl) != key:
					continue
				if kl <= 3 and not _boundary_ok(s, i, kl):
					continue
				best_len = kl
				best_rep = _en[key]
				break
		var tpls: Array = _tpl_head.get(ch, [])
		if ch >= "0" and ch <= "9" or ch == "-" or ch == "+":
			tpls = tpls + _tpl_free_num
		if i == 0 or s[i - 1] == "\n":
			tpls = tpls + _tpl_free_s
		for tpl in tpls:
			var r = _match_at(tpl, s, i)
			if r != null and r[0] > best_len:
				best_len = r[0]
				best_rep = _fill(tpl.en, r[1])
				break
		if best_len > 0:
			out += best_rep
			i += best_len
		else:
			out += ch
			i += 1
	return out


## 위치 i 에서 시작하는 틀 맞추기. 맞으면 [먹은 글자 수, 잡은 값들], 아니면 null.
static func _match_at(tpl: Dictionary, s: String, from: int) -> Variant:
	var parts: Array = tpl.parts
	var kinds: Array = tpl.kinds
	var p0: String = parts[0]
	if p0.length() > 0 and s.substr(from, p0.length()) != p0:
		return null
	var pos := from + p0.length()
	var caps: Array = []
	var n := s.length()
	for i in kinds.size():
		var nxt: String = parts[i + 1]
		var end := -1
		if nxt.is_empty():
			end = _open_end(kinds, i, s, pos)
			if not _numeric_ok(kinds[i], s.substr(pos, end - pos)):
				return null
		else:
			var f := pos
			while true:
				end = s.find(nxt, f)
				if end < 0:
					return null
				if kinds[i] == "s" and s.substr(pos, end - pos).contains("\n") and not nxt.contains("\n"):
					return null    # 글자 잡기는 한 줄 안에서만
				if _numeric_ok(kinds[i], s.substr(pos, end - pos)):
					break
				f = end + 1
		caps.append(s.substr(pos, end - pos))
		pos = end + nxt.length()
	return [pos - from, caps]


## 짧은 열쇠는 다른 낱말 한가운데서는 바꾸지 않아요 (예: "검"이 "검은" 안에서).
static func _boundary_ok(s: String, i: int, kl: int) -> bool:
	if i > 0 and is_hangul(s.unicode_at(i - 1)) and is_hangul(s.unicode_at(i)):
		return false
	var e := i + kl
	if e < s.length() and is_hangul(s.unicode_at(e)) and is_hangul(s.unicode_at(e - 1)):
		return false
	return true
