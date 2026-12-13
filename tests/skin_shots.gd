extends SceneTree
## 똥 모양 스킨 탭 캡처 (2026-12-13). xvfb-run godot --path . --resolution 720x1280 -s tests/skin_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Skins := preload("res://scripts/skins.gd")
var out := "user://skin_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://skin_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Skins.grant(["c_pink", "c_blue", "c_purple", "c_white", "c_sunset", "d_stars", "d_heart", "d_flower", "d_halo", "d_wings"])
	Skins.toggle("kid", "c_sunset")
	Skins.toggle("kid", "d_halo")
	Skins.toggle("icy", "c_pink")
	Skins.toggle("icy", "d_stars")
	change_scene_to_file("res://scenes/title/collection_ui.tscn")
	await create_timer(0.8).timeout
	current_scene._open("skin")
	await create_timer(2.5).timeout
	await _save("1-모양탭")
	var sc: ScrollContainer = current_scene.find_child("RowScroll", true, false)
	if sc:
		sc.scroll_vertical = 600
	await create_timer(0.8).timeout
	await _save("2-모양탭-아래")
	current_scene._skin_hero = "icy"
	current_scene._open("skin")
	await create_timer(2.5).timeout
	await _save("3-꽁꽁이")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(1.5).timeout
	await _save("4-캐릭터고르기")
	quit()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
