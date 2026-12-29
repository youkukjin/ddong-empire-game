extends SceneTree
## 똥건 '쓰는 근육이 커진다!' 실제 게임 화면 (2026-12-29): 단계별 전투 화면, 커지는 순간, 결과 창
## xvfb-run godot --path . --resolution 720x1280 -s tests/ddonggun_muscle_game_shots.gd -- <저장할 폴더> [ko|en|ja]
const Save := preload("res://scripts/save_data.gd")
const I18n := preload("res://scripts/i18n.gd")
var out := "user://ddonggun_muscle"
var lang := "ko"
var sv


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	if a.size() > 1:
		lang = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://muscle_shots.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	I18n.set_lang(lang)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("ddonggun")
	sv.rules.weapons = {"barbell": 3, "pushup": 2}
	sv.rules.max_hp = 9999.0
	sv.rules.hp = 9999.0
	var steps := [{}, {"arm": 1}, {"arm": 1, "leg": 1}, {"arm": 2, "leg": 1, "belly": 1}, {"arm": 3, "leg": 2, "belly": 1, "head": 1}, {"arm": 3, "leg": 3, "belly": 3, "head": 3}]
	for i in steps.size():
		sv.rules.muscle_lv = {"arm": 0, "leg": 0, "belly": 0, "head": 0}
		sv.rules.muscle_lv.merge(steps[i], true)
		sv.rules.muscle_gauge = 0.6
		for k in 6:
			sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(k * 1.05) * 300.0)
		await _wait(1.3)
		await _save("game-%d" % i)
	# 커지는 순간
	sv.rules.muscle_lv = {"arm": 1, "leg": 0, "belly": 0, "head": 0}
	await _wait(1.0)
	sv.rules.muscle_use = {"arm": 99.0, "leg": 0.0, "belly": 0.0, "head": 0.0}
	sv.rules.muscle_gauge = 0.0
	var ev := []
	sv.rules._muscle_fill(sv.rules.muscle_need(), ev)
	for e in ev:
		sv._on_event(e)
	await _wait(0.12)
	await _save("grow")
	sv.rules.muscle_lv = {"arm": 3, "leg": 1, "belly": 1, "head": 0}
	sv.rules.kills = 640
	sv.rules.time = 250.0
	sv.rules.hp = 0.0
	sv.rules.revived = true
	sv._ulv_shown = true    # 사용자 레벨 축하 창이 가리지 않게
	sv._finish(false)
	await create_timer(3.2).timeout
	await _save("result")
	quit(0)


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		sv.rules.xp = 0
		sv.rules.facing = Vector2(0.25, 1.0).normalized()    # 얼굴이 보이게
		await process_frame


func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(lang + "-" + n + ".png"))
	print("saved ", n)
