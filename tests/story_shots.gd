extends SceneTree
## 스토리 모드 놀이 화면 캡처 (창 모드에서 돌려요).
## godot --path . -s tests/story_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Chapters := preload("res://scripts/chapters.gd")

var out := "user://story_shots"
var only := ""     # 두 번째 인자: 이름에 이 글자가 든 것만 찍어요


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		only = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	# [장, 몇 번째 놀이, 놀이 시간(초), 이름]
	for s in [[1, 0, 2.5, "1장-불끄기"], [1, 1, 2.0, "1장-드래곤코"], [2, 0, 1.0, "2장-아령"], [2, 1, 2.0, "2장-검연습"],
			[3, 0, 3.5, "3장-굴달리기"], [4, 0, 2.0, "4장-벌레"], [4, 1, 1.0, "4장-소용돌이"], [5, 0, 2.5, "5장-무사방패"],
			[5, 1, 3.2, "5장-대마왕"], [6, 1, 3.0, "6장-드래곤주먹"], [7, 0, 3.0, "7장-마지막싸움"], [7, 1, 1.5, "7장-똥의신"],
			[8, 0, 2.0, "8장-집고치기"]]:
		if only == "" or String(s[3]).contains(only):
			await _shot(s[0], s[1], s[2], s[3])
	quit(0)


func _shot(n: int, game_i: int, secs: float, name: String) -> void:
	Chapters.story_chapter = n
	change_scene_to_file(Chapters.BOOK_SCENE)
	for i in 3:
		await process_frame
	var book = current_scene
	var seen := -1
	while true:
		if book.next_button.visible:
			book._next_page()
		elif book.game_on:
			seen += 1
			if seen == game_i:
				break
			while book.game_on:
				book.bot_step(0.05)
				await process_frame
		await process_frame
	# 창 모드가 느려도 놀이 시간만큼만 흐르게 (실제 초)
	var start := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - start) / 1000.0 < secs and book.game_on:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("찍음 ", name)
