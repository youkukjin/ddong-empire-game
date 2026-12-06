extends SceneTree
## 똥건 스킬 그림 6개 캡처 도우미 (창 모드)
## xvfb-run godot --path . -s tests/ddonggun_icon_shots.gd -- <저장할 폴더>
const Icon3D := preload("res://scenes/survivor/icon3d.gd")
var out := "user://ddonggun_icons"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()

func _main() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.96, 0.9, 0.78)
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	var ids := ["barbell", "headbutt", "tackle", "pushup", "dungfly", "musclearmor"]
	for i in ids.size():
		var v = Icon3D.make_view(ids[i], Vector2(300, 300), 0.0)
		v.position = Vector2(30 + (i % 2) * 340, 30 + (i / 2) * 330)
		bg.add_child(v)
	for i in 8:
		await process_frame
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("icons.png"))
	quit(0)
