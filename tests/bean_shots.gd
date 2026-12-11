extends SceneTree
## 공격력 콩·방어력 콩을 땅 위와 먹은 뒤(남은 시간 표시)로 찍어요.
## xvfb-run godot --path . --resolution 720x1280 -s tests/bean_shots.gd -- <저장 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://bean_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://bean_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	for i in 10:
		await process_frame
	sv.rules.drop_item("atkbean", sv.rules.hero + Vector2(-110, -90))
	sv.rules.drop_item("defbean", sv.rules.hero + Vector2(110, -90))
	for i in 40:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/1-ground.png")
	sv.rules.drop_item("atkbean", sv.rules.hero)
	sv.rules.drop_item("defbean", sv.rules.hero)
	for i in 30:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/2-eaten.png")
	quit(0)
