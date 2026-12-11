extends SceneTree
## 스테미나 표시 캡처: xvfb-run godot --path . --resolution 720x1560 -s tests/stamina_shots.gd -- <저장 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://stamina_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://stamina_shots.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	for sc in ["res://scenes/title/chapter_select.tscn", "res://scenes/survivor/hero_select.tscn"]:
		change_scene_to_file(sc)
		for i in 30:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, sc.get_file().get_basename()])
	quit()
