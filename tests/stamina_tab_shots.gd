extends SceneTree
## 난이도 탭 스테미나 표시 캡처. xvfb-run godot --path . --resolution 720x1280 -s tests/stamina_tab_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://stamina_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://stamina_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	change_scene_to_file("res://scenes/title/chapter_select.tscn")
	await create_timer(1.5).timeout
	root.get_texture().get_image().save_png(out + "/stamina-tabs.png")
	quit()
