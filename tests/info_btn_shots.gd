extends SceneTree
## 정보 보기 버튼(왼쪽 아래)·각성 버튼 겹침 확인 캡처. 겹치면 종료 코드 1.
## xvfb-run godot --path . --resolution 720x1280 -s tests/info_btn_shots.gd -- <폴더> <가로> <세로>
const Save := preload("res://scripts/save_data.gd")
var out := "user://info_btn_shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://info_btn_save.cfg"
	DirAccess.remove_absolute(Save.path)
	var w := int(a[1]) if a.size() > 2 else 720
	var h := int(a[2]) if a.size() > 2 else 1280
	root.size = Vector2i(w, h)
	_main.call_deferred(w, h)


func _main(w: int, h: int) -> void:
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 20:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 99999.0
	sv.rules.max_hp = 99999.0
	for open in [false, true]:
		sv._info_open = open
		sv._apply_info_open()
		await create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%dx%d-%s.png" % [w, h, "open" if open else "closed"]))
	var bad: bool = sv._info_btn.get_global_rect().intersects(sv.god_button.get_global_rect())
	print("info ", sv._info_btn.get_global_rect(), " god ", sv.god_button.get_global_rect(), " overlap ", bad, " view ", root.get_visible_rect().size)
	quit(1 if bad else 0)
