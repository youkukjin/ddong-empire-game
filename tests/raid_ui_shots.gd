extends SceneTree
## 레이드 창 상태별 캡처: xvfb-run godot --path . -s tests/raid_ui_shots.gd -- <폴더> [화면높이(기본 1280)]
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
var out := "user://raid_ui"
var tag := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	var h := int(a[1]) if a.size() > 1 else 1280
	tag = "" if h == 1280 else "long-"
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://raid_ui_save.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	root.size = Vector2i(720, h)
	_main.call_deferred()


func _snap(name: String) -> void:
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s%s.png" % [out, tag, name])


func _open(kind: String) -> void:
	Rules.raid_pick = kind
	change_scene_to_file("res://scenes/survivor/raid_select.tscn")


func _main() -> void:
	_open("mutant")
	await _snap("1-돌연변이-무료")
	_open("octo")
	await _snap("2-먹물문어-무료")
	Save.raid_begin("mutant")
	Save.raid_end(false, 0.42, "mutant")
	_open("mutant")
	await _snap("3-무료다씀-광고")
	Save.raid_begin("mutant")
	Save.raid_end(true, 1.0, "mutant")
	Save.raid_begin("mutant")
	Save.raid_end(false, 0.1, "mutant")
	_open("mutant")
	await _snap("4-하루횟수다씀")
	quit(0)
