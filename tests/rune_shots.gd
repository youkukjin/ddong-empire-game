extends SceneTree
## 룬 화면을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . -s tests/rune_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Runes := preload("res://scenes/survivor/runes.gd")

var out := "user://rune_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://rune_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Runes.cheat_fill("kid")
	Save.set_value("coins", 99999, "survivor")
	Save.set_value("sk_kid_plane", 12, "survivor")
	Save.set_value("rune_pity", 23, "survivor")
	Runes.equip("kid", "plane", 0, "split:2")
	Runes.equip("kid", "plane", 1, "L:plane:0")
	Runes.equip("kid", "slingshot", 0, "chain:3")
	Runes.equip("kid", "candy", 0, "giant:1")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await create_timer(1.0).timeout
	var sel = current_scene
	sel._open_skills("kid")
	await create_timer(1.0).timeout
	await _save("1-skill-panel")
	sel._open_rune_slot("marbles", 0)
	await create_timer(0.4).timeout
	await _save("2-pick")
	sel.get_node("RuneUI_pick").queue_free()
	var bag = load("res://scenes/survivor/rune_ui.gd").open(sel, "bag")
	await create_timer(0.4).timeout
	await _save("3-bag")
	bag.queue_free()
	load("res://scenes/survivor/rune_ui.gd").open(sel, "odds")
	await create_timer(0.4).timeout
	await _save("4-odds")
	# 게임 안: 룬 효과와 떨어진 룬
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await _frames(5)
	var sv = current_scene
	sv.skip_intro()
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	sv.rules.weapons = {"plane": 4, "slingshot": 4, "candy": 3}
	for i in 30:
		var e = sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(i * 0.7) * (200.0 + (i % 6) * 50.0))
		e.hp = 300.0
	sv.rules.items.append({"kind": "rune", "rid": "echo:2", "pos": sv.rules.hero + Vector2(-230, 330), "age": 0.0})
	sv.rules.items.append({"kind": "rune", "rid": "L:candy:2", "pos": sv.rules.hero + Vector2(240, -360), "age": 0.0})
	sv.rules.hero += Vector2.ZERO
	await create_timer(0.5).timeout
	await _save("5-in-game")
	await create_timer(0.25).timeout
	await _save("6-in-game-b")
	sv._on_rune("L:plane:1", sv.rules.hero + Vector2(0, -60))
	await create_timer(0.3).timeout
	await _save("7-legend-pickup")
	DirAccess.remove_absolute(Save.path)
	quit(0)


func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
