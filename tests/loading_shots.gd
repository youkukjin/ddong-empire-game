extends SceneTree
## 로딩 화면을 시간 순서로 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1560 -s tests/loading_shots.gd -- <저장할 폴더> <이름 앞말>

const Save := preload("res://scripts/save_data.gd")

var out := "user://loading_shots"
var prefix := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		prefix = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://loading_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	change_scene_to_file("res://scenes/title/loading_screen.tscn")
	await create_timer(0.6).timeout
	await _save("1-시작")
	await create_timer(0.9).timeout
	await _save("2-중간")
	# 다음 장면으로 넘어가기 직전 (막대 꽉)
	var t := 0.0
	while current_scene and current_scene.name == "LoadingScreen" and not current_scene._leaving and t < 8.0:
		await process_frame
		t += 1.0 / 60.0
	await _save("3-준비완료")
	await create_timer(0.5).timeout
	await _save("4-넘어가는중")
	await create_timer(1.2).timeout
	var ok: bool = current_scene != null and current_scene.name == "TitleScreen" and root.get_node_or_null("LoadingFade") == null
	await _save("5-처음화면")
	print("로딩 화면 → 처음 화면: ", "통과" if ok else "실패")
	quit(0 if ok else 1)


func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(prefix + n + ".png"))
	print("찍음: ", n)
