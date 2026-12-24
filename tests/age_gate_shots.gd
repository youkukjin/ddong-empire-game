extends SceneTree
## 나이 확인 화면을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/age_gate_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://age_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://age_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _shot(name: String) -> void:
	for i in 6:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	for i in 30:
		await process_frame
	await _shot("1-나이확인")
	var gate := current_scene.get_node_or_null("AgeGate")
	print("gate shown: ", gate != null)
	var pick: OptionButton = gate.find_child("BirthYear", true, false)
	pick.select(15)
	pick.item_selected.emit(15)
	await _shot("2-해고름")
	var yr := int(Time.get_date_dict_from_system().year)
	print("picked id: ", pick.get_selected_id(), " (", yr, ")")
	gate.find_child("Btn_나이확인", true, false).pressed.emit()
	for i in 40:
		await process_frame
	print("after: group=", Save.get_value("age_group", "", "profile"), " gate still=", current_scene.get_node_or_null("AgeGate") != null)
	await _shot("3-확인뒤")
	quit()
