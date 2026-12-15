extends SceneTree
## 영어로 메뉴·팝업을 한 번에 찍고, 번역 안 된 한국어를 찾아요 (font_shots 복사본).
## xvfb-run godot --path . --resolution 720x1280 -s tests/i18n_popups.gd -- <저장할 폴더> [en|ko]

const I18n := preload("res://scripts/i18n.gd")
const Save := preload("res://scripts/save_data.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const Chapters := preload("res://scripts/chapters.gd")
const RuneUI := preload("res://scenes/survivor/rune_ui.gd")
const AttendanceUI := preload("res://scenes/title/attendance_ui.gd")

var out := "user://i18n_popups"
var left := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	I18n.set_lang(args[1] if args.size() > 1 else "en")
	Save.path = "user://i18n_popups_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 12345, "survivor")
	Runes.cheat_fill("kid")
	Save.set_value("sk_kid_plane", 12, "survivor")
	Runes.equip("kid", "plane", 0, "split:2")
	Runes.equip("kid", "plane", 1, "L:plane:0")
	Runes.equip("kid", "slingshot", 0, "chain:3")
	for i in 4:
		Save.add_survivor_rank({"time": 300.0 - i * 47.0, "level": 30 - i * 4, "kills": 900, "cleared": i == 0,
			"name": "똥 용사", "country": "KR", "hero": ["kid", "runny", "prince", "icy"][i], "stage": 0, "date": "2026-11-30"})
	for n in range(1, 4):
		Save.record_chapter_win(n, 3)
	# 처음 화면
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(40)
	await _save("01-처음화면")
	var title = current_scene
	title._open_sound_settings()
	await _frames(10)
	await _save("02-소리설정")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(20)
	title = current_scene
	title._open_story_menu(3)
	await _frames(10)
	await _save("03-스토리이어하기")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(20)
	title = current_scene
	title.open_attendance()
	await _frames(20)
	await _save("04-출석")
	await _scene("res://scenes/title/chapter_select.tscn", "05-장고르기")
	await _scene("res://scenes/title/profile.tscn", "06-프로필")
	await _scene("res://scenes/title/ranking.tscn", "07-순위표")
	await _scene("res://scenes/title/shop.tscn", "08-상점")
	# 캐릭터 고르기와 스킬 강화, 룬
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(1.0).timeout
	var sel = current_scene
	await _save("09-캐릭터고르기")
	var hl = sel.get_node_or_null("HeroList")
	if hl:
		hl.scroll_vertical = 99999
		await _frames(4)
		await _save("09b-캐릭터고르기-아래")
		hl.scroll_vertical = 0
	sel._open_skills("kid")
	await create_timer(0.8).timeout
	await _save("10-스킬강화")
	sel._open_rune_slot("plane", 0)
	await create_timer(0.4).timeout
	await _save("11-룬끼우기")
	sel.get_node("RuneUI_pick").queue_free()
	var bag = RuneUI.open(sel, "bag")
	await create_timer(0.4).timeout
	await _save("12-룬주머니")
	bag.queue_free()
	var odds = RuneUI.open(sel, "odds")
	await create_timer(0.4).timeout
	await _save("13-룬확률")
	var sc = _scroller(odds)
	if sc:
		sc.scroll_vertical = 99999
		await _frames(4)
		await _save("14-룬확률-아래")
	await _scene("res://scenes/survivor/wardrobe.tscn", "15-옷장", 60)
	await _scene("res://scenes/survivor/forge.tscn", "16-대장간", 40)
	# 서바이버
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await _frames(10)
	await _save("17-서바이버-설명")
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	sv.rules.weapons = {"plane": 3, "slingshot": 2}
	for i in 20:
		sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(i * 0.7) * (260.0 + (i % 6) * 50.0))
	await create_timer(1.5).timeout
	await _save("18-서바이버-화면")
	sv.rules.choices = sv.rules.make_choices()
	sv._show_cards()
	await create_timer(0.6).timeout
	await _save("19-레벨업카드")
	sv.choose_card(0)
	await _frames(5)
	sv._finish(false)
	await create_timer(1.2).timeout
	await _save("20-결과")
	# 이야기책
	Chapters.story_chapter = 1
	change_scene_to_file("res://scenes/story/story_book.tscn")
	await create_timer(1.2).timeout
	await _save("21-이야기책")
	DirAccess.remove_absolute(Save.path)
	print("--- 번역 안 된 한국어 (", left.size(), ") ---")
	for k in left:
		print(k)
	quit(0)


func _scan(tag: String, node: Node) -> void:
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var txt := ""
		if n is Label or n is Button or n is RichTextLabel or n is LineEdit or n is Label3D:
			txt = String(n.text)
		if txt != "" and I18n.has_hangul(txt) and I18n.is_foreign():
			var shown: String = TranslationServer.translate(txt) if not (n is Label3D) else txt
			if I18n.has_hangul(shown):
				left[tag + " | " + txt.replace("\n", "\\n").left(500) + "   ==> " + _runs(shown)] = true


func _scroller(n: Node) -> ScrollContainer:
	for c in n.get_children():
		if c is ScrollContainer:
			return c
		var r := _scroller(c)
		if r:
			return r
	return null


func _scene(path: String, n: String, frames := 30) -> void:
	change_scene_to_file(path)
	await _frames(frames)
	await _save(n)


func _save(n: String) -> void:
	_scan(n, root)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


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
