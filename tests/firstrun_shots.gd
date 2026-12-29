extends SceneTree
## 새 기기(저장 없음) 첫 실행 길목 캡처 (2026-12-29). 실행:
## xvfb-run -a godot --path . --resolution 720x1280 -s tests/firstrun_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://firstrun"

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _go(path: String, frames := 40) -> void:
	change_scene_to_file(path)
	for i in frames:
		await process_frame

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()

func _main() -> void:
	Save.path = "user://firstrun_save.cfg"
	DirAccess.remove_absolute(Save.path)
	await _go("res://scenes/title/title_screen.tscn", 90)
	await _snap("01-title")
	await _go("res://scenes/title/chapter_select.tscn", 60)
	await _snap("02-stage-select")
	await _go("res://scenes/survivor/hero_select.tscn", 60)
	await _snap("03-hero-select")
	await _go("res://scenes/survivor/survivor.tscn", 60)
	await _snap("04-intro-page1")
	var sv = current_scene
	sv.next_page()
	for i in 10:
		await process_frame
	await _snap("05-intro-page2")
	sv.next_page()
	for i in 60:
		await process_frame
	await _snap("06-play-start")
	var r = sv.rules
	r.hp = r.max_hp
	for k in 150:
		r.invuln = 9999.0
		await create_timer(0.1).timeout
	await _snap("07-play-15s")
	DirAccess.remove_absolute(Save.path)
	quit(0)
