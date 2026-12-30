extends "res://tests/test_base.gd"
## 닉네임 비속어 검사 (2026-12-06)
const F := preload("res://tests/name_filter_words.gd")
const NickPick := preload("res://scripts/nick_pick.gd")

func _run() -> void:
	for bad in ["씨발", "시 발", "시1발", "시.발", "ㅅㅂ", "ㅅ ㅂ", "병신", "ㅂㅅ", "개새끼", "개 새 끼", "존나", "지랄", "ㅈㄹ", "fuck", "f.u.c.k", "Sh1t", "sshhiitt", "FUCK123", "섹스", "보지", "일베", "한남충", "ㅁㅊ", "시ㅂ발"]:
		check(F.is_bad(bad), "막아요: " + bad)
	for ok in ["똥 용사", "똥왕자", "방귀대장", "똥 제국", "대장똥", "방귀뿡뿡", "쪼꼬미", "똥건123", "Poop King", "슈퍼똥", "하늘이", "민준", "class", "assist", "ㅋㅋㅋ", "ㅎㅎ", "똥똥똥", "뿡뿡이", "방구쟁이", "King99"]:
		check(not F.is_bad(ok), "허용해요: " + ok)
	Save.path = "user://name_test.cfg"
	Save.set_nickname("씨발")
	check(NickPick.is_valid(Save.nickname()), "자유 입력은 목록 이름으로 바뀌어요")
	Save.set_nickname("씩씩똥이07")
	check(Save.nickname() == "씩씩똥이07", "목록 이름은 저장돼요")
	check(NickPick.shown("도건이") == "똥 용사" and NickPick.shown("씩씩똥이07") == "씩씩똥이07", "옛 자유 이름은 가려요")
	for i in 50:
		check(NickPick.is_valid(NickPick.roll()), "뽑은 이름이 규칙에 맞아요")
	DirAccess.remove_absolute("user://name_test.cfg")
