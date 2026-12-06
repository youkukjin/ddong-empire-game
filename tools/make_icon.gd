extends SceneTree
## 앱 아이콘용 똥 왕자 그림을 찍는 도우미예요 (2026-12-01 "게임 아이콘 더 끌리게").
## 바탕 없이(투명) 왕자만 크게 찍고, 바탕·테두리는 tools/make_icon.py 가 입혀요.
## xvfb-run godot --path . -s tools/make_icon.gd -- <저장할 png>

const Prince3D := preload("res://scripts/view3d/prince_3d.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")

var out := "user://icon_prince.png"
var tense := false    ## 2번째 인자 "tense" 면 결연한 표정 + 아래서 올려다본 구도 (2026-12-06 긴박감)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	tense = args.size() > 1 and args[1] == "tense"
	_main.call_deferred()


func _main() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 0.95, 0.9)
	env.environment.ambient_light_energy = 0.55
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 1.1
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -140, 0)
	fill.light_energy = 0.35
	world.add_child(fill)

	var p := Prince3D.new()
	p.turn_deg = 0.0
	world.add_child(p)
	await process_frame
	await process_frame
	p.process_mode = Node.PROCESS_MODE_DISABLED
	_cute_face(p)
	for c in p.get_children():
		if c is MeshInstance3D and c.mesh is CylinderMesh and c.position.y < 0.05:
			c.visible = false        # 바닥 그림자는 빼요

	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0.05, 1.25, 7.0)
	var aim := Vector3(0.05, 1.15, 0)
	if tense:
		cam.position = Vector3(0.3, 0.45, 6.6)    # 아래서 올려다봐서 우뚝 서 보이게
		aim = Vector3(0.0, 1.4, 0)
	world.add_child(cam)
	cam.look_at(aim)
	cam.current = true

	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	quit(0)


## 아이콘에서는 웃는 얼굴로: 눈을 키우고, 볼터치, 활짝 웃는 입 (게임 속 왕자는 그대로)
func _cute_face(p: Node3D) -> void:
	var body: Node3D = p._body
	for c in body.get_children():
		if not (c is Node3D):
			continue
		var y: float = c.position.y
		if c.get_child_count() == 3 and absf(y - 1.04) < 0.01:
			c.scale = Vector3.ONE * 1.45     # 눈
			c.position.y = 1.06
		elif c is MeshInstance3D and absf(y - 1.24) < 0.01:
			c.rotation.z = -signf(c.position.x) * 0.18   # 눈썹은 살짝 올려 씩씩하게
			c.position.y = 1.33
			if tense:
				c.rotation.z = signf(c.position.x) * 0.42    # 안쪽이 내려간 결연한 눈썹
				c.position.y = 1.27
				c.scale = Vector3(1.25, 1.7, 1.0)
		elif c is MeshInstance3D and absf(y - 0.84) < 0.01 and c.position.z > 0.6:
			c.visible = false                # 꽉 다문 입은 숨겨요
	if tense:
		body.add_child(_half_disc(0.2, 0.19, Color(0.25, 0.06, 0.05), Vector3(0, 0.9, 0.64)))   # 으아앗! 외치는 입
		body.add_child(_half_disc(0.11, 0.07, Color(0.95, 0.38, 0.42), Vector3(0, 0.77, 0.645), true))
		return
	Kit.blush(body, Vector3(-0.42, 0.86, 0.5), 0.1)
	Kit.blush(body, Vector3(0.42, 0.86, 0.5), 0.1)
	# 활짝 웃는 입: 아래로 둥근 반달 (진한 입 안 + 빨간 혀)
	body.add_child(_half_disc(0.17, 0.15, Color(0.25, 0.06, 0.05), Vector3(0, 0.88, 0.64)))
	body.add_child(_half_disc(0.09, 0.06, Color(0.95, 0.38, 0.42), Vector3(0, 0.77, 0.645), true))


## 아래로 볼록한 반달 판 (앞을 봐요). flip 이면 위로 볼록 (혀)
func _half_disc(rx: float, ry: float, col: Color, pos: Vector3, flip := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for i in n:
		var a0 := PI * i / n
		var a1 := PI * (i + 1) / n
		var sg := 1.0 if flip else -1.0
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(cos(a1) * rx, sg * sin(a1) * ry, 0))
		st.add_vertex(Vector3(cos(a0) * rx, sg * sin(a0) * ry, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = pos
	return mi
