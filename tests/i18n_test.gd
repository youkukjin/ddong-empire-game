extends "res://tests/test_base.gd"
## 영어 번역 확인: 틀 맞추기·조각 바꾸기·한국어일 때 그대로, 그리고 번역표에 없는 한국어 글 찾기.
## 실행: godot --headless --path . -s tests/i18n_test.gd

const I18n := preload("res://scripts/i18n.gd")


func _run() -> void:
	I18n.set_lang("ko")
	check(I18n.t("설정") == "설정", "한국어일 땐 그대로예요")
	I18n.set_lang("en")
	check(I18n.t("설정") == "Settings", "단어 번역: %s" % I18n.t("설정"))
	check(I18n.t("Lv 5") == "Lv 5", "한국어가 없으면 그대로")
	check(I18n.t("똥전 123") == "Poop Coins 123", "틀: %s" % I18n.t("똥전 123"))
	check(I18n.t("%d분 %d초" % [3, 20]) == "3 min 20 sec", "틀 둘: %s" % I18n.t("%d분 %d초" % [3, 20]))
	check(I18n.t("%d%% 느림" % 30) == "Slow 30%", "퍼센트: %s" % I18n.t("%d%% 느림" % 30))
	check(I18n.t("금똥왕 (똥 왕자) 스킬 강화") .find("Goldpoo") >= 0, "이름 안에 든 글: %s" % I18n.t("금똥왕 (똥 왕자) 스킬 강화"))
	check(I18n.t("획득: 똥 박쥐 왕!") .find("Poop Bat King") >= 0, "조각 바꾸기: %s" % I18n.t("획득: 똥 박쥐 왕!"))
	check(I18n.t("검은색") == "검은색", "짧은 열쇠는 낱말 안에서 안 바꿔요")
	var l := Label.new()
	root.add_child(l)
	l.text = "닫기"
	check(l.text == "닫기", "라벨 text 는 원문 그대로")
	check(l.get("text") == "닫기" and TranslationServer.translate("닫기") == "Close", "번역 서버: %s" % TranslationServer.translate("닫기"))
	check(TranslationServer.translate("똥전 %d개" % 5) != "똥전 5개", "서버 틀: %s" % TranslationServer.translate("똥전 %d개" % 5))
	I18n.set_lang("ko")
	check(TranslationServer.translate("닫기") == "닫기", "한국어로 돌아오면 원문")
	I18n.set_lang("en")
	# 번역표 점검: 모든 한국어 열쇠가 영어로 바뀌고 한국어가 안 남아야 해요
	var f := FileAccess.open("res://assets/i18n/en.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var bad := 0
	for k in d:
		var v := String(d[k])
		if I18n.has_hangul(v):
			bad += 1
			print("  영어에 한국어: ", k.left(30), " → ", v.left(30))
	check(bad == 0, "영어 번역에 한국어가 섞이지 않아요 (%d)" % bad)
	var ph := 0
	for k in d:
		var a := String(k).count("%") - 2 * String(k).count("%%")
		var b := String(d[k]).count("%") - 2 * String(d[k]).count("%%")
		if a != b:
			ph += 1
			print("  자리표시자 수가 달라요: ", String(k).left(30), " → ", String(d[k]).left(30))
	check(ph == 0, "자리표시자 수가 같아요 (%d)" % ph)
	# ---- 일본어 (2026-12-15) ----
	I18n.set_lang("ja")
	check(I18n.is_ja() and I18n.is_foreign() and not I18n.is_en(), "일본어 말")
	check(I18n.t("설정") == "せってい", "일본어 단어: %s" % I18n.t("설정"))
	check(I18n.t("똥전 123") == "うんちコイン 123", "일본어 틀: %s" % I18n.t("똥전 123"))
	check(I18n.t("%d분 %d초" % [3, 20]) == "3分 20秒", "일본어 틀 둘: %s" % I18n.t("%d분 %d초" % [3, 20]))
	check(TranslationServer.translate("닫기") == "閉じる", "일본어 번역 서버: %s" % TranslationServer.translate("닫기"))
	check(I18n.next_lang() == "ko" and I18n.lang_button_text().begins_with("言語"), "단추 글·다음 말")
	var fj := FileAccess.open("res://assets/i18n/ja.json", FileAccess.READ)
	var dj: Dictionary = JSON.parse_string(fj.get_as_text())
	var de: Dictionary = d
	var badj := 0
	var missj := 0
	var phj := 0
	for k in de:
		if not dj.has(k):
			missj += 1
			print("  일본어에 없는 글: ", String(k).left(30))
			continue
		var v := String(dj[k])
		if I18n.has_hangul(v):
			badj += 1
			print("  일본어에 한국어: ", String(k).left(30), " → ", v.left(30))
		var a2 := String(k).count("%") - 2 * String(k).count("%%")
		var b2 := v.count("%") - 2 * v.count("%%")
		if a2 != b2:
			phj += 1
			print("  일본어 자리표시자 수가 달라요: ", String(k).left(30), " → ", v.left(30))
	check(missj == 0, "영어에 있는 글은 일본어에도 있어요 (%d)" % missj)
	check(badj == 0, "일본어 번역에 한국어가 섞이지 않아요 (%d)" % badj)
	check(phj == 0, "일본어 자리표시자 수가 같아요 (%d)" % phj)
	# 글꼴: 히라가나·가타카나·한자가 글꼴(주아 + 대체 글꼴)에 있어야 네모로 안 보여요
	var font: Font = load("res://assets/fonts/Jua-Regular.ttf")
	var faces: Array = [font] + font.get_fallbacks()    # has_char 는 그 글꼴 하나만 보니까 대체 글꼴도 같이 봐요
	var nofont := 0
	for ch in ["あ", "ん", "ア", "ン", "ー", "帝", "国", "撃", "「", "」", "！", "？", "〜", "★", "▶"]:
		if not _any_has(faces, ch.unicode_at(0)):
			nofont += 1
			print("  글꼴에 없는 글자: ", ch)
	check(nofont == 0, "일본어 글자가 글꼴에 있어요 (%d)" % nofont)
	var allj := 0
	for k in dj:
		for i in String(dj[k]).length():
			var c := String(dj[k]).unicode_at(i)
			if c > 0x7F and not _any_has(faces, c):
				allj += 1
				if allj < 10:
					print("  글꼴에 없는 글자: ", String.chr(c), " (", String(k).left(20), ")")
	check(allj == 0, "번역표의 모든 글자가 글꼴에 있어요 (%d)" % allj)
	I18n.set_lang("ko")


func _any_has(faces: Array, c: int) -> bool:
	for f: Font in faces:
		if f.has_char(c):
			return true
	return false
