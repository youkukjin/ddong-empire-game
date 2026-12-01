extends SceneTree
## 처음 화면 아래 구글 연동 글씨 자리와 업데이트 안내 창을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1560 -s tests/update_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const AppVersion := preload("res://scripts/app_version.gd")

var out := "user://update_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://update_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("tester_gift_given", true, "gift")
	Remote.cache_path = "user://update_shot_remote.json"
	DirAccess.remove_absolute(Remote.cache_path)
	Remote._started = true    # 진짜 주소에서 받지 않아요
	_main.call_deferred()


func _main() -> void:
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	for i in 60:
		await process_frame
	# 컴퓨터에는 구글 연동이 없어서 상태 글씨가 비어 있어요. 폰과 같은 글을 넣어 자리만 봐요
	var st: Label = current_scene.get_node_or_null("CloudStatus")
	if st:
		st.text = "구글 연동 안 함 (아래 구글 연동 버튼)"
	await _save("1-처음화면")
	Remote.apply_text('{"format":1,"latest_version_code":%d}' % (AppVersion.VERSION_CODE + 1))
	var title := current_scene
	title._update_asked = false
	title.dialog_everywhere = true
	title._check_update()
	for i in 10:
		await process_frame
	await _save("2-업데이트-안내")
	DirAccess.remove_absolute(Save.path)
	DirAccess.remove_absolute(Remote.cache_path)
	quit(0)


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")
	print("saved ", name)
