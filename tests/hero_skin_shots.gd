extends SceneTree
## 캐릭터 고르기의 모양 단추·모양 창을 찍어 보는 도우미예요 (2026-12-15).
## xvfb-run godot --path . --resolution 720x1280 -s tests/hero_skin_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
const Skins := preload("res://scripts/skins.gd")
var out := "user://hero_skin_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://hero_skin_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _snap(name: String, secs := 0.0) -> void:
	await create_timer(secs).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("저장 ", name)


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 5000, "survivor")
	for h in ["gassy", "prince"]:
		Save.set_value("hero_" + h, true, "survivor")
	for id in ["c_pink", "c_sunset", "c_gold", "d_heart", "d_wings", "c_blue"]:
		Save.set_value("own_" + id, true, "skins")
	change_scene_to_file("res://scenes/title/chapter_select.tscn")
	await create_timer(1.0).timeout
	await _snap("00-스테이지선택-수집단추")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(0.8).timeout
	await _snap("0-고르기-모양단추")
	current_scene._open_skin("kid")
	await _snap("1-모양창", 0.8)
	var ui = current_scene.get_node("SkinUI")
	ui._toggle("c_pink")
	ui._toggle("d_wings")
	await _snap("2-분홍+날개", 0.8)
	ui._close()
	await _snap("3-닫은뒤", 0.6)
	var ok: bool = Skins.equipped("kid", "color") == "c_pink" and Skins.equipped("kid", "deco") == "d_wings"
	print("끼움 확인 ", ok)
	quit(0 if ok else 1)
