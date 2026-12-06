extends SceneTree
## 스테미나 화면 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/stamina_shots.gd -- <폴더> [가로 세로]
const Save := preload("res://scripts/save_data.gd")
const Stamina := preload("res://scripts/stamina.gd")
var out := "user://stamina_shots"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://stamina_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("amount", 17, "stamina")
	Save.set_value("t", int(Time.get_unix_time_from_system()) - 20, "stamina")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _f(40)
	await _s("1-처음화면")
	change_scene_to_file("res://scenes/title/chapter_select.tscn")
	await _f(40)
	await _s("2-무대고르기")
	Save.set_value("amount", 2, "stamina")
	Save.set_value("t", int(Time.get_unix_time_from_system()) - 20, "stamina")
	current_scene.find_child("Btn_서바이버", true, false).emit_signal("pressed")
	await _f(10)
	await _s("3-부족해요")
	quit()

func _f(n: int) -> void:
	for i in n:
		await process_frame

func _s(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
