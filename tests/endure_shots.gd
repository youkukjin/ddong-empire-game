extends SceneTree
## 똥건 "참았다가 한 방!" 실제 게임에서 움직이는 모습 (연속 장면 저장).
## xvfb-run godot --path . --fixed-fps 60 --resolution 720x1280 -s tests/endure_shots.gd -- <폴더> [close] [bot]
const Save := preload("res://scripts/save_data.gd")


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	seed(11)
	var a := OS.get_cmdline_user_args()
	var close := a.has("close")
	DirAccess.make_dir_recursive_absolute(a[0])
	RenderingServer.render_loop_enabled = false
	Save.path = "user://endure_shots%s.cfg" % ("_c" if close else "")
	DirAccess.remove_absolute(Save.path)
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("hero_ddonggun", true, "survivor")
	Save.set_survivor_hero("ddonggun")
	load("res://scripts/i18n.gd").set_lang("ko")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	var r = sv.rules
	r.set_hero("ddonggun")
	r.weapons = {}
	r.level = 12
	for i in 60:
		r.enemies.clear()
		await process_frame
	if close:
		for c in sv.find_children("*", "CanvasLayer", true, false):
			c.visible = false
	for i in 26:
		var p := Vector2.from_angle(PI / 2 + sin(i * 2.4) * (0.75 if i % 4 else 2.6)) * (215.0 + 13.0 * i)
		r.spawn_enemy("runner" if i % 3 == 0 else "warrior", r.hero + p)
	for e in r.enemies:
		e.speed = 46.0
		e.hp = 60.0
	r.endure = 0.42
	var n := 0
	for f in 350:
		r.hp = r.max_hp
		r.xp = 0
		var goal := 0.42 if f < 50 else (0.56 if f < 120 else (0.86 if f < 205 else 1.0))    # 보여 주려고 빨리 채워요
		r.endure = maxf(minf(r.endure, goal), goal) if f <= 206 else r.endure
		while not r.choices.is_empty():
			r.choose(0)
		sv.move = Vector2(0.1, 0.4) if f < 60 else Vector2.ZERO
		if close:
			sv.view3d.camera.position = sv.view3d.hero3 + Vector3(0.6, 2.9, 5.4)
			sv.view3d.camera.look_at(sv.view3d.hero3 + Vector3(0.6, 0.7, 0))
		var shot := f > 20 and f % 4 == 0
		if shot:
			RenderingServer.render_loop_enabled = true
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%03d.png" % [a[0], n])
			n += 1
			RenderingServer.render_loop_enabled = false
		else:
			await process_frame
	DirAccess.remove_absolute(Save.path)
	quit()
