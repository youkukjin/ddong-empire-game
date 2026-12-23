extends SceneTree
## 영웅 8명을 한 줄로 세우고 대기·걷기·대기 개그를 연속 장면으로 찍어요 (창 모드).
## godot --path . --fixed-fps 60 --resolution 1280x240 -s tests/hero_motion_shots.gd -- <폴더>
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const StageView := preload("res://scripts/view3d/stage_view.gd")
const HEROES := ["prince", "kid", "runny", "gassy", "icy", "rock", "ddonggun", "ddongyeon"]


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	seed(5)
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var v := StageView.new()
	root.add_child(v)
	v.setup(Color(0.3, 0.45, 0.6), Color(0.6, 0.7, 0.8), Color(0.7, 0.7, 0.8))
	v.fx_layer.visible = false
	v.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.camera.size = 3.6
	v.camera.position = Vector3(0, 4.0, 8.0)
	v.camera.look_at(Vector3(0, 0.95, 0))
	v.env.background_mode = Environment.BG_COLOR
	v.env.background_color = Color(0.16, 0.2, 0.24)
	v.env.glow_enabled = false
	v.sun.light_energy = 0.7
	var hs: Array = []
	for i in HEROES.size():
		var h := HeroModels.make(HEROES[i])
		h.position.x = (i - 3.5) * 2.35
		h.rotation.y = 0.55
		v.add_child(h)
		var g = HeroModels.gag_of(h)
		g.speak_3d = false
		hs.append(g)
	for part in [["idle", false, 9], ["walk", true, 5], ["gag", false, 18]]:
		for g in hs:
			g.moving = part[1]
			g._next = 99.0
			g._move_t = 0.0
		for i in 40:
			await process_frame
		if part[0] == "gag":
			for g in hs:
				g._start("idle", g.IDLE_LEN[g.id])
		var strip: Image
		for i in 8:
			for k in int(part[2]):
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if strip == null:
				strip = Image.create(img.get_width(), img.get_height() * 8, false, Image.FORMAT_RGB8)
			strip.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(0, i * img.get_height()))
		strip.save_png(out.path_join(part[0] + ".png"))
	quit()
