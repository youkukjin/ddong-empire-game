extends SceneTree
## 처음 화면·무대 고르기·미션 창 캡처 도우미 (창 모드)
## xvfb-run godot --path . --resolution 720x1280 -s tests/menu_shots.gd -- <폴더> [가로x세로]
const Save := preload("res://scripts/save_data.gd")
var out := "user://menu_shots"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://menu_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()
func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for sc in [["1-처음화면","res://scenes/title/title_screen.tscn"],["2-무대고르기","res://scenes/title/chapter_select.tscn"],["3-미션-매일","res://scenes/title/daily_ui.tscn"],["4-미션-칭호","res://scenes/title/titles_ui.tscn"]]:
		change_scene_to_file(sc[1])
		for i in 40: await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(out + "/" + sc[0] + ".png")
	quit()
