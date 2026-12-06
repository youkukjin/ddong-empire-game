extends "res://tests/test_base.gd"
## 닉네임 비속어 검사 (2026-12-06)
const F := preload("res://scripts/name_filter.gd")

func _run() -> void:
	for bad in ["씨발", "시 발", "시1발", "시.발", "ㅅㅂ", "ㅅ ㅂ", "병신", "ㅂㅅ", "개새끼", "개 새 끼", "존나", "지랄", "ㅈㄹ", "fuck", "f.u.c.k", "Sh1t", "sshhiitt", "FUCK123", "섹스", "보지", "일베", "한남충", "ㅁㅊ", "시ㅂ발"]:
		check(F.is_bad(bad), "막아요: " + bad)
	for ok in ["똥 용사", "똥왕자", "방귀대장", "똥 제국", "대장똥", "방귀뿡뿡", "쪼꼬미", "똥건123", "Poop King", "슈퍼똥", "하늘이", "민준", "class", "assist", "ㅋㅋㅋ", "ㅎㅎ", "똥똥똥", "뿡뿡이", "방구쟁이", "King99"]:
		check(not F.is_bad(ok), "허용해요: " + ok)
	Save.path = "user://name_test.cfg"
	Save.set_nickname("씨발")
	check(Save.nickname() == "똥 용사", "나쁜 이름은 저장 안 돼요")
	Save.set_nickname("방귀대장")
	check(Save.nickname() == "방귀대장", "게임 단어는 저장돼요")
	var scene := await open_scene("res://scenes/title/profile.tscn")
	scene.name_edit.text = "ㅅㅂ"
	scene._save()
	await frames(2)
	check(scene.has_node("Warn") and scene.get_node("Warn").text == F.MESSAGE, "안내 글이 쉬운 말로 보여요")
	check(current_scene == scene, "화면이 안 넘어가요")
	DirAccess.remove_absolute("user://name_test.cfg")
	scene.queue_free()
