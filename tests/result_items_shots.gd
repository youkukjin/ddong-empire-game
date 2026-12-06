extends SceneTree
## 결과 창의 '주운 아이템' 칸을 긴 폰·기본 폰에서 찍어요 (일반 판·어려움·레이드·아무것도 없는 판).
## xvfb-run godot --path . --resolution 720x1280 -s tests/result_items_shots.gd -- <저장 폴더> [가로x세로]

const Save := preload("res://scripts/save_data.gd")
var out := "user://result_items_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://result_items_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _run(tag: String, hero: String, hard: bool, runes: Array, outfits: Array, eaten: Dictionary, raid := false) -> void:
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero(hero)
	sv.rules.hard = hard
	for i in 3:
		await process_frame
	sv.rules.time = 187.0
	sv.rules.kills = 321
	sv.rules.runes_got = runes.duplicate()
	sv.rules.outfits_got = outfits.duplicate()
	sv.rules.eaten = eaten.duplicate()
	for r in runes.slice(0, 2):
		sv._new_runes[String(r)] = true
	for o in outfits.slice(0, 1):
		sv._new_outfits[String(o)] = true
	if raid:
		sv._finish_raid(false)
	else:
		sv._finish(false)
	await create_timer(2.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("result-%s.png" % tag))
	print("saved ", tag)


func _main() -> void:
	var some := {"heal": 4, "bread": 2, "rocket": 3, "bean": 1, "magnet": 2}
	await _run("few", "kid", false, ["split:1", "L:beans:1"], ["hat_beanie"], {"bread": 1})
	await _run("many", "prince", false, ["split:0", "split:0", "split:1", "L:beans:1", "split:2", "split:3"], ["hat_beanie", "armor_h_kid", "acc_beans"], some)
	await _run("hard", "kid", true, ["split:2!", "split:3!", "split:1"], ["hat_h_kid", "armor_h_kid"], some)
	await _run("raid", "gassy", false, ["split:2"], ["acc_beans"], {"heal": 1}, true)
	await _run("none", "icy", false, [], [], {})
	DirAccess.remove_absolute(Save.path)
	quit(0)
