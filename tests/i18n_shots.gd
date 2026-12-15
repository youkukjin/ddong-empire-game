extends SceneTree
## 영어 화면 캡처 + 번역 안 된 한국어 찾기.
## xvfb-run godot --path . --resolution 720x1280 -s tests/i18n_shots.gd -- <저장 폴더> [en|ko]
const Save := preload("res://scripts/save_data.gd")
const I18n := preload("res://scripts/i18n.gd")
var out := "user://i18n_shots"
var lang := "en"
var left := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://i18n_shots_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _scan(tag: String, node: Node) -> void:
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var txt := ""
		if n is Label or n is Button or n is RichTextLabel or n is LineEdit:
			txt = String(n.text)
		elif n is Label3D:
			txt = String(n.text)
		if txt != "" and I18n.has_hangul(txt) and I18n.is_foreign():
			var shown: String = TranslationServer.translate(txt) if not (n is Label3D) else txt
			if I18n.has_hangul(shown):
				left[tag + " | " + txt.replace("\n", "\\n").left(500) + "   ==> " + _runs(shown)] = true


func _shot(name: String, wait := 20) -> void:
	for i in wait:
		await process_frame
	_scan(name, root)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _scene(path: String, name: String, wait := 20) -> void:
	change_scene_to_file(path)
	await _shot(name, wait)


func _main() -> void:
	I18n.set_lang(lang)
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("tutorial_done", true, "progress")
	await _scene("res://scenes/title/title_screen.tscn", "01-title")
	await _scene("res://scenes/title/chapter_select.tscn", "02-select")
	await _scene("res://scenes/survivor/hero_select.tscn", "03-heroes")
	await _scene("res://scenes/survivor/raid_select.tscn", "04-raid")
	await _scene("res://scenes/survivor/wardrobe.tscn", "05-wardrobe")
	await _scene("res://scenes/survivor/forge.tscn", "06-forge")
	await _scene("res://scenes/title/ranking.tscn", "07-ranking")
	await _scene("res://scenes/title/daily_ui.tscn", "08-daily")
	await _scene("res://scenes/title/titles_ui.tscn", "09-titles")
	await _scene("res://scenes/title/profile.tscn", "10-profile")
	await _scene("res://scenes/title/shop.tscn", "11-shop")
	await _scene("res://scenes/story/story_book.tscn", "12-story", 30)
	await _scene("res://scenes/survivor/survivor.tscn", "13-survivor-intro", 10)
	var sv = current_scene
	sv.skip_intro()
	await _shot("14-survivor-play", 90)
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
