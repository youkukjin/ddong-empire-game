extends SceneTree
## 스킬이 많이 겹칠 때 영웅이 보이는지 찍는 도우미 (창 모드, 2026-12-13)
## xvfb-run godot --path . --resolution 720x1560 -s tests/hero_visible_shots.gd -- <폴더> [hero]
const Save := preload("res://scripts/save_data.gd")
var out := "user://hero_visible_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()

func _main() -> void:
	Save.path = "user://hero_visible_save.cfg"
	DirAccess.remove_absolute(Save.path)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 8:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	var r = sv.rules
	r.hp = 99999.0
	r.max_hp = 99999.0
	r.invuln = 9999.0
	for id in ["gasball", "mine", "stink", "twister", "beans", "bomb", "flies", "cloud", "slingshot"]:
		if r.WEAPONS.has(id):
			r.weapons[id] = 30
	print("weapons: ", r.weapons.keys())
	for i in 60:
		r.spawn_enemy("warrior", r.hero + Vector2.from_angle(i * 0.5) * (120.0 + (i % 5) * 45.0))
	for k in 40:
		r.hp = 99999.0
		r.invuln = 9999.0
		await create_timer(0.1).timeout
	r.choices.clear()
	if sv.overlay_root.has_node("Cards"):
		sv.overlay_root.get_node("Cards").free()
	sv.paused = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("shot.png"))
	DirAccess.remove_absolute(Save.path)
	quit(0)
