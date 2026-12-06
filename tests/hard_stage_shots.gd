extends SceneTree
## 어려움 무대 순서 해금 화면 캡처 도우미
## xvfb-run godot --path . --resolution 720x1280 -s tests/hard_stage_shots.gd -- <폴더>

const Save := preload("res://scripts/save_data.gd")

var out := "user://hard_stage_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://hard_stage_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("stages_open", 10, "survivor")
	Save.set_value("normal_all_clear", true, "survivor")
	Save.set_value("hard", true, "survivor")
	Save.set_value("hard_stages_open", 2, "survivor")
	for s in [1, 2, 99]:
		if s == 99:    # 일반 난이도 화면도 비교용으로
			Save.set_value("hard", false, "survivor")
			s = 1
		Save.set_survivor_stage(s)
		change_scene_to_file("res://scenes/title/chapter_select.tscn")
		for i in 30:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s-무대%d.png" % [out, "어려움" if Save.survivor_hard() else "일반", s + 1])
	quit()
