extends SceneTree
## 똥건 대기 모습 연속 장면 (앞·비스듬·옆): 기본 자세 한 바퀴와 대기 개그 한 번.
## xvfb-run godot --path . --fixed-fps 60 --resolution 1280x960 -s tests/ddonggun_idle_shots.gd -- <폴더>
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const StageView := preload("res://scripts/view3d/stage_view.gd")
const YAWS := [0.0, 0.55, 1.57]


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
	v.camera.size = 12.0
	v.camera.position = Vector3(0, 2.0, 20.0)
	v.camera.rotation = Vector3(-0.12, 0, 0)
	v.camera.position = Vector3(0, 0, 0) + v.camera.basis.z * 20.0
	v.env.background_mode = Environment.BG_COLOR
	v.env.background_color = Color(0.16, 0.2, 0.24)
	v.env.glow_enabled = false
	v.sun.light_energy = 0.7
	# 한 화면에 5명씩 3줄 (시간이 흐르는 순서대로 왼쪽→오른쪽, 줄마다 보는 방향이 달라요)
	for part in ["idle", "gag"]:
		var hs: Array = []
		for c in 5:
			for r in 3:
				var h := HeroModels.make("ddonggun")
				h.position = Vector3((c - 2) * 3.15, (1 - r) * 3.9 - 1.6, 0)
				h.rotation.y = YAWS[r]
				v.add_child(h)
				var g = HeroModels.gag_of(h)
				g.speak_3d = false
				g._next = 99.0
				hs.append([h, g, c])
		# 그리는 건 마지막에만 해요 (--fixed-fps 60 이 꼭 필요해요)
		RenderingServer.render_loop_enabled = false
		for page in 2:
			var step := 0.27 if part == "idle" else 0.24
			for e in hs:
				e[0].process_mode = Node.PROCESS_MODE_INHERIT
				if page == 0:
					e[1]._next = 99.0
			if page == 0:
				for i in 40:
					await process_frame
				if part == "gag":
					for e in hs:
						e[1]._start("idle", e[1].IDLE_LEN["ddonggun"])
			# 칸마다 다른 시각에서 멈춰요
			var start := 0
			for c in 5:
				var upto := int(round((c + 1) * step * 60.0)) if page == 0 else int(round((c + 6) * step * 60.0)) - (int(round((c + 1) * step * 60.0)))
				if page == 1:
					break
				while start < upto:
					start += 1
					await process_frame
				for e in hs:
					if e[2] == c:
						e[0].process_mode = Node.PROCESS_MODE_DISABLED
			if page == 1:
				var left := int(round(5 * step * 60.0))
				for i in left:
					await process_frame
				for e in hs:
					e[0].process_mode = Node.PROCESS_MODE_DISABLED
			RenderingServer.render_loop_enabled = true
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-%d.png" % [part, page + 1]))
			RenderingServer.render_loop_enabled = false
		for e in hs:
			e[0].queue_free()
		await process_frame
	quit()
