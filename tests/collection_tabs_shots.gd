extends SceneTree
## 수집 화면 모든 탭 아래 잘림 확인 캡처 (창 모드).
## xvfb-run godot --path . --resolution 720x1560 -s tests/collection_tabs_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://collection_tabs"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://collection_tabs_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	change_scene_to_file("res://scenes/title/collection_ui.tscn")
	await _frames(30)
	for id in ["codex", "outfit", "charm", "badge", "sticker", "skin"]:
		current_scene._open(id)
		await _frames(40)
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, id])
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
