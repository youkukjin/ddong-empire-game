extends SceneTree
## 똥건 대기 모습을 진짜 화면에서: 캐릭터 고르기와 서바이버(가만히 서 있기), 기본 자세와 헛스윙 개그.
## xvfb-run godot --path . --fixed-fps 60 --resolution 720x1280 -s tests/ddonggun_idle_screens.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
var out := ""


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	seed(5)
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://ddonggun_idle.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("hero_ddonggun", true, "survivor")
	Save.set_survivor_hero("ddonggun")
	# 그리는 건 찍을 때만 해요 (--fixed-fps 60 이 꼭 필요해요)
	RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	await _frames(20)
	var sc = current_scene
	sc._scroll.scroll_horizontal = 720 * sc.Rules.HEROES.keys().find("ddonggun")
	await _frames(60)
	await _shoot("고르기", _find(sc._ring))
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await _frames(5)
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("ddonggun")
	sv.rules.weapons = {}
	await _frames(60)
	await _shoot("게임", _find(sv), sv)
	DirAccess.remove_absolute(Save.path)
	quit()


func _find(n: Node) -> Node3D:
	if n.get("_arm_r") != null and n.get("_body") != null:
		return n
	for c in n.get_children(true):
		var r := _find(c)
		if r:
			return r
	return null


func _shoot(n: String, hero: Node3D, sv = null) -> void:
	var g = HeroModels.gag_of(hero)
	g._next = 99.0
	for i in 2:
		await _frames(50, sv)
		await _save("%s-기본%d" % [n, i + 1])
	g._start("idle", g.IDLE_LEN["ddonggun"])
	for i in 4:
		await _frames([50, 18, 18, 48][i], sv)
		await _save("%s-개그%d" % [n, i + 1])


func _frames(c: int, sv = null) -> void:
	for i in c:
		if sv:
			sv.rules.enemies.clear()
			sv.rules.hp = sv.rules.max_hp
		await process_frame


func _save(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	RenderingServer.render_loop_enabled = false
