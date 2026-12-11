extends SceneTree
## 새 개그 8가지 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/gags_more_shots.gd -- <저장 폴더>
const Save := preload("res://scripts/save_data.gd")
const Gags := preload("res://scripts/gags.gd")
var out := "user://gags_more_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://gags_more_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("stages_open", 10, "survivor")
	root.size = Vector2i(720, 1280)
	_main.call_deferred()


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)


func _open(hero: String) -> Node:
	Save.set_survivor_hero(hero)
	Save.set_survivor_stage(0)
	paused = false
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 6:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 99999.0
	sv.rules.max_hp = 99999.0
	return sv


func _main() -> void:
	var sv = await _open("prince")
	await create_timer(0.4).timeout
	var v = sv.view3d
	v.comic(sv.CENTER + Vector2(0, -230), Gags.pick(Gags.START_LINES), Color(1, 0.95, 0.65), 0.55)
	await create_timer(0.35).timeout
	await _shot("1-시작인사")
	v.comic(sv.CENTER + Vector2(0, -190), Gags.pick(Gags.GEM_LINES), Color(0.7, 1, 0.8), 0.5)
	await create_timer(0.35).timeout
	await _shot("2-구슬냠냠")
	v.comic(sv.CENTER + Vector2(0, -210), Gags.fart_line("prince"), Color(1, 0.92, 0.6), 0.5)
	await create_timer(0.35).timeout
	await _shot("3-방귀변명")
	v.comic(sv.CENTER + Vector2(0, -200), Gags.pick(Gags.LOW_HP_LINES), Color(1, 0.6, 0.55), 0.6)
	await create_timer(0.35).timeout
	await _shot("4-위기외침")
	v.comic(sv.CENTER + Vector2(0, -250), String(Gags.MINUTE_LINES[2]), Color(0.8, 0.95, 1), 0.55)
	await create_timer(0.35).timeout
	await _shot("5-1분한마디")
	v.comic(sv.CENTER + Vector2(0, -150), Gags.boss_defeat_line("golem"), Color(1, 0.85, 0.7), 0.55)
	await create_timer(0.35).timeout
	await _shot("6-보스마지막말")
	change_scene_to_file("res://scenes/title/loading_screen.tscn")
	for i in 20:
		await process_frame
	current_scene._tip_i = 1
	current_scene._show_tip(false)
	await create_timer(0.4).timeout
	await _shot("7-웃긴로딩팁")
	quit()
