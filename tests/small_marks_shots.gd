extends SceneTree
## 화살·머리 위 삼각형 크기 확인: xvfb-run godot --path . --resolution 720x1280 -s tests/small_marks_shots.gd -- <저장 폴더>
const Save := preload("res://scripts/save_data.gd")
var out := "user://small_marks"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://small_marks_save.cfg"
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
	var r = sv.rules
	r.hp = 99999.0
	r.max_hp = 99999.0
	for k in 3:
		var e = r.spawn_enemy("archer", r.hero + Vector2(-300 + k * 300, -380))
		e.speed = 0.0
		e.hp = 1e9
		e.shot_cd = 0.0
	for i in 70:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/1-arrow.png")
	sv.view3d.on_fart(240.0)
	for i in 12:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/2-fart.png")
	quit(0)
