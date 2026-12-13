extends SceneTree
## 배지 진열 넣고 빼기 캡처·확인. xvfb-run godot --path . --resolution 720x1280 -s tests/badge_swap_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Badges := preload("res://scripts/badges.gd")
var out := "user://badge_swap"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://badge_swap_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	for k in ["farts", "kills", "bosses", "runs", "clears"]:
		Save.set_value(k, 60000, "titles")
	Badges.check_new()
	for id in ["fart_0", "kill_1", "boss_1"]:
		Badges.toggle_show(id)
	change_scene_to_file("res://scenes/title/collection_ui.tscn")
	await create_timer(0.8).timeout
	current_scene._open("badge")
	await create_timer(1.2).timeout
	await _save("1-진열3개")
	var ok := true
	var scr: ScrollContainer = current_scene._badge_rows.get_parent()
	scr.scroll_vertical = 300
	# 가득 찬 상태에서 새 배지 → 바꿀 칸 고르기
	current_scene.find_child("Badge_clear_0", true, false).pressed.emit()
	await create_timer(0.5).timeout
	ok = ok and scr.scroll_vertical == 300 and Badges.showcase().size() == 3
	await _save("2-바꿀칸고르기")
	current_scene.find_child("Slot_1", true, false).pressed.emit()
	await create_timer(0.4).timeout
	ok = ok and Badges.showcase()[1] == "clear_0"
	await _save("3-바꾼뒤")
	# 칸 눌러 빼기
	current_scene.find_child("Slot_0", true, false).pressed.emit()
	await create_timer(0.4).timeout
	ok = ok and Badges.showcase().size() == 2
	await _save("4-뺀뒤")
	print("RESULT ", "OK" if ok else "FAIL", " ", Badges.showcase(), " scroll=", scr.scroll_vertical)
	quit()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
