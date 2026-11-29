extends SceneTree
## 스킬 하나씩 켜고 화면을 찍어요 (창 모드).
## godot --path . -s tests/skill_gallery.gd -- <저장할 폴더> [스킬 이름...]

const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")

var out := "user://skills"
var only: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for i in range(1, args.size()):
		only.append(args[i])
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://gallery_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	var list: Array = []
	for h in Rules.HERO_KITS:
		for w in Rules.HERO_KITS[h]:
			list.append([h, w])
	for w in Rules.BASE_WEAPONS:
		list.append(["prince", w])
	for pair in list:
		if not only.is_empty() and not only.has(pair[1]):
			continue
		await _one(pair[0], pair[1])
	DirAccess.remove_absolute(Save.path)
	quit(0)


func _one(h: String, w: String) -> void:
	paused = false
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv := current_scene
	sv.skip_intro()
	sv.rules.set_hero(h)
	sv.rules.weapons = {w: 3}
	sv.rules.time = 30.0
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	seed(7)
	for i in 36:
		var e: Dictionary = sv.rules.spawn_enemy(["warrior", "runner", "brute"][i % 3], sv.rules.hero + Vector2.from_angle(i * 0.9) * (170.0 + (i % 6) * 70.0))
		e.hp = 99999.0
		e.max_hp = 99999.0
	for t in [0.45, 0.5, 0.6]:
		await create_timer(t).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(out.path_join("%s-%s-%d.png" % [h, w, int(sv.rules.time * 10)]))
	print("saved ", h, " ", w)
