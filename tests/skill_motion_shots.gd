extends SceneTree
## 스킬 하나를 연속 장면으로 찍어 한 장에 이어 붙여요 (움직임·사라짐이 부드러운지 확인, 창 모드).
## godot --path . --fixed-fps 30 --resolution 720x1280 -s tests/skill_motion_shots.gd -- <폴더> <영웅:스킬> [영웅:스킬...]

const Save := preload("res://scripts/save_data.gd")
const FRAMES := 10
const CROP := Rect2i(110, 380, 500, 500)

var out := "user://motion"
var list: Array = []
var evo := false    # 마지막에 evo를 붙이면 진화한 모습으로 찍어요


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	for i in range(1, args.size()):
		if args[i] == "evo":
			evo = true
		else:
			list.append(args[i].split(":"))
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://motion_%d.cfg" % OS.get_process_id()
	_main.call_deferred()


func _main() -> void:
	for p in list:
		await _one(p[0], p[1])
	DirAccess.remove_absolute(Save.path)
	quit(0)


func _one(h: String, w: String) -> void:
	paused = false
	RenderingServer.render_loop_enabled = false    # 기다리는 동안은 안 그려요 (빨리 찍기, --fixed-fps 필요. GPU 파티클을 쓰면 빼기)
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 5:
		await process_frame
	var sv := current_scene
	sv.skip_intro()
	seed(7)
	sv.rules.set_hero(h)
	sv.rules.weapons = {}
	for i in 70:    # 시작 글자가 사라진 다음에 찍어요
		await process_frame
	sv.rules.time = 30.0
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	for i in 20:
		var e: Dictionary = sv.rules.spawn_enemy(["warrior", "runner", "brute"][i % 3], sv.rules.hero + Vector2.from_angle(i * 0.9) * (150.0 + (i % 5) * 50.0))
		e.hp = 99999.0
		e.max_hp = 99999.0
	sv.rules.weapons = {w: 3}
	if evo:
		sv.rules.evolved = {w: true}
	# 스킬이 처음 나가는 순간까지 기다려요
	for i in 90:
		await process_frame
		if not sv.view3d._fx.is_empty() or not sv.rules.shots.is_empty():
			break
	RenderingServer.render_loop_enabled = true
	await process_frame
	var strip := Image.create(CROP.size.x * FRAMES / 2, CROP.size.y * 2, false, Image.FORMAT_RGB8)
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		strip.blit_rect(img, CROP, Vector2i((i % (FRAMES / 2)) * CROP.size.x, (i / (FRAMES / 2)) * CROP.size.y))
		await process_frame
		await process_frame
	strip.save_png(out.path_join("%s-%s.png" % [h, w]))
