extends SceneTree
## 처음 화면의 버전 글씨를 찍어요: xvfb-run godot --path . --resolution 720x1280 -s tests/version_shot.gd -- <폴더>
func _initialize() -> void:
	_main.call_deferred()
func _main() -> void:
	var out := "user://v"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	for i in 40: await process_frame
	var lb = current_scene.get_node_or_null("VersionLabel")
	print("VERSION_LABEL=", lb.text if lb else "없음")
	root.get_texture().get_image().save_png(out + "/version.png")
	quit()
