extends SceneTree
## 영어 번역 확인 2: 결과·일시정지·이어하기·레이드 결과·부적·쿠폰·레벨업 특성·이야기책 놀이 등.
## xvfb-run godot --path . --resolution 720x1280 -s tests/i18n_more_shots.gd -- <저장 폴더> [en|ko]
const Save := preload("res://scripts/save_data.gd")
const I18n := preload("res://scripts/i18n.gd")
const Chapters := preload("res://scripts/chapters.gd")
var out := "user://i18n_more"
var left := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	I18n.set_lang(args[1] if args.size() > 1 else "en")
	Save.path = "user://i18n_more_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _scan(tag: String, node: Node) -> void:
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is Label or n is Button or n is RichTextLabel or n is LineEdit or n is Label3D:
			var txt := String(n.text)
			if txt != "" and I18n.has_hangul(txt) and I18n.is_foreign():
				var shown: String = TranslationServer.translate(txt) if not (n is Label3D) else txt
				if I18n.has_hangul(shown):
					left[tag + " | " + txt.replace("\n", "\\n").left(500) + "   ==> " + _runs(shown)] = true


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(n: String) -> void:
	_scan(n, root)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 12345, "survivor")
	# 서바이버: 일시정지 / 이어하기 / 결과(성공·실패) / 특성 카드
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await _frames(8)
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	sv.rules.weapons = {"plane": 3, "slingshot": 2}
	await create_timer(1.0).timeout
	sv._on_paused()
	await create_timer(0.4).timeout
	await _save("31-pause")
	sv._on_paused()
	await _frames(3)
	sv._offer_revive()
	await create_timer(0.5).timeout
	await _save("32-revive")
	sv.clear_overlay()
	sv.rules.time = 187.0
	sv.rules.kills = 321
	sv._finish(false)
	await create_timer(2.6).timeout
	await _save("33-result-lose")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await _frames(8)
	sv = current_scene
	sv.skip_intro()
	sv.rules.time = 300.0
	sv.rules.kills = 900
	sv._finish(true)
	await create_timer(2.6).timeout
	await _save("34-result-win")
	# 레이드 결과
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await _frames(8)
	sv = current_scene
	sv.skip_intro()
	sv._finish_raid(false)
	await create_timer(2.0).timeout
	await _save("35-raid-lose")
	# 부적 창, 옷 확률, 쿠폰, 이야기책 놀이
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(1.0).timeout
	var sel = current_scene
	sel._open_charm("kid")
	await create_timer(0.6).timeout
	await _save("36-charm")
	change_scene_to_file("res://scenes/survivor/wardrobe.tscn")
	await create_timer(1.0).timeout
	current_scene._show_odds()
	await create_timer(0.5).timeout
	await _save("37-outfit-odds")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(30)
	var title = current_scene
	var cb = title.find_child("Btn_쿠폰", true, false)
	if cb:
		cb.emit_signal("pressed")
		await _frames(10)
		await _save("38-coupon")
	for k in [1, 3, 5]:
		Chapters.story_chapter = k
		change_scene_to_file("res://scenes/story/story_book.tscn")
		await create_timer(1.0).timeout
		var sb = current_scene
		for pg in 3:
			var nb = sb.find_child("Btn_다음", true, false)
			if nb:
				nb.emit_signal("pressed")
			await create_timer(0.8).timeout
		await _save("39-story-%d" % k)
	print("--- 번역 안 된 한국어 (", left.size(), ") ---")
	for k in left:
		print(k)
	quit(0)


## 번역 뒤에도 남은 한국어 덩어리만 보여 줘요
func _runs(s: String) -> String:
	var out := ""
	var cur := ""
	for i in s.length():
		if I18n.is_hangul(s.unicode_at(i)):
			cur += s[i]
		elif cur != "":
			out += "[" + cur + "]"
			cur = ""
	if cur != "":
		out += "[" + cur + "]"
	return out
