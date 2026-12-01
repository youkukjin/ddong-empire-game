extends SceneTree
## 글자 가림 두 가지를 찍어 보고 겹침을 숫자로도 확인하는 도우미예요 (창 모드, 2026-12-01).
##  1) 캐릭터 고르기: 스킬 강화 → 창 닫기 뒤에 강화 알림 글씨가 남지 않는지
##  2) 이야기책: 글 상자가 '다음' 버튼과 겹치지 않는지 (1장 첫 쪽, 가장 긴 쪽, 끝 화면)
## xvfb-run godot --path . --resolution 720x1560 -s tests/overlap_shots.gd -- <저장할 폴더>
## 겹치면 "겹침!"을 찍고 1로 끝나요.

const Save := preload("res://scripts/save_data.gd")
const Chapters := preload("res://scripts/chapters.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const StoryBook := preload("res://scenes/story/story_book.gd")

var out := "user://overlap_shots"
var bad := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://overlap_shots_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 3040, "survivor")
	# 1) 캐릭터 고르기 → 스킬 강화 → 닫기
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await _frames(30)
	var hs = current_scene
	hs._open_skills("kid")
	await _frames(5)
	var sid := String(Rules.HEROES["kid"].weapon) if Rules.HEROES["kid"].has("weapon") else "slingshot"
	hs._skill_up(sid)
	await _frames(5)
	await _save("1-스킬강화-창")
	var close := hs.find_child("Btn_닫기", true, false) as Button
	close.pressed.emit()
	await _frames(10)
	await _save("2-스킬강화-닫은뒤")
	var note: Label = hs._note
	print("닫은 뒤 알림 글씨: '", note.text, "'")
	if note.text != "":
		_bad("강화 알림이 남아 있어요")
	var list := hs.find_child("HeroList", true, false) as Control
	if note.text != "" and note.get_global_rect().intersects(list.get_global_rect()):
		_bad("알림 글씨가 캐릭터 목록 위에 있어요")
	# 2) 이야기책 1장 첫 쪽
	Chapters.story_chapter = 1
	change_scene_to_file("res://scenes/story/story_book.tscn")
	await _frames(30)
	var sb = current_scene
	await _save("3-이야기책-1장-첫쪽")
	_check_story(sb, "1장 첫 쪽")
	# 모든 장의 쪽 중 가장 긴 글
	var longest := ""
	for ch in StoryBook.BOOK:
		for step in StoryBook.BOOK[ch].flow:
			if step is Array:
				for pg in step:
					var t := String(pg[1]) if pg is Array else String(pg)
					if t.length() > longest.length():
						longest = t
	sb._pages = [longest]
	sb._page = 0
	sb._show_page()
	await _frames(5)
	await _save("4-이야기책-가장긴글")
	_check_story(sb, "가장 긴 글")
	# 아주 긴 글도 상자 밖으로 안 넘치는지 (글자가 줄어들어요)
	sb._pages = ["똥 왕자는 일주일 동안 아령을 들고 칼을 휘두르며\n열심히 열심히 준비했어요.\n그리고 드디어 수상한 구멍 앞에 섰어요.\n\"이번에는 꼭 똥 드래곤을 물리칠 거야!\"\n백성들이 모두 손을 흔들며 응원했어요."]
	sb._page = 0
	sb._show_page()
	await _frames(5)
	await _save("5-이야기책-아주긴글")
	_check_story(sb, "아주 긴 글")
	print(bad, "개 겹침")
	quit(1 if bad > 0 else 0)


func _check_story(sb, what: String) -> void:
	var p: Rect2 = sb.panel.get_global_rect()
	var b: Rect2 = sb.next_button.get_global_rect()
	var view := Vector2(root.content_scale_size)
	print("%s: 글 상자 %s~%s, 다음 버튼 %s~%s, 글자 %d" % [what, p.position.y, p.end.y, b.position.y, b.end.y,
		sb.text_label.get_theme_font_size("font_size")])
	if p.intersects(b):
		_bad("%s: 글 상자와 '다음' 버튼이 겹쳐요" % what)
	if p.size.y > 256.5:
		_bad("%s: 글이 넘쳐서 글 상자가 커졌어요" % what)
	if b.end.y > root.get_visible_rect().size.y + 0.5:
		_bad("%s: '다음' 버튼이 화면 밖이에요 (%s)" % [what, view])


func _bad(msg: String) -> void:
	bad += 1
	print("겹침! ", msg)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("찍음: ", n)
