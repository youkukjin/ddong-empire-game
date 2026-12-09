extends SceneTree
## 어두운 처음 화면 캡처: xvfb-run godot --path . --resolution 720x1280 -s tests/title_dark_shots.gd -- <폴더>
func _initialize() -> void:
	_main.call_deferred()
func _main() -> void:
	var out := "user://t"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	for i in 40: await process_frame
	for k in 4:
		for i in 90: await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/title-%d.png" % [out, k])
	quit()
