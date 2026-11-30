extends SceneTree
## 30일 출석 똥통 화면을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/attendance_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Attendance := preload("res://scripts/attendance.gd")

var out := "user://attend_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://attend_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	# 12일 받았고 오늘은 13일째
	Save.set_value("day", 12, "attend")
	Save.set_value("last_date", "2026-11-29", "attend")
	Attendance.fake_today = "2026-11-30"
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(40)
	await _save("1-처음화면-빨간점")
	var title = current_scene
	var ui = title.open_attendance()
	await _frames(20)
	await _save("2-출석판-13일째")
	ui._on_open()
	await create_timer(0.85).timeout
	await _save("3-흔들흔들")
	await create_timer(0.35).timeout
	await _save("4-뻥-똥전")
	await create_timer(1.6).timeout
	await _save("5-받음")
	ui.close_ui()
	await _frames(10)
	await _save("6-처음화면-받은뒤")
	# 큰 똥통 날 (14일째)
	Attendance.fake_today = "2026-12-01"
	ui = title.open_attendance()
	await _frames(20)
	await _save("7-큰똥통-14일째")
	ui._on_open()
	await create_timer(1.25).timeout
	await _save("8-큰똥통-뻥")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)
