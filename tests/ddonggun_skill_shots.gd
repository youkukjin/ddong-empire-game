extends SceneTree
## 똥건 스킬 3D 연출 캡처 (창 모드)
## xvfb-run godot --path . -s tests/ddonggun_skill_shots.gd -- <저장할 폴더> <headbutt|tackle|pushup>
const Save := preload("res://scripts/save_data.gd")
var out := "user://ddonggun_skill_shots"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	_main.call_deferred()

var args := PackedStringArray()

func _main() -> void:
	args = OS.get_cmdline_user_args()
	Save.path = "user://ddonggun_skill_save.cfg"
	DirAccess.remove_absolute(Save.path)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("ddonggun")
	sv.rules.level = 90
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	for skill in [args[1] if args.size() > 1 else "headbutt"]:
		sv.rules.weapons = {skill: 4}
		for e in sv.rules.enemies.duplicate():
			sv.rules.enemies.erase(e)
		for i in 14:
			sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(i * 0.45) * (90.0 + (i % 4) * 50.0))
		sv.rules._cd = {}
		for t in [0.1, 0.1, 0.12]:
			await _wait(sv, t)
			await _save("%s-%d" % [skill, int(Time.get_ticks_msec() % 100000)])
		for i in 20:
			await _wait(sv, 0.12)
	DirAccess.remove_absolute(Save.path)
	quit(0)

func _wait(sv, sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		sv.rules.xp = 0
		_clear(sv)
		await process_frame

func _clear(sv) -> void:
	while not sv.rules.choices.is_empty():
		sv.rules.choose(0)
	sv.rules.weapons = {"headbutt": 4} if false else sv.rules.weapons

func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)
