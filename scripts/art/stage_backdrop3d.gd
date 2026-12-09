extends Node3D
## 무대 고르기 위쪽 칸의 3D 배경 (2026-12-09 주인님 "뒷 무대 3D 배경 이쁘게").
## 고른 무대의 땅색·장식(서바이버 무대 장애물 그림 그대로)·하늘 꾸밈을 똥 뒤에 세워요.
## 쓰는 법: add_child(StageBackdrop3D.new(stage_idx)). 하늘색은 sky_color(stage_idx)로 환경 배경에 써요.

const Kit := preload("res://scripts/view3d/kit3d.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const View3D := preload("res://scenes/survivor/view3d_survivor.gd")

var _i := 0


static func sky_color(i: int) -> Color:
	var st: Dictionary = Rules.STAGES[clampi(i, 0, Rules.STAGES.size() - 1)]
	return (st.fog as Color).lightened(0.3)


func _init(stage_idx := 0) -> void:
	_i = clampi(stage_idx, 0, Rules.STAGES.size() - 1)


func _ready() -> void:
	var st: Dictionary = Rules.STAGES[_i]
	var ground: Color = st.ground
	var wall: Color = st.wall
	# 땅: 크게 둥근 바닥 + 가운데 밝은 원(똥이 서는 자리)
	Kit.cylinder(self, 14.0, 14.0, 0.2, ground, Vector3(0, -0.12, -3.0), 0.0, false)
	Kit.cylinder(self, 2.2, 2.2, 0.06, ground.lightened(0.12), Vector3(0, -0.01, 0.0), 0.0, false)
	_far(st, wall)
	_props(st)
	_sky(st)


## 먼 풍경: 성벽 / 산 / 동굴 벽 같은 큰 덩어리
func _far(st: Dictionary, wall: Color) -> void:
	var props := String(st.props)
	if props == "yard" or props == "shadow":
		# 성벽 + 톱니 + 횃불
		Kit.box(self, Vector3(22, 4.2, 1.4), wall.darkened(0.1), Vector3(0, 2.0, -9.0))
		for k in 13:
			Kit.box(self, Vector3(0.9, 0.7, 1.4), wall.darkened(0.05), Vector3(-10.5 + k * 1.75, 4.55, -9.0))
		for tx in [-6.0, -2.0, 2.0, 6.0]:
			Kit.torch(self, Vector3(tx, 2.4, -8.1), 1.4)
		for tx in [-8.0, 8.0]:  # 탑
			Kit.cylinder(self, 1.2, 1.4, 6.5, wall.lightened(0.05), Vector3(tx, 3.2, -9.5))
			Kit.spike(self, 1.5, 2.0, Color(0.75, 0.2, 0.25) if props == "yard" else Color(0.5, 0.25, 0.75), Vector3(tx, 6.4, -9.5), Vector3.UP)
		return
	# 그 밖의 무대: 겹겹이 먼 산·바위 덩어리
	var peak: Color = wall.lightened(0.1)
	match props:
		"cloud": peak = Color(1, 1, 1)
		"space": peak = Color(0.4, 0.38, 0.55)
		"ice": peak = Color(0.85, 0.95, 1.0)
		"altar": peak = Color(1, 0.85, 0.4)
	for k in 9:
		var x := -11.0 + k * 2.75
		var h := 3.0 + float((k * 7) % 5) * 1.1
		var c := peak.darkened(0.05 * (k % 3))
		if props == "cloud":
			Kit.sphere(self, 1.8 + (k % 3) * 0.5, c, Vector3(x, 0.8 + (k % 2) * 0.5, -9.0 - (k % 3)), Vector3(1.4, 0.8, 1))
		else:
			Kit.spike(self, 2.0 + (k % 3) * 0.4, h, c, Vector3(x, 0.0, -9.5 - (k % 2) * 1.5), Vector3.UP)
	if props == "lava":
		for k in 3:
			Kit.spike(self, 0.45, 1.8, Color(1, 0.45, 0.1), Vector3(-5.0 + k * 5.0, 3.2 + k % 2, -9.0), Vector3.UP, false).material_override = Kit.mat(Color(1, 0.45, 0.1), 2.0)


## 무대 장애물 그림을 그대로 빌려 똥 뒤와 양옆에 세워요
func _props(st: Dictionary) -> void:
	var style := String(st.props)
	var spots := [
		[-5.2, -2.2, 3], [5.0, -2.8, 3], [-3.2, -5.0, 2], [3.4, -5.4, 2], [-6.6, -5.8, 0],
		[6.4, -6.2, 1], [-1.4, -7.0, 1], [1.2, -7.4, 0], [-4.6, -3.4, 0], [4.4, -4.0, 1],
	]
	if style == "yard":
		for s in spots:
			var p := Vector3(s[0], 0, s[1])
			match int(s[2]):
				0:
					Kit.cylinder(self, 0.32, 0.36, 0.8, Color(0.32, 0.2, 0.12), p + Vector3(0, 0.4, 0))
					Kit.torus(self, 0.32, 0.4, Color(0.3, 0.3, 0.32), p + Vector3(0, 0.6, 0))
				1:
					Kit.cylinder(self, 0.05, 0.05, 2.6, Color(0.35, 0.22, 0.12), p + Vector3(0, 1.3, 0))
					Kit.box(self, Vector3(0.9, 0.55, 0.04), Color(0.85, 0.12, 0.12), p + Vector3(0.47, 2.25, 0))
				2:
					Kit.cylinder(self, 0.4, 0.5, 1.6, Color(0.5, 0.47, 0.52), p + Vector3(0, 0.8, 0))
					Kit.box(self, Vector3(1.1, 0.25, 1.1), Color(0.4, 0.37, 0.42), p + Vector3(0, 1.7, 0))
				_:
					Kit.torus(self, 0.6, 0.9, Color(0.5, 0.47, 0.52), p + Vector3(0, 0.3, 0))
					Kit.cylinder(self, 0.66, 0.66, 0.05, Color(0.15, 0.3, 0.6), p + Vector3(0, 0.12, 0), 0.0, false)
		return
	# 서바이버 화면 그림 만드는 함수를 빌려요 (나무에 넣지 않은 껍데기로 만든 뒤 자식만 옮김)
	Rules.current_stage = _i
	var v := View3D.new()
	for s in spots:
		v._stage_prop(style, int(s[2]), Vector3(s[0], 0, s[1]), {"rot": 0.3, "red": true})
	for c in v.get_children():
		v.remove_child(c)
		add_child(c)
	v.free()


## 하늘 꾸밈: 별·달·눈송이·번개 구슬 같은 작은 빛
func _sky(st: Dictionary) -> void:
	var props := String(st.props)
	match props:
		"space":
			for k in 40:
				Kit.sphere(self, 0.07, Color(1, 0.96, 0.7), Vector3(-9 + fmod(k * 4.7, 18.0), 1.5 + fmod(k * 2.3, 6.0), -10.0), Vector3.ONE, 2.0, false)
			Kit.sphere(self, 1.4, Color(0.95, 0.6, 0.3), Vector3(5.5, 5.0, -10.5), Vector3.ONE, 0.3)
			var rg := Kit.torus(self, 1.9, 2.2, Color(1, 0.88, 0.55), Vector3(5.5, 5.0, -10.5), 0.6, false)
			rg.rotation.z = 0.35
		"ice":
			for k in 30:
				Kit.sphere(self, 0.06, Color.WHITE, Vector3(-8 + fmod(k * 3.7, 16.0), 0.5 + fmod(k * 1.9, 6.0), -4.0 - fmod(k * 1.3, 4.0)), Vector3.ONE, 1.0, false)
		"lava":
			for k in 16:
				Kit.sphere(self, 0.08, Color(1, 0.6, 0.15), Vector3(-8 + fmod(k * 3.3, 16.0), 0.8 + fmod(k * 2.1, 5.0), -3.0 - fmod(k * 1.7, 5.0)), Vector3.ONE, 2.5, false)
		"altar":
			Kit.sphere(self, 1.2, Color(1, 0.9, 0.4), Vector3(0, 5.2, -10.5), Vector3.ONE, 2.0, false)
		"cloud":
			var rainbow := [Color(1, 0.35, 0.35), Color(1, 0.7, 0.25), Color(1, 0.95, 0.35), Color(0.4, 0.85, 0.4), Color(0.35, 0.6, 1.0), Color(0.65, 0.4, 0.95)]
			for k in rainbow.size():
				var ring := Kit.torus(self, 5.0 - k * 0.3, 5.3 - k * 0.3, rainbow[k], Vector3(0, 0.0, -10.5), 0.3, false)
				ring.rotation.x = PI / 2.0
		"shadow", "lair", "nest":
			Kit.sphere(self, 1.1, Color(0.9, 0.85, 1.0) if props != "nest" else Color(1, 0.8, 0.5), Vector3(-6.0, 5.6, -10.5), Vector3.ONE, 1.4, false)
