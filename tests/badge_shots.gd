extends SceneTree
## 배지 탭·프로필 진열대 캡처 (2026-12-13). xvfb-run godot --path . --resolution 720x1280 -s tests/badge_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Badges := preload("res://scripts/badges.gd")
var out := "user://badge_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://badge_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("farts", 8000, "titles")
	Save.set_value("kills", 40000, "titles")
	Save.set_value("bosses", 60, "titles")
	Save.set_value("runs", 120, "titles")
	Save.set_value("clears", 2, "titles")
	Badges.check_new()
	for id in ["fart_1", "kill_1", "boss_1"]:
		Badges.toggle_show(id)
	change_scene_to_file("res://scenes/title/collection_ui.tscn")
	await create_timer(0.8).timeout
	current_scene._open("badge")
	await create_timer(1.5).timeout
	await _save("1-배지탭")
	for st in [0, 1, 2]:
		for n in [0, 1, 2]:
			if (st + n) % 2 == 0:
				Save.set_value("s%d_0_%d" % [st, n], true, "stickers")
	Save.set_value("s0_1_0", true, "stickers")
	Save.set_value("s1_2_2", true, "stickers")
	current_scene._open("sticker")
	await create_timer(2.5).timeout
	await _save("3-스티커탭")
	change_scene_to_file("res://scenes/title/chapter_select.tscn")
	await create_timer(1.5).timeout
	await _save("4-무대고르기")
	change_scene_to_file("res://scenes/title/profile.tscn")
	await create_timer(1.5).timeout
	await _save("2-프로필")
	quit()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
