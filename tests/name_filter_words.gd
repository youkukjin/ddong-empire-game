extends RefCounted
## 닉네임 비속어 검사 (2026-12-06 주인님: "닉네임 정하는 거는 비속어 빼고"). [제안]
## 한국어 욕설·비하·성적 표현, 영어 욕, 초성(ㅅㅂ), 띄어쓰기·숫자·기호 섞기까지 걸러요.
## 이 게임은 똥 유머가 기본이라 '똥', '방귀' 같은 게임 단어는 막지 않아요.

const MESSAGE := "쓸 수 없는 이름이에요. 다른 이름을 지어 봐요!"

## 글자 그대로 들어 있으면 막는 말 (띄어쓰기·기호를 지운 뒤 비교해요)
const BAD_WORDS := [
	"씨발", "시발", "씨빨", "시빨", "씨바", "시바", "쉬발", "씹", "좆", "조까", "좃", "존나", "존니", "졸라", "조낸",
	"병신", "븅신", "빙신", "개새", "새끼", "색히", "쌔끼", "개년", "년놈", "미친놈", "미친년", "미쳤",
	"지랄", "염병", "옘병", "썅", "쌍놈", "쌍년", "엿먹", "꺼져", "닥쳐", "뒤져", "죽어", "죽여", "뒈", "아가리",
	"좆밥", "느금", "니미", "니애미", "느그", "애미", "에미", "패드립", "앰창", "엠창", "호로", "후레",
	"보지", "자지", "섹스", "섹시", "성기", "고추맛", "빨아", "딸딸", "딸치", "야동", "야사", "변태", "강간", "성폭", "음란", "창녀", "걸레", "창놈", "몸캠", "조건만남",
	"장애", "찐따", "한남", "김치녀", "된장녀", "맘충", "틀딱", "홍어", "쪽바리", "짱깨", "깜둥", "일베", "메갈", "운지", "노무현",
	"fuck", "fxxk", "shit", "bitch", "bastard", "asshole", "dick", "cock", "pussy", "slut", "whore", "sex", "porn", "nigg", "fag", "rape", "cunt", "damn",
]

## 초성만 쓴 말 (ㅅㅂ 처럼 낱글자 자음·모음만 이어 쓴 것에서 찾아요)
const BAD_JAMO := ["ㅅㅂ", "ㅆㅂ", "ㅂㅅ", "ㅄ", "ㅈㄹ", "ㅁㅊ", "ㅈㄴ", "ㅈㅅ", "ㄲㅈ", "ㅅㅋ", "ㄱㅅㄲ", "ㅆㅅㄲ", "ㅂㅈ", "ㅈㅈ", "ㅅㅅ", "ㅇㅁ", "ㄷㅊ", "ㅆㅂㄹㅁ", "ㅈㄲ", "ㅗ", "ㅔㅔ"]

## 글자 대신 쓰는 숫자·기호
const LEET := {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "@": "a", "$": "s", "!": "i", "|": "i", "+": "t"}


## 비속어가 들어 있으면 true
static func is_bad(name: String) -> bool:
	var low := name.to_lower()
	# 1) 숫자·기호를 지운 글자 (시1발, 시.발, 시 발)
	var plain := _letters(low, false)
	# 2) 숫자·기호를 비슷한 글자로 바꾼 글자 (sh1t, f@ck)
	var leet := _letters(low, true)
	# 3) 낱글자 자음·모음만 모은 것 (ㅅ ㅂ, ㅅ1ㅂ)
	var jamo := _jamo(low)
	for w in BAD_WORDS:
		if plain.contains(w) or leet.contains(w):
			return true
		if _dedupe(plain).contains(_dedupe(w)) and w.length() >= 4:
			return true    # sshhiitt 처럼 늘여 쓰기
	for j in BAD_JAMO:
		if jamo.contains(j):
			return true
	return false


static func _letters(s: String, use_leet: bool) -> String:
	var out := ""
	for ch in s:
		var c: String = ch
		if use_leet and LEET.has(c):
			c = LEET[c]
		var u := c.unicode_at(0)
		var hangul := u >= 0xAC00 and u <= 0xD7A3
		var latin := (u >= 97 and u <= 122)
		if hangul or latin:
			out += c
	return out


static func _jamo(s: String) -> String:
	var out := ""
	for ch in s:
		var u: int = String(ch).unicode_at(0)
		if u >= 0x3131 and u <= 0x3163:
			out += ch
	return out


static func _dedupe(s: String) -> String:
	var out := ""
	var prev := ""
	for ch in s:
		if ch != prev:
			out += ch
		prev = ch
	return out
