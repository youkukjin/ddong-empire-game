extends SceneTree
## 서바이버 6·7번 무대 화면 캡처 (창 모드, xvfb):
## xvfb-run godot --path . -s tests/stage67_shots.gd -- <저장할 폴더>
## 무대 고르기 화면, 무대 플레이, 5분 똥 드래곤 보스를 PNG로 저장해요.

const Save := preload("res://scripts/save_data.gd")

var out := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://shot67_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("stages_open", 7, "survivor")
	_main.call_deferred()


func _main() -> void:
	for st in [5, 6]:
		Save.set_survivor_stage(st)
		await _open("res://scenes/title/chapter_select.tscn", 20)
		await _save("무대%d-고르기" % (st + 1))
		var sv := await _open("res://scenes/survivor/survivor.tscn", 5)
		await _save("무대%d-설명" % (st + 1))
		sv.skip_intro()
		sv.rules.weapons = {"sword": 3, "chain": 2, "bomb": 2}
		sv.rules.time = 200.0
		sv.rules.hp = 99999.0
		sv.rules.max_hp = 99999.0
		for i in 70:
			sv.rules.spawn_enemy(["warrior", "runner", "brute"][i % 3], sv.rules.hero + Vector2.from_angle(i * 0.7) * (220.0 + (i % 9) * 60.0))
		await create_timer(1.2).timeout
		await _save("무대%d-플레이" % (st + 1))
		sv.rules.enemies.clear()
		sv.rules.boss_spawned = true
		sv.rules.time = 301.0
		var d: Dictionary = sv.rules.spawn_enemy("demon", sv.rules.hero + Vector2(0, -330))
		d.dash = 99.0
		sv.rules.spawn_enemy("captain", sv.rules.hero + Vector2(-280, 150))
		await create_timer(1.0).timeout
		await _save("무대%d-드래곤" % (st + 1))
		sv.rules.hp = 99999.0
	quit()


func _open(path: String, wait: int) -> Node:
	paused = false
	change_scene_to_file(path)
	await _frames(wait)
	return current_scene


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("saved ", name)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
