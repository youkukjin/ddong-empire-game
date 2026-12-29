extends SceneTree
## 서바이버 전투 화면 글씨 겹침 확인 (2026-12-17 오빠 "근육 게이지와 정보 글씨 겹침").
## 똥건 + 보스 + 궁합 + 폭풍 + 정보 펼침 상태를 긴 폰·짧은 폰으로 찍어요.
## xvfb-run godot --path . --resolution 720x1560 -s tests/hud_overlap_shots.gd -- <폴더> <이름>

const Save := preload("res://scripts/save_data.gd")

var out := "user://hud"
var tag := "x"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		tag = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://hud_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("hud_info_open", true, "display")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero("ddonggun")
	sv.rules.time = 200.0
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	sv.rules.muscle_gauge = 0.7
	sv.rules.dmg_by = {"dumbbell": 1796.0, "charge": 942.0, "fly": 614.0, "fart": 457.0}
	sv.rules.spawn_enemy("demon", sv.rules.hero + Vector2(0, -300))
	sv.affinity_label.text = "궁합 좋음! 강해요 +1"
	sv.affinity_label.visible = true
	sv.storm_label.text = "똥폭풍 1단계"
	sv.storm_label.visible = true
	await create_timer(0.8).timeout
	sv.storm_label.visible = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(tag + ".png"))
	var rects := {}
	for n in ["muscle_bar", "dmg_label", "skills_label", "_info_btn", "affinity_label", "storm_label", "best_label", "boss_label", "boss_bar", "god_button"]:
		rects[n] = (sv.get(n) as Control).get_global_rect()
	var bad := 0
	for pair in [["muscle_bar", "dmg_label"], ["muscle_bar", "skills_label"], ["dmg_label", "skills_label"], ["skills_label", "_info_btn"], ["affinity_label", "boss_label"], ["storm_label", "boss_label"], ["best_label", "storm_label"], ["best_label", "boss_label"]]:
		if (rects[pair[0]] as Rect2).intersects(rects[pair[1]]):
			print("겹침! ", pair, rects[pair[0]], rects[pair[1]])
			bad += 1
	print(tag, " view ", root.get_visible_rect().size, " info_btn ", rects["_info_btn"], " bad=", bad)
	quit(1 if bad > 0 else 0)
