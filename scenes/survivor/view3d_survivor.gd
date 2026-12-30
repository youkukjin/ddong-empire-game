extends "res://scripts/view3d/stage_view.gd"
const PowerSaver := preload("res://scripts/power_saver.gd")
const I18n := preload("res://scripts/i18n.gd")
## 서바이버 3D 무대 (제안): 5장 성 안 마당을 위에서 비스듬히 내려다봐요.
## 카메라가 왕자를 따라가요. 마당 1픽셀 = 3D K 단위.
## 적은 많아서 MultiMesh로 한꺼번에 그려요 (휴대폰에서도 가볍게).

const Dragon3D := preload("res://scripts/view3d/dragon_3d.gd")
const Mutant3D := preload("res://scripts/view3d/mutant_3d.gd")
const Octo3D := preload("res://scripts/view3d/octo_3d.gd")
const Kit := preload("res://scripts/view3d/kit3d.gd")
const PetModels := preload("res://scripts/view3d/pet_models.gd")
const Prince3D := preload("res://scripts/view3d/prince_3d.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")
const Icon3D := preload("res://scenes/survivor/icon3d.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Gags := preload("res://scripts/gags.gd")
const EndureBlow := preload("res://scenes/survivor/endure_blow.gd")
const SkillFx := preload("res://scenes/survivor/skill_fx.gd")
const Save := preload("res://scripts/save_data.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const ComboFx := preload("res://scripts/view3d/combo_fx.gd")
const K := 0.01
const CAM_DIST := 9.6
const POOP := Color(0.56, 0.33, 0.15)
const STEEL := Color(0.62, 0.66, 0.74)
const STONE := Color(0.4, 0.36, 0.4)
const CAPE := Color(0.42, 0.12, 0.62)
const HORN_RED := Color(0.95, 0.12, 0.1)
const MAX_INST := 160

## 똥마다 겹치는 무기도 생김새·색·소리 글자가 달라요 (2026-11-28 사용자: "이름만 다르고 임팩트며 다 똑같잖아")
## main: 터지는 색, word: 터질 때 글자, debris: 튀는 조각 색
const HERO_FX := {
	"kid": {"main": Color(0.35, 0.7, 1.0), "word": "퐁!", "debris": Color(0.6, 0.85, 1.0), "beam": "쭈욱!", "swing": Color(1, 0.7, 0.85)},
	"runny": {"main": Color(0.72, 0.5, 0.16), "word": "철퍽!", "debris": Color(0.55, 0.38, 0.12), "beam": "쭈와악!", "swing": Color(0.9, 0.75, 0.4)},
	"gassy": {"main": Color(0.55, 0.9, 0.3), "word": "뿡!", "debris": Color(0.6, 0.85, 0.35), "beam": "뿌우웅!", "swing": Color(0.7, 1, 0.5)},
	"icy": {"main": Color(0.7, 0.93, 1.0), "word": "꽁!", "debris": Color(0.85, 0.97, 1.0), "beam": "쨍!", "swing": Color(0.75, 0.95, 1.0)},
	"rock": {"main": Color(0.62, 0.56, 0.5), "word": "쿵!", "debris": Color(0.5, 0.45, 0.4), "beam": "콰광!", "swing": Color(0.75, 0.7, 0.65)},
}
var _hero_fx := {}
var _hero_id := "prince"
const PUDDLE_COL := {"kid": Color(0.45, 0.36, 0.25, 0.7), "runny": Color(0.75, 0.55, 0.15, 0.7), "rock": Color(0.85, 0.75, 0.5, 0.75)}

var stage: Node2D
var prince3d: Node3D
var hero3 := Vector3.ZERO

# 적 그리기: 이름 -> MultiMeshInstance3D
var _mm := {}
var _bosses := {}               # 적 id -> Node3D
var _gems: MultiMeshInstance3D
var _balls: Array[Node3D] = []
var _flies: Array[Node3D] = []
var _bombs: Array[Node3D] = []
var _shots: MultiMeshInstance3D
var _shot_trail := 0.0
var _streaks: MultiMeshInstance3D     # 날아가는 스킬 뒤로 매끈하게 이어지는 꼬리
var _rocks: MultiMeshInstance3D       # 굴러가는 바위: 울퉁불퉁 각진 돌
var _boomers: MultiMeshInstance3D
var _halos: MultiMeshInstance3D       # 날아가는 스킬 둘레의 빛무리 (어지러운 바닥 위에서도 잘 보이게)
var _trail_acc := 0.0
var _puddles: Array[Node3D] = []
var _cloud: MeshInstance3D
var _cloud_ring: MeshInstance3D
var _cloud_puffs: Array[MeshInstance3D] = []
const CLOUD_RING := 16
const CLOUD_TOP := 0
var _items: Array[Node3D] = []
var _item_kinds: Array[String] = []
var _fx: Array = []             # {"node", "life", "max", "kind"}
var _swing_left := 0.0
# 스킬 몸동작 (2026-12-22 오빠 "스킬 사용시 부드럽게 움직이고"): 영웅 8명 모두 스킬을 쓸 때 용수철처럼
# 쓱 내밀었다가 출렁이며 돌아와요. 연달아 써도 처음 자세로 뚝 끊기지 않고 힘이 이어져요.
# x = 스킬 쪽으로 기울기, y = 길쭉(+)·납작(-), z = 스킬 쪽으로 나간 거리
var _cast_p := Vector3.ZERO
var _cast_v := Vector3.ZERO
var _cast_dir := Vector3(0, 0, 1)
var _cast_frame := -1
var _yaw := 0.0
var _size := 0.62
const CAST_FEEL := {    # [빳빳함, 출렁임을 잡는 힘, 동작 크기]: 쪼꼬미는 통통, 우직돌은 묵직
	"prince": [230.0, 19.0, 1.0], "kid": [260.0, 14.0, 1.15], "runny": [340.0, 20.0, 1.0], "gassy": [170.0, 13.0, 1.15],
	"icy": [280.0, 21.0, 0.9], "rock": [150.0, 17.0, 0.9], "ddonggun": [220.0, 18.0, 1.0], "ddongyeon": [150.0, 12.0, 1.0]}
# 똥건 스킬 몸동작(2026-12-17 오빠 "스킬 임팩트와 안 비슷해"): 박치기·어깨치기·팔굽혀를 이름대로 몸으로 보여 줘요
var _act := ""
var _act_t := 0.0
var _act_dur := 0.5
var _act_dir := Vector3.ZERO
var _act_reach := 0.0
var _face3 := Vector3(0, 0, 1)
var _ground: MeshInstance3D
var _t := 0.0


var ST: Dictionary = Rules.STAGES[0]     # 지금 무대 (바닥, 벽, 장식, 적 색)


func _init() -> void:
	ST = Rules.STAGES[Rules.current_stage]
	shake_scale = 0.5    # 2026-11-29 사용자: "화면이 너무 많이 흔들리네 살짝 줄여줘"
	comic_scale = 0.55    # 2026-11-28 사용자: "임팩트 글자 크기가 너무 커"
	pitch_deg = 46.0   # 너무 위에서 보면 얼굴이 안 보여요 (2026-11-28 사용자: "더 캐릭 잘 보이게 낮춰")
	fov_deg = 40.0


func _ready() -> void:
	setup(Color(0.08, 0.03, 0.1), Color(0.4, 0.1, 0.12), Color(0.6, 0.55, 0.7), Color(1, 0.92, 0.85), 1.0)
	sun.rotation_degrees = Vector3(-60, -30, 0)
	sun.directional_shadow_max_distance = 30.0
	var fog_col: Color = ST.fog
	if Save.survivor_hell():    # 지옥: 하늘과 안개가 검붉은 불꽃 색 (2026-12-13)
		fog_col = fog_col.lerp(Color(0.55, 0.06, 0.12), 0.55)
	env.background_mode = Environment.BG_COLOR
	env.background_color = fog_col.darkened(0.15)
	# 멀리 위쪽은 어둑한 안개로 (적이 갑자기 나타나 보이지 않게)
	env.fog_enabled = true
	env.fog_light_color = fog_col
	env.fog_density = 0.045
	env.fog_sky_affect = 0.0
	_build_yard()
	prince3d = HeroModels.make("prince")
	prince3d.scale = Vector3.ONE * 0.62
	add_child(prince3d)
	_build_hero_mark()
	_build_enemy_meshes()
	var gem_mesh := SphereMesh.new()    # 경험치는 반짝이는 다이아몬드 모양 (구슬 무기와 헷갈리지 않게)
	gem_mesh.radial_segments = 4
	gem_mesh.rings = 2
	_gems = _multimesh(gem_mesh, _vertex_color_mat(true), false)
	_shots = _multimesh(SphereMesh.new(), _vertex_color_mat(), true)    # 빛을 받는 입체 공 (2026-11-29 사용자: "스킬 나갈 때 3D 색을")
	_rocks = _multimesh(SkillFx.mesh("rock"), _vertex_color_mat(), true)
	_boomers = _multimesh(_boomerang_mesh(), _vertex_color_mat(), true)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.vertex_color_use_as_albedo = true
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.no_depth_test = false
	var halo_mesh := SphereMesh.new()
	halo_mesh.radial_segments = 16
	halo_mesh.rings = 8
	_halos = _multimesh(halo_mesh, halo_mat, false)
	for look in ["plane", "drop", "plunger", "bean", "shard", "flake", "pebble", "candy", "tornado", "balloon", "poopshot", "saberwave", "star", "barbell", "snow", "marble0", "marble1", "marble2", "marble3"]:
		var lm: ShaderMaterial = _vertex_color_mat()
		if look == "plane" or look == "saberwave" or look == "star":
			lm.next_pass = null    # 얇은 종이·칼날·별은 바깥 테두리를 그리면 까맣게 덮여요
			lm.set_shader_parameter("rim_amount", 0.6)
		_looks[look] = _multimesh(_icon_mesh(ICON_LOOKS[look], not look in UPRIGHT_LOOKS) if ICON_LOOKS.has(look) else _look_mesh(look), lm, true)
	_streaks = _multimesh(_streak_mesh_cached(), _streak_mat(), false)
	SkillFx.warm_up()
	_evo_shell = _multimesh(_evo_shell_mesh(), _vertex_color_mat(), false)
	# 방귀 구름 (반투명 초록 공)
	_cloud = MeshInstance3D.new()
	_cloud.mesh = SphereMesh.new()
	_cloud.material_override = Kit.mat(Color(0.62, 0.78, 0.35, 0.16), 0.2, 0.5, true, false)
	_cloud.visible = false
	add_child(_cloud)
	# 방귀 구름 테두리(땅 위 초록 고리)와 둥실둥실 연기 뭉치
	_cloud_ring = MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.9
	rt.outer_radius = 1.0
	_cloud_ring.mesh = rt
	_cloud_ring.material_override = Kit.mat(Color(0.6, 0.85, 0.3, 0.3), 0.3, 0.5, true, false)
	_cloud_ring.visible = false
	add_child(_cloud_ring)
	# 뭉게구름: 둘레에 크고 작은 뭉치 16개가 빙글빙글 (만화 구름처럼 테두리 선)
	for i in CLOUD_RING + CLOUD_TOP:
		var shade := 0.0 if i % 3 else 0.06
		var puff := Kit.sphere(self, 1.0, Color(0.56 - shade, 0.72 - shade, 0.3 - shade), Vector3.ZERO, Vector3.ONE, 0.0, true)
		puff.visible = false
		_cloud_puffs.append(puff)
	for i in 8:    # 철퇴 최대 7개(진화 5 + 금왕관 2). 3개만 만들어 두면 늘어나도 안 보였어요 (2026-12-08)
		var b := Node3D.new()
		Kit.sphere(b, 0.26, Color(0.25, 0.7, 0.25))
		for d in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			Kit.spike(b, 0.07, 0.2, Color(0.85, 0.9, 1.0), d * 0.22, d)
		b.visible = false
		add_child(b)
		_balls.append(b)
	for i in 16:    # 파리 진화 16마리까지 (10개만 있으면 왕관으로 늘어도 안 보였어요)
		var f := Node3D.new()
		Kit.sphere(f, 0.09, Color(0.15, 0.2, 0.12), Vector3.ZERO, Vector3.ONE, 0.0, false)
		Kit.sphere(f, 0.07, Color(0.8, 0.9, 1.0, 0.6), Vector3(0.07, 0.07, 0), Vector3(1, 0.3, 0.6), 0.0, false)
		Kit.sphere(f, 0.07, Color(0.8, 0.9, 1.0, 0.6), Vector3(-0.07, 0.07, 0), Vector3(1, 0.3, 0.6), 0.0, false)
		Kit.sphere(f, 0.035, Color(1, 0.2, 0.1), Vector3(0, 0.02, 0.08), Vector3.ONE, 1.5, false)
		f.scale = Vector3.ONE * 1.5    # 파리도 잘 보이게 크게
		f.visible = false
		add_child(f)
		_flies.append(f)
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	_place_camera()


# ------------------------------------------------------------------ 좌표

func to3(w: Vector2, h := 0.0) -> Vector3:
	return Vector3(w.x * K, h, w.y * K)


func screen_of(w: Vector2) -> Vector2:
	if not camera:
		return Vector2(360, 640)
	return camera.unproject_position(to3(w, 0.6))


func point_at(p: Vector2) -> Vector3:
	if stage:
		return to3(stage.screen_to_world(p), 0.6)
	return hero3


var _storm_zoom := 1.0
var storm_stage := 0    # 똥 폭풍 단계 (update에서 갱신)


func _place_camera() -> void:
	var p := deg_to_rad(pitch_deg)
	var b := _cam_transform().basis
	# 스킬 진화 순간: 카메라가 살짝 다가갔다가 돌아와요 (1초 안팎)
	var zoom: float = 1.0 - 0.14 * sin(clampf(1.0 - _evo_spot / EVO_SPOT, 0.0, 1.0) * PI) if _evo_spot > 0.0 else 1.0
	# 똥 폭풍 (2026-12-06 주인님 "폭풍일 때는 좀 더 멀리서"): 단계마다 카메라가 1.0 → 1.18 → 1.36 → 1.54배로 천천히 멀어져요
	_storm_zoom = lerpf(_storm_zoom, 1.0 + 0.18 * storm_stage, clampf(get_process_delta_time() * 1.2, 0.0, 1.0))
	zoom *= _storm_zoom
	camera.transform = Transform3D(b, hero3 + Vector3(0, sin(p), cos(p)) * CAM_DIST * zoom + Vector3(0, 0.5, 0))
	if _ground:
		# 땅은 카메라와 함께 움직이고, 무늬는 마당 좌표에 붙어 있어요
		_ground.position = Vector3(hero3.x, 0, hero3.z)
	sun.position = hero3


# ------------------------------------------------------------------ 마당 만들기 (제안 꾸밈)

func _build_yard() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	_ground = MeshInstance3D.new()
	_ground.mesh = plane
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_toon;
uniform vec3 stone : source_color = vec3(0.3, 0.26, 0.29);
uniform float bricks = 1.0;
uniform int style = 0;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1) * 0.3 + vn(p * 4.3) * 0.15; }
// 가까운 점까지 거리(가장 가까운 두 점의 차 = 갈라진 금 선)
vec2 vor(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h21(i + g), h21(i + g + 57.0));
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d1, d2);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.9;
	vec2 row = vec2(p.x + step(1.0, mod(floor(p.y), 2.0)) * 0.5, p.y);
	vec2 cell = floor(row);
	vec2 f = fract(row);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float tone = 0.8 + h21(cell) * 0.35;
	vec2 s = wp.xz * 90.0;
	float grain = h21(vec2(floor((s.x * 0.8 + s.y * 0.6) / 2.6), floor((s.y * 0.8 - s.x * 0.6) / 30.0))) - 0.5;
	vec3 c = stone * tone * (1.0 + grain * 0.14);
	float blot = h21(floor(wp.xz * 0.6)) * 0.25 + h21(floor(wp.xz * 2.3)) * 0.12;
	vec3 soft = stone * (0.85 + blot) * (1.0 + grain * 0.14);
	c = mix(soft, mix(stone * 0.52, c, smoothstep(0.015, 0.075, edge)) * (1.0 + 0.1 * smoothstep(0.16, 0.08, edge) * step(0.075, edge)), bricks);
	vec3 glow = vec3(0.0);
	vec2 q = wp.xz;
	if (style == 1) {    // 방귀 숲: 풀 결, 클로버, 낙엽
		float g = vn(vec2(q.x * 6.0, q.y * 3.2));
		c = mix(c * 0.8, c * 1.35 + vec3(0.02, 0.06, 0.0), smoothstep(0.35, 0.8, g));
		c = mix(c, vec3(0.2, 0.42, 0.14), smoothstep(0.62, 0.8, fbm(q * 0.5)) * 0.5);
		float cl = step(0.93, h21(floor(q * 2.2)));
		c = mix(c, vec3(0.95, 0.85, 0.3), cl * smoothstep(0.2, 0.1, length(fract(q * 2.2) - 0.5)));
	} else if (style == 2) {    // 얼음 동굴: 갈라진 얼음 금과 서리
		vec2 v = vor(q * 0.42);
		float cr = smoothstep(0.07, 0.0, v.y - v.x);
		c = mix(c, c * 1.18 + vec3(0.04, 0.06, 0.08), fbm(q * 0.6));
		c = mix(c, vec3(0.88, 0.97, 1.0), cr * 0.75);
		float sp = step(0.985, h21(floor(q * 6.0)));
		glow += vec3(0.5, 0.8, 1.0) * sp * (0.5 + 0.5 * sin(TIME * 3.0 + h21(floor(q * 6.0)) * 40.0));
	} else if (style == 3) {    // 똥 화산: 식은 검은 바위 + 번쩍이는 용암 틈
		vec2 v = vor(q * 0.5);
		float cr = smoothstep(0.11, 0.0, v.y - v.x);
		c *= 0.75 + fbm(q * 1.4) * 0.6;
		float pulse = 0.65 + 0.35 * sin(TIME * 1.8 + h21(floor(q * 0.5)) * 6.0);
		c = mix(c, vec3(1.0, 0.45, 0.08), cr);
		glow += vec3(1.0, 0.38, 0.05) * cr * pulse * 1.2;
	} else if (style == 4) {    // 드래곤 본거지: 보라 바위와 반짝이는 금화
		float vein = smoothstep(0.05, 0.0, abs(fbm(q * 0.9) - 0.5));
		c = mix(c, c * 1.5 + vec3(0.05, 0.0, 0.1), fbm(q * 0.5));
		glow += vec3(0.7, 0.35, 1.0) * vein * 0.7;
		float coin = step(0.965, h21(floor(q * 3.5)));
		vec2 cf = fract(q * 3.5) - 0.5;
		c = mix(c, vec3(1.0, 0.8, 0.2), coin * smoothstep(0.3, 0.2, length(cf)));
		glow += vec3(1.0, 0.8, 0.2) * coin * smoothstep(0.3, 0.2, length(cf)) * (0.3 + 0.3 * sin(TIME * 4.0 + h21(floor(q * 3.5)) * 30.0));
	} else if (style == 5) {    // 둥지: 짚과 나뭇가지 결
		vec2 r = vec2(q.x * 0.8 + q.y * 0.6, q.y * 0.8 - q.x * 0.6);
		float st = vn(vec2(r.x * 1.5, r.y * 14.0));
		float st2 = vn(vec2(r.x * 12.0, r.y * 1.2 + 40.0));
		c = mix(c * 0.8, c * 1.35 + vec3(0.04, 0.02, 0.0), smoothstep(0.4, 0.75, st));
		c = mix(c, vec3(0.45, 0.3, 0.17), smoothstep(0.7, 0.85, st2) * 0.6);
	} else if (style == 6) {    // 제단: 금빛 마름모 타일과 반짝임
		vec2 d = vec2(q.x + q.y, q.x - q.y) * 0.5;
		vec2 cf = fract(d * 0.7);
		float line = smoothstep(0.06, 0.02, min(min(cf.x, 1.0 - cf.x), min(cf.y, 1.0 - cf.y)));
		c = mix(c, vec3(1.0, 0.82, 0.3), line * 0.55);
		c *= 0.9 + 0.2 * h21(floor(d * 0.7));
		glow += vec3(1.0, 0.8, 0.3) * line * (0.15 + 0.15 * sin(TIME * 2.0 + length(q) * 0.5));
	} else if (style == 7) {    // 구름 왕국: 몽글몽글 구름 바닥
		float cl = fbm(q * 0.35 + vec2(TIME * 0.03, 0.0));
		c = mix(c, vec3(0.98, 0.98, 1.0), smoothstep(0.45, 0.7, cl) * 0.85);
		c = mix(c, c * 0.88, smoothstep(0.7, 0.35, cl) * 0.4);
	} else if (style == 8) {    // 우주 똥별: 은하 안개와 반짝 별
		float neb = fbm(q * 0.3);
		c = mix(c * 0.55, vec3(0.5, 0.25, 0.75) * 0.55, neb);
		float s1 = step(0.975, h21(floor(q * 7.0)));
		glow += vec3(0.8, 0.9, 1.0) * s1 * (0.4 + 0.6 * sin(TIME * 3.0 + h21(floor(q * 7.0) + 3.0) * 50.0));
		glow += vec3(0.4, 0.2, 0.7) * smoothstep(0.55, 0.8, neb) * 0.25;
	} else if (style == 9) {    // 그림자 제국: 보라 룬 금
		vec2 v = vor(q * 0.45);
		float cr = smoothstep(0.05, 0.0, v.y - v.x);
		c *= 0.8 + fbm(q * 1.2) * 0.5;
		glow += vec3(0.65, 0.2, 1.0) * cr * (0.7 + 0.3 * sin(TIME * 2.5 + length(q))) * 1.3;
		c = mix(c, vec3(0.55, 0.2, 0.85), cr * 0.6);
	}
	float half_arena = %.1f;
	float outside = step(half_arena, max(abs(wp.x), abs(wp.z)));
	c = mix(c, vec3(0.16, 0.1, 0.13), outside);
	ALBEDO = c;
	EMISSION = glow * (1.0 - outside);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
""" % (Rules.ARENA / 2.0 * K)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("stone", ST.ground)
	m.set_shader_parameter("bricks", ST.bricks)
	m.set_shader_parameter("style", ["yard", "forest", "ice", "lava", "lair", "nest", "altar", "cloud", "space", "shadow"].find(String(ST.props)))
	_ground.material_override = m
	add_child(_ground)
	# 성벽 (마당 둘레)
	var half := Rules.ARENA / 2.0 * K
	for side in 4:
		var horizontal := side < 2
		var sgn := -1.0 if side % 2 == 0 else 1.0
		var pos := Vector3(0, 0.9, sgn * (half + 0.6)) if horizontal else Vector3(sgn * (half + 0.6), 0.9, 0)
		var size := Vector3(half * 2.0 + 2.4, 1.8, 1.2) if horizontal else Vector3(1.2, 1.8, half * 2.0 + 2.4)
		Kit.box(self, size, Color(ST.wall).darkened(0.15), pos)
		var count := int(half * 2.0 / 1.4)
		for i in count:
			var t := -half + 0.7 + i * 1.4
			var mp := Vector3(t, 2.05, pos.z) if horizontal else Vector3(pos.x, 2.05, t)
			Kit.box(self, Vector3(0.7, 0.5, 1.2) if horizontal else Vector3(1.2, 0.5, 0.7), Color(ST.wall).darkened(0.1), mp)
		for i in range(-2, 3):
			var tp := Vector3(i * half * 0.45, 2.2, pos.z + sgn * -0.7) if horizontal else Vector3(pos.x + sgn * -0.7, 2.2, i * half * 0.45)
			Kit.torch(self, tp, 1.3)
	# 마당 꾸밈: 나무통, 깃발, 돌기둥, 우물 (자리와 크기는 규칙의 장애물 목록, 부딪히면 막혀요)
	for o in Rules.obstacles():
		var p := to3(o.pos)
		if ST.props != "yard":
			_stage_prop(String(ST.props), int(o.kind), p, o)
			continue
		match int(o.kind):
			0:
				Kit.cylinder(self, 0.32, 0.36, 0.8, Color(0.32, 0.2, 0.12), p + Vector3(0, 0.4, 0))
				Kit.torus(self, 0.32, 0.4, Color(0.3, 0.3, 0.32), p + Vector3(0, 0.6, 0))
			1:
				Kit.cylinder(self, 0.05, 0.05, 2.6, Color(0.35, 0.22, 0.12), p + Vector3(0, 1.3, 0))
				var flag := Kit.box(self, Vector3(0.9, 0.55, 0.04), Color(0.85, 0.12, 0.12) if o.red else CAPE, p + Vector3(0.47, 2.25, 0))
				flag.rotation.y = o.rot
			2:
				Kit.cylinder(self, 0.4, 0.5, 1.6, STONE, p + Vector3(0, 0.8, 0))
				Kit.box(self, Vector3(1.1, 0.25, 1.1), STONE.darkened(0.2), p + Vector3(0, 1.7, 0))
			_:
				# 우물: 돌 테두리와 파란 물
				Kit.torus(self, 0.6, 0.9, STONE.darkened(0.1), p + Vector3(0, 0.3, 0))
				Kit.cylinder(self, 0.66, 0.66, 0.05, Color(0.15, 0.3, 0.6), p + Vector3(0, 0.12, 0), 0.0, false)
				Kit.cylinder(self, 0.04, 0.04, 1.4, Color(0.35, 0.22, 0.12), p + Vector3(-0.75, 0.7, 0))
				Kit.cylinder(self, 0.04, 0.04, 1.4, Color(0.35, 0.22, 0.12), p + Vector3(0.75, 0.7, 0))
				Kit.prism(self, Vector3(1.4, 0.35, 0.7), Color(0.5, 0.18, 0.14), p + Vector3(0, 1.5, 0))


## 무대마다 다른 장애물 모습 (자리·크기는 같은 규칙)
func _stage_prop(style: String, kind: int, p: Vector3, o: Dictionary) -> void:
	match style:
		"forest":
			match kind:
				0:  # 빨간 버섯
					Kit.cylinder(self, 0.14, 0.18, 0.5, Color(0.95, 0.9, 0.8), p + Vector3(0, 0.25, 0))
					Kit.sphere(self, 0.42, Color(0.85, 0.2, 0.18), p + Vector3(0, 0.55, 0), Vector3(1, 0.55, 1))
					for k in 4:
						Kit.sphere(self, 0.07, Color.WHITE, p + Vector3(cos(k * 1.6) * 0.25, 0.72, sin(k * 1.6) * 0.25), Vector3.ONE, 0.0, false)
				1:  # 어린 나무
					Kit.cylinder(self, 0.05, 0.06, 1.0, Color(0.4, 0.26, 0.14), p + Vector3(0, 0.5, 0))
					Kit.sphere(self, 0.3, Color(0.35, 0.6, 0.25), p + Vector3(0, 1.1, 0))
				2:  # 큰 나무
					Kit.cylinder(self, 0.3, 0.42, 1.6, Color(0.42, 0.27, 0.15), p + Vector3(0, 0.8, 0))
					for t in [[0, 2.0, 0.95], [-0.45, 1.65, 0.65], [0.45, 1.7, 0.7]]:
						Kit.sphere(self, t[2], Color(0.3, 0.52, 0.22), p + Vector3(t[0], t[1], 0))
				_:  # 초록 늪 + 연잎
					Kit.cylinder(self, 0.9, 0.9, 0.05, Color(0.3, 0.45, 0.2), p + Vector3(0, 0.05, 0), 0.0, false)
					Kit.torus(self, 0.8, 0.95, Color(0.35, 0.26, 0.15), p + Vector3(0, 0.1, 0))
					for k in 3:
						Kit.cylinder(self, 0.18, 0.18, 0.03, Color(0.45, 0.72, 0.3), p + Vector3(cos(k * 2.1) * 0.45, 0.1, sin(k * 2.1) * 0.45))
		"ice":
			match kind:
				0:  # 눈덩이 더미
					Kit.sphere(self, 0.4, Color(0.95, 0.97, 1.0), p + Vector3(0, 0.3, 0))
					Kit.sphere(self, 0.25, Color(0.95, 0.97, 1.0), p + Vector3(0.1, 0.72, 0))
				1:  # 고드름 기둥
					Kit.spike(self, 0.12, 1.4, Color(0.75, 0.92, 1.0), p, Vector3.UP)
				2:  # 얼음 기둥
					Kit.cylinder(self, 0.42, 0.52, 1.9, Color(0.65, 0.85, 1.0), p + Vector3(0, 0.95, 0), 0.4)
					Kit.spike(self, 0.42, 0.6, Color(0.8, 0.95, 1.0), p + Vector3(0, 1.9, 0), Vector3.UP)
				_:  # 꽁꽁 언 연못 + 눈사람
					Kit.cylinder(self, 0.9, 0.9, 0.05, Color(0.7, 0.88, 1.0), p + Vector3(0, 0.05, 0), 0.3, false)
					Kit.sphere(self, 0.3, Color.WHITE, p + Vector3(0.5, 0.3, 0.3))
					Kit.sphere(self, 0.2, Color.WHITE, p + Vector3(0.5, 0.68, 0.3))
					Kit.spike(self, 0.04, 0.18, Color(1, 0.5, 0.1), p + Vector3(0.5, 0.7, 0.5), Vector3.BACK)
		"lava":
			match kind:
				0:  # 검은 바위
					Kit.sphere(self, 0.42, Color(0.22, 0.17, 0.17), p + Vector3(0, 0.3, 0), Vector3(1, 0.8, 1))
				1:  # 김 나는 구멍
					Kit.cylinder(self, 0.12, 0.16, 0.25, Color(0.2, 0.14, 0.12), p + Vector3(0, 0.12, 0))
					Kit.sphere(self, 0.12, Color(1, 0.5, 0.1), p + Vector3(0, 0.26, 0), Vector3(1, 0.3, 1), 2.0, false)
				2:  # 용암 바위 기둥
					Kit.cylinder(self, 0.38, 0.55, 1.7, Color(0.25, 0.15, 0.12), p + Vector3(0, 0.85, 0))
					Kit.torus(self, 0.4, 0.46, Color(1, 0.45, 0.1), p + Vector3(0, 0.5, 0), 2.0, false)
				_:  # 부글부글 용암 웅덩이
					Kit.torus(self, 0.75, 0.95, Color(0.22, 0.14, 0.12), p + Vector3(0, 0.15, 0))
					Kit.cylinder(self, 0.8, 0.8, 0.05, Color(1, 0.45, 0.08), p + Vector3(0, 0.1, 0), 2.5, false)
					for k in 2:
						Kit.sphere(self, 0.12, Color(1, 0.7, 0.2), p + Vector3(-0.2 + k * 0.4, 0.15, 0.1), Vector3.ONE, 2.0, false)
		"lair":
			match kind:
				0:  # 보라 수정 덩어리
					for k in 3:
						var a := k * 2.1
						Kit.spike(self, 0.16, 0.7 + k * 0.15, Color(0.7, 0.4, 0.95), p + Vector3(cos(a) * 0.15, 0, sin(a) * 0.15), Vector3(cos(a) * 0.35, 1, sin(a) * 0.35), false).material_override = Kit.mat(Color(0.7, 0.4, 0.95), 0.8)
				1:  # 금화 더미
					for k in 4:
						Kit.cylinder(self, 0.16, 0.16, 0.05, Color(1, 0.8, 0.2), p + Vector3(0, 0.03 + k * 0.06, 0), 0.6)
				2:  # 가시 돌기둥 (드래곤 가시처럼)
					Kit.cylinder(self, 0.38, 0.52, 1.8, Color(0.25, 0.17, 0.32), p + Vector3(0, 0.9, 0))
					for k in 4:
						var a2 := k * 1.57
						Kit.spike(self, 0.1, 0.4, Color(0.55, 0.3, 0.8), p + Vector3(cos(a2) * 0.45, 0.6 + k * 0.3, sin(a2) * 0.45), Vector3(cos(a2), 0.3, sin(a2)))
				_:  # 반짝이는 보물 더미 (금 언덕 + 보석)
					Kit.sphere(self, 0.95, Color(1, 0.78, 0.2), p + Vector3(0, 0.05, 0), Vector3(1, 0.35, 1), 0.5)
					var gems := [Color(0.9, 0.15, 0.3), Color(0.2, 0.55, 1.0), Color(0.3, 0.85, 0.4)]
					for k in 3:
						Kit.sphere(self, 0.12, gems[k], p + Vector3(cos(k * 2.1) * 0.45, 0.32, sin(k * 2.1) * 0.45), Vector3.ONE, 1.2, false)
		"nest":    # 드래곤 재도전 둥지 (제안): 나뭇가지 둥지, 깨진 알 껍데기, 발톱 자국 바위
			match kind:
				0:  # 깨진 보라 알 껍데기
					Kit.sphere(self, 0.32, Color(0.85, 0.75, 0.95), p + Vector3(0, 0.2, 0), Vector3(1, 0.6, 1))
					for k in 4:
						var a := k * 1.57 + 0.4
						Kit.spike(self, 0.1, 0.3, Color(0.85, 0.75, 0.95), p + Vector3(cos(a) * 0.22, 0.3, sin(a) * 0.22), Vector3(cos(a) * 0.3, 1, sin(a) * 0.3))
					Kit.sphere(self, 0.07, Color(0.55, 0.3, 0.85), p + Vector3(0.12, 0.42, 0.1), Vector3.ONE, 0.0, false)
				1:  # 꽂힌 큰 나뭇가지
					var br := Kit.cylinder(self, 0.06, 0.09, 1.8, Color(0.42, 0.28, 0.16), p + Vector3(0, 0.85, 0))
					br.rotation.z = 0.25
					var tw := Kit.cylinder(self, 0.03, 0.04, 0.6, Color(0.42, 0.28, 0.16), p + Vector3(0.35, 1.3, 0))
					tw.rotation.z = -0.8
				2:  # 발톱 자국 난 바위
					Kit.sphere(self, 0.6, Color(0.36, 0.3, 0.3), p + Vector3(0, 0.55, 0), Vector3(1, 1.1, 0.9))
					for k in 3:
						var cl := Kit.box(self, Vector3(0.05, 0.6, 0.04), Color(0.15, 0.1, 0.1), p + Vector3(-0.18 + k * 0.18, 0.65, 0.55), 0.0, false)
						cl.rotation.z = 0.35
				_:  # 나뭇가지 둥지 (가운데 큰 알 세 개)
					for k in 10:
						var a2 := k * TAU / 10.0
						var tw2 := Kit.cylinder(self, 0.06, 0.06, 1.0, Color(0.48, 0.32, 0.18) if k % 2 else Color(0.38, 0.25, 0.14), p + Vector3(cos(a2) * 0.75, 0.2, sin(a2) * 0.75))
						tw2.rotation = Vector3(PI / 2, -a2, 0.3)
					Kit.cylinder(self, 0.75, 0.75, 0.08, Color(0.45, 0.33, 0.2), p + Vector3(0, 0.06, 0))
					for k in 3:
						Kit.sphere(self, 0.24, [Color(0.75, 0.6, 0.95), Color(0.6, 0.75, 1.0), Color(0.85, 0.7, 1.0)][k], p + Vector3(cos(k * 2.1) * 0.28, 0.3, sin(k * 2.1) * 0.28), Vector3(1, 1.3, 1))
		"altar":    # 똥의 신 제단 (원작 7장 금빛 기둥, 꾸밈은 제안)
			match kind:
				0:  # 금빛 똥 단지
					Kit.cylinder(self, 0.26, 0.34, 0.6, Color(1, 0.78, 0.25), p + Vector3(0, 0.3, 0), 0.4)
					Kit.sphere(self, 0.22, Color(0.56, 0.33, 0.15), p + Vector3(0, 0.68, 0), Vector3(1, 0.7, 1))
				1:  # 금빛 촛대
					Kit.cylinder(self, 0.05, 0.07, 1.3, Color(1, 0.8, 0.3), p + Vector3(0, 0.65, 0), 0.4)
					Kit.sphere(self, 0.1, Color(1, 0.85, 0.3), p + Vector3(0, 1.4, 0), Vector3(1, 1.6, 1), 2.5, false)
				2:  # 빛나는 금빛 기둥
					Kit.cylinder(self, 0.42, 0.5, 2.4, Color(1, 0.82, 0.3), p + Vector3(0, 1.2, 0), 0.9)
					Kit.box(self, Vector3(1.1, 0.22, 1.1), Color(0.95, 0.7, 0.2), p + Vector3(0, 2.45, 0))
					Kit.box(self, Vector3(1.1, 0.22, 1.1), Color(0.95, 0.7, 0.2), p + Vector3(0, 0.1, 0))
				_:  # 금빛 제단 (가운데 왕관)
					Kit.cylinder(self, 0.95, 1.0, 0.25, Color(0.85, 0.75, 0.6), p + Vector3(0, 0.12, 0))
					Kit.cylinder(self, 0.7, 0.75, 0.25, Color(1, 0.82, 0.35), p + Vector3(0, 0.36, 0), 0.6)
					Kit.cylinder(self, 0.28, 0.32, 0.18, Color(1, 0.85, 0.2), p + Vector3(0, 0.58, 0), 1.2)
					for k in 5:
						var a3 := k * TAU / 5.0
						Kit.spike(self, 0.07, 0.22, Color(1, 0.85, 0.2), p + Vector3(cos(a3) * 0.24, 0.66, sin(a3) * 0.24), Vector3.UP)

		"cloud":    # 8번 뭉게뭉게 구름 왕국 (제안): 구름 덩이, 금빛 피뢰침, 구름 기둥, 무지개 다리
			match kind:
				0:  # 작은 구름 덩이
					for k in 3:
						Kit.sphere(self, 0.3 - k * 0.04, Color(1, 1, 1), p + Vector3(-0.25 + k * 0.25, 0.3 + (k % 2) * 0.12, 0), Vector3(1, 0.8, 1))
				1:  # 금빛 피뢰침 + 번개 구슬
					Kit.cylinder(self, 0.04, 0.06, 1.6, Color(1, 0.8, 0.3), p + Vector3(0, 0.8, 0), 0.4)
					Kit.sphere(self, 0.13, Color(1, 0.95, 0.4), p + Vector3(0, 1.7, 0), Vector3.ONE, 2.2, false)
				2:  # 높은 구름 기둥
					for k in 4:
						Kit.sphere(self, 0.6 - k * 0.08, Color(0.96, 0.97, 1.0), p + Vector3(sin(k * 2.0) * 0.12, 0.45 + k * 0.55, cos(k * 2.0) * 0.12), Vector3(1, 0.75, 1))
					Kit.sphere(self, 0.18, Color(1, 0.9, 0.35), p + Vector3(0, 2.4, 0), Vector3.ONE, 1.5, false)
				_:  # 무지개 다리 (반쯤 묻힌 고리) + 구름 받침
					var rainbow := [Color(1, 0.35, 0.35), Color(1, 0.7, 0.25), Color(1, 0.95, 0.35), Color(0.4, 0.85, 0.4), Color(0.35, 0.6, 1.0), Color(0.65, 0.4, 0.95)]
					for k in rainbow.size():
						var ring := Kit.torus(self, 0.95 - k * 0.1, 1.05 - k * 0.1, rainbow[k], p, 0.3, k == 0)
						ring.rotation.x = PI / 2.0
					for sx in [-1.0, 1.0]:
						Kit.sphere(self, 0.38, Color(1, 1, 1), p + Vector3(sx * 0.85, 0.2, 0), Vector3(1.2, 0.7, 1))
		"space":    # 9번 반짝반짝 우주 똥별 (제안): 달 바위, 깃발 안테나, 고리 행성 기둥, 운석 구덩이
			match kind:
				0:  # 구멍 송송 달 바위
					Kit.sphere(self, 0.42, Color(0.62, 0.6, 0.66), p + Vector3(0, 0.3, 0), Vector3(1, 0.75, 1))
					for k in 3:
						Kit.sphere(self, 0.09, Color(0.42, 0.4, 0.46), p + Vector3(cos(k * 2.1) * 0.25, 0.52, sin(k * 2.1) * 0.25 + 0.15), Vector3(1, 0.4, 1), 0.0, false)
				1:  # 안테나 + 반짝 불빛
					Kit.cylinder(self, 0.03, 0.05, 1.5, Color(0.75, 0.78, 0.85), p + Vector3(0, 0.75, 0), 0.3)
					Kit.sphere(self, 0.11, Color(1, 0.3, 0.35), p + Vector3(0, 1.55, 0), Vector3.ONE, 2.5, false)
				2:  # 고리 달린 작은 행성 (받침 위)
					Kit.cylinder(self, 0.3, 0.45, 0.9, Color(0.35, 0.33, 0.45), p + Vector3(0, 0.45, 0))
					Kit.sphere(self, 0.55, Color(0.95, 0.6, 0.3), p + Vector3(0, 1.45, 0), Vector3.ONE, 0.25)
					var rg := Kit.torus(self, 0.75, 0.95, Color(1, 0.88, 0.55), p + Vector3(0, 1.45, 0), 0.6, false)
					rg.rotation.z = 0.35
				_:  # 운석 구덩이와 빛나는 별 조각
					Kit.torus(self, 0.7, 0.95, Color(0.4, 0.38, 0.48), p + Vector3(0, 0.12, 0))
					Kit.cylinder(self, 0.72, 0.72, 0.04, Color(0.18, 0.16, 0.26), p + Vector3(0, 0.05, 0), 0.0, false)
					for k in 3:
						Kit.sphere(self, 0.12, [Color(1, 0.95, 0.45), Color(0.5, 0.9, 1.0), Color(1, 0.55, 0.85)][k], p + Vector3(cos(k * 2.1) * 0.35, 0.18, sin(k * 2.1) * 0.35), Vector3(1, 1.3, 1), 2.0, false)
		"shadow":    # 10번 거꾸로 그림자 제국 (제안): 보라 불 화로, 검은 깃발, 눈 달린 그림자 기둥, 보라 거울 연못
			match kind:
				0:  # 보라 불꽃 화로
					Kit.cylinder(self, 0.3, 0.22, 0.55, Color(0.2, 0.17, 0.24), p + Vector3(0, 0.28, 0))
					Kit.spike(self, 0.2, 0.5, Color(0.75, 0.35, 1.0), p + Vector3(0, 0.55, 0), Vector3.UP, false).material_override = Kit.mat(Color(0.75, 0.35, 1.0), 2.2)
				1:  # 검은 깃대 + 보라 깃발
					Kit.cylinder(self, 0.05, 0.05, 2.6, Color(0.15, 0.12, 0.18), p + Vector3(0, 1.3, 0))
					var flag := Kit.box(self, Vector3(0.9, 0.55, 0.04), Color(0.45, 0.2, 0.65), p + Vector3(0.47, 2.25, 0))
					flag.rotation.y = o.rot
				2:  # 빛나는 눈이 있는 그림자 돌기둥
					Kit.cylinder(self, 0.4, 0.5, 1.8, Color(0.2, 0.17, 0.25), p + Vector3(0, 0.9, 0))
					Kit.box(self, Vector3(1.1, 0.25, 1.1), Color(0.14, 0.11, 0.18), p + Vector3(0, 1.9, 0))
					for sx in [-0.14, 0.14]:
						Kit.sphere(self, 0.08, Color(1, 0.85, 0.3), p + Vector3(sx, 1.2, 0.46), Vector3(1, 0.6, 0.5), 2.5, false)
				_:  # 보라 거울 연못
					Kit.torus(self, 0.6, 0.9, Color(0.18, 0.15, 0.22), p + Vector3(0, 0.3, 0))
					Kit.cylinder(self, 0.66, 0.66, 0.05, Color(0.55, 0.3, 0.85), p + Vector3(0, 0.12, 0), 1.2, false)
					Kit.sphere(self, 0.1, Color(0.9, 0.8, 1.0), p + Vector3(0.2, 0.18, 0.1), Vector3(1, 0.3, 1), 1.5, false)

# ------------------------------------------------------------------ 적 (MultiMesh)

## 색을 칸마다 바꿀 수 있는 크레용 툰 재질 (외곽선 포함)
func _vertex_color_mat(unshaded := false) -> Material:
	if unshaded:
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return sm
	var sh := Shader.new()
	sh.code = Kit.TOON_CODE.replace("ALBEDO = albedo.rgb", "ALBEDO = albedo.rgb * COLOR.rgb")
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("albedo", Color.WHITE)
	m.set_shader_parameter("emission_energy", 0.0)
	m.set_shader_parameter("grain", Kit.GRAIN)
	m.set_shader_parameter("rim_amount", 0.3)
	m.next_pass = Kit.outline_mat()
	return m


## 작은 투사체를 한눈에 알아보게 제 모양으로 (2026-11-29 사용자: "작아서 종이비행기인지 구분이 안 돼")
var _looks := {}
var _evo_shell: MultiMeshInstance3D    # 진화한 날아가는 스킬 둘레에 도는 금빛 가시 날개
## 색을 꼭짓점에 굽는 모양(종이비행기·뚫어뻥)은 흰색으로, 나머지는 스킬 색으로 칠해요
const BAKED_LOOKS := ["plane", "plunger", "candy", "shard", "flake", "tornado", "balloon", "poopshot", "saberwave", "star", "barbell"]
## 스킬 카드 그림과 똑같은 모양으로 날아가는 것 (2026-11-29 사용자: "스킬에 나와있는게 날라 갔으면")
const ICON_LOOKS := {"candy": "candy", "shard": "shard", "flake": "blizzard", "tornado": "twister", "balloon": "gasball", "poopshot": "poopshot", "barbell": "barbell"}
## 눕히지 않고 서 있는 모양 (회오리·풍선·똥은 세워서 날아가요)
const UPRIGHT_LOOKS := ["tornado", "balloon", "poopshot"]
## 화면에서 보이는 길이 (3D 단위, 똥 왕자 키가 약 1)
## 2026-11-29 사용자 "투사체가 확실히 보였으면": 작은 것(물방울·콩·얼음·눈송이·돌)을 조금 키우고 둘레에 빛무리를 둘러요
const LOOK_SIZE := {"plane": 0.66, "drop": 0.5, "plunger": 0.66, "bean": 0.44, "shard": 0.6, "flake": 0.6, "pebble": 0.48, "candy": 0.64, "tornado": 1.15, "balloon": 0.85, "poopshot": 0.5, "saberwave": 1.0, "star": 0.55, "barbell": 0.8}


func _part(st: SurfaceTool, mesh: Mesh, xf: Transform3D, col: Color) -> void:
	var arr := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var order: Array = idx if idx.size() > 0 else range(vs.size())
	for k in order:
		st.set_color(col)
		st.set_normal((xf.basis * ns[k]).normalized())
		st.add_vertex(xf * vs[k])


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	for side in [1.0, -1.0]:
		var pts := [a, b, c] if side > 0.0 else [a, c, b]
		for q in pts:
			st.set_color(col)
			st.set_normal(n * side)
			st.add_vertex(q)


## 스킬 카드의 3D 그림(Icon3D)을 한 덩어리 모양으로 구워요. 카드 앞면이 하늘을 보게 눕히고 길이 1로 맞춰요.
func _icon_mesh(id: String, lay := true) -> Mesh:
	var root := Node3D.new()
	Icon3D.build(root, id)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lay_b := Basis(Vector3.RIGHT, -PI / 2.0) if lay else Basis()
	var parts: Array = []
	_collect_parts(root, Transform3D(lay_b, Vector3.ZERO), parts)
	var aabb := AABB()
	var first := true
	for pr in parts:
		var box: AABB = pr[1] * pr[0].mesh.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	var span := maxf(aabb.size.x, aabb.size.z) if lay else aabb.get_longest_axis_size()
	var k := 1.0 / span if span > 0.01 else 1.0
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * k), -aabb.get_center() * k)
	for pr in parts:
		_part(st, pr[0].mesh, fit * pr[1], pr[2])
	root.free()
	return st.commit()


func _collect_parts(n: Node, xf: Transform3D, out: Array) -> void:
	for c in n.get_children():
		if not (c is Node3D):
			continue
		var cx: Transform3D = xf * (c as Node3D).transform
		if c is MeshInstance3D and c.mesh:
			var col := Color.WHITE
			var m: Material = c.material_override
			if m is ShaderMaterial:
				col = m.get_shader_parameter("albedo")
			elif m is StandardMaterial3D:
				col = m.albedo_color
			col.a = 1.0
			out.append([c, cx, col])
		_collect_parts(c, cx, out)


## 길이 1 기준 모양. 앞은 +Z
## 진화 표시 모양: 금빛 뾰족 가시 네 개가 바깥으로 + 위아래 작은 뿔 (가운데는 비워 스킬 모양이 보여요)
func _evo_shell_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var a := k * TAU / 4.0 + PI / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var cn := CylinderMesh.new()
		cn.top_radius = 0.0
		cn.bottom_radius = 0.11
		cn.height = 0.42
		cn.radial_segments = 8
		_part(st, cn, Transform3D(Kit.basis_along(d), d * 0.5), Color(1.0, 0.82, 0.25) if k % 2 == 0 else Color(1.0, 0.6, 0.2))
	for y in [1.0, -1.0]:
		var cu := CylinderMesh.new()
		cu.top_radius = 0.0
		cu.bottom_radius = 0.07
		cu.height = 0.24
		cu.radial_segments = 8
		_part(st, cu, Transform3D(Kit.basis_along(Vector3(0, y, 0)), Vector3(0, y * 0.4, 0)), Color(1.0, 0.92, 0.5))
	st.generate_normals()
	return st.commit()


func _look_mesh(look: String) -> Mesh:
	if look == "snow" or look.begins_with("marble"):
		return SkillFx.mesh(look)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var W := Color.WHITE
	match look:
		"plane":    # 종이비행기: 뾰족한 코, 넓은 두 날개, 가운데 접힌 용골
			var nose := Vector3(0, 0, 0.5)
			var tail := Vector3(0, 0.02, -0.5)
			var keel := Vector3(0, -0.2, -0.45)
			var lw := Vector3(-0.42, 0.12, -0.5)
			var rw := Vector3(0.42, 0.12, -0.5)
			_tri(st, nose, lw, tail, Color(1, 1, 1))
			_tri(st, nose, tail, rw, Color(0.93, 0.95, 1))
			_tri(st, nose, keel, tail, Color(0.8, 0.85, 0.95))
			# 날개 끝 빨간 줄
			_tri(st, Vector3(-0.3, 0.09, -0.42), lw, Vector3(-0.36, 0.105, -0.5) + Vector3(0, 0, 0.12), Color(0.95, 0.3, 0.3))
			_tri(st, Vector3(0.3, 0.09, -0.42), Vector3(0.36, 0.105, -0.5) + Vector3(0, 0, 0.12), rw, Color(0.95, 0.3, 0.3))
		"drop":    # 물방울: 동그란 몸 + 뒤로 뾰족한 꼬리
			var sp := SphereMesh.new()
			sp.radius = 0.3
			sp.height = 0.6
			_part(st, sp, Transform3D(Basis(), Vector3(0, 0, 0.18)), W)
			var cn := CylinderMesh.new()
			cn.top_radius = 0.0
			cn.bottom_radius = 0.29
			cn.height = 0.55
			_part(st, cn, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, -0.25)), W)
		"plunger":    # 뚫어뻥: 납작한 빨간 둥근 고무컵 + 둥근 손잡이 (2026-11-29: 긴 막대 모양은 빼요)
			var cup := CylinderMesh.new()
			cup.top_radius = 0.2
			cup.bottom_radius = 0.34
			cup.height = 0.14
			_part(st, cup, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.12)), Color(0.9, 0.15, 0.15))
			var knob := SphereMesh.new()
			knob.radius = 0.16
			knob.height = 0.32
			_part(st, knob, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0.12)), Color(0.95, 0.3, 0.3))
		"bean":    # 콩: 통통한 캡슐
			var cap := CapsuleMesh.new()
			cap.radius = 0.32
			cap.height = 1.0
			_part(st, cap, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), W)
		"shard":    # 얼음 조각: 양쪽 뾰족한 수정
			var a := CylinderMesh.new()
			a.top_radius = 0.0
			a.bottom_radius = 0.22
			a.height = 0.55
			a.radial_segments = 6
			_part(st, a, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.22)), W)
			_part(st, a, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, -0.2)), W)
		"flake":    # 눈송이: 가지 여섯 개
			for k in 3:
				var bx := BoxMesh.new()
				bx.size = Vector3(1.0, 0.08, 0.12)
				_part(st, bx, Transform3D(Basis(Vector3.UP, k * PI / 3.0), Vector3.ZERO), W)
			var c := SphereMesh.new()
			c.radius = 0.16
			c.height = 0.32
			_part(st, c, Transform3D(), W)
		"candy":    # 사탕: 동그란 알 + 양쪽으로 비틀어 묶은 포장지
			var ball := SphereMesh.new()
			ball.radius = 0.22
			ball.height = 0.44
			_part(st, ball, Transform3D(), W)
			var wr := CylinderMesh.new()
			wr.top_radius = 0.0
			wr.bottom_radius = 0.18
			wr.height = 0.3
			wr.radial_segments = 6
			_part(st, wr, Transform3D(Basis(Vector3.FORWARD, PI / 2.0), Vector3(0.33, 0, 0)), W.darkened(0.15))
			_part(st, wr, Transform3D(Basis(Vector3.FORWARD, -PI / 2.0), Vector3(-0.33, 0, 0)), W.darkened(0.15))
		"saberwave":    # 똥연 광선검 빛 칼날: 앞으로 볼록한 초승달, 바깥은 분홍 안쪽은 하양
			var cx := Vector3(0, 0, -0.32)
			var n := 10
			for k in n:
				var a0 := lerpf(-1.15, 1.15, float(k) / n)
				var a1 := lerpf(-1.15, 1.15, float(k + 1) / n)
				var t0 := 0.5 + 0.5 * absf(a0) / 1.15    # 양끝으로 갈수록 얇아져요
				var t1 := 0.5 + 0.5 * absf(a1) / 1.15
				var o0 := cx + Vector3(sin(a0) * 0.7, 0, cos(a0) * 0.7)
				var o1 := cx + Vector3(sin(a1) * 0.7, 0, cos(a1) * 0.7)
				var i0 := cx + Vector3(sin(a0) * 0.7 * t0, 0, cos(a0) * 0.7 * t0 - (1.0 - t0) * 0.0)
				var i1 := cx + Vector3(sin(a1) * 0.7 * t1, 0, cos(a1) * 0.7 * t1)
				_tri(st, o0, o1, i0, Color(1.0, 0.45, 0.95))
				_tri(st, o1, i1, i0, Color(1.0, 0.8, 1.0))
		"star":    # 별 하나 (평평한 다섯 꼭지)
			var pts: Array = []
			for k in 10:
				var ra := 0.5 if k % 2 == 0 else 0.22
				var an := PI / 2.0 + k * PI / 5.0
				pts.append(Vector3(cos(an) * ra, 0.0, sin(an) * ra))
			for k in 10:
				_tri(st, Vector3.ZERO, pts[k], pts[(k + 1) % 10], Color(1.0, 0.88, 0.35) if k % 2 == 0 else Color(1.0, 0.97, 0.7))
		_:    # 돌멩이: 울퉁불퉁 각진 돌
			var rk := SphereMesh.new()
			rk.radial_segments = 6
			rk.rings = 3
			_part(st, rk, Transform3D(Basis.from_scale(Vector3(1.0, 0.8, 0.9)), Vector3.ZERO), W)
	return st.commit()


func _multimesh(mesh: Mesh, material: Material, shadows := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = MAX_INST * 3
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-100, -10, -100), Vector3(200, 20, 200))
	add_child(mi)
	return mi


## 꼬리: 앞은 둥글고 뒤로 갈수록 가늘어지며 투명해지는 원뿔 (앞이 +z, 길이 1)
func _streak_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, 0.42, 0.7], [-0.3, 0.33, 0.45], [-0.65, 0.18, 0.18], [-1.0, 0.0, 0.0]]    # [z, 반지름, 진하기]
	var sides := 8
	for i in rings.size() - 1:
		for k in sides:
			var c0 := Vector2.from_angle(TAU * k / sides)
			var c1 := Vector2.from_angle(TAU * (k + 1) / sides)
			var a: Array = rings[i]
			var b: Array = rings[i + 1]
			var quad := [[a, c0], [b, c0], [b, c1], [a, c0], [b, c1], [a, c1]]
			for q in quad:
				var rg: Array = q[0]
				var c: Vector2 = q[1]
				st.set_color(Color(1, 1, 1, rg[2]))
				st.add_vertex(Vector3(c.x * float(rg[1]), c.y * float(rg[1]), rg[0]))
	return st.commit()


func _streak_mat() -> Material:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static var _streak_m: Mesh
static var _streak_mats := {}


func _streak_mesh_cached() -> Mesh:
	if not _streak_m:
		_streak_m = _streak_mesh()
	return _streak_m


func _streak_mat_of(col: Color) -> Material:
	var key := col.to_html()
	if not _streak_mats.has(key):
		var m := _streak_mat() as StandardMaterial3D
		m.albedo_color = Color(col.r, col.g, col.b, 1.0)
		_streak_mats[key] = m
	return _streak_mats[key]


## 맞는 순간의 만화 "팡" 모양: 길고 짧은 뿔이 사방으로 뻗은 입체 별 (반지름 1)
static var _hit_mesh: Mesh


func _hit_star_mesh() -> Mesh:
	if _hit_mesh:
		return _hit_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := TAU * i / 12.0
		var long := i % 2 == 0
		var cn := CylinderMesh.new()
		cn.top_radius = 0.0
		cn.bottom_radius = 0.2 if long else 0.17
		cn.height = 0.95 if long else 0.55
		cn.radial_segments = 5
		cn.rings = 0
		var d := Vector3(cos(a), 0.35 if i % 4 == 0 else 0.12, sin(a)).normalized()
		_part(st, cn, Transform3D(Kit.basis_along(d), d * cn.height * 0.5), Color.WHITE)
	_hit_mesh = st.commit()
	return _hit_mesh


## 팡! 바깥은 스킬 색, 안쪽은 밝은 색 두 겹이 튀어나왔다가 스르르 사라져요
func _hit_star(p: Vector3, r: float, col: Color, life := 0.26) -> void:
	if _fx.size() > 110:    # 화면이 꽉 찼을 때는 더 만들지 않아요 (폰이 버벅이지 않게)
		return
	var n := Node3D.new()
	n.position = p
	n.rotation = Vector3(0.5, randf() * TAU, 0)    # 카메라 쪽으로 살짝 눕혀 별 모양이 잘 보이게
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _hit_star_mesh()
		mi.material_override = Kit.mat(Color(col.r, col.g, col.b) if i == 0 else col.lerp(Color(1, 1, 0.9), 0.75), 0.9 if i == 0 else 1.4, 0.5, false, false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 1:
			mi.scale = Vector3.ONE * 0.6
			mi.position.y = 0.12
			mi.rotation.y = 0.26
		n.add_child(mi)
	n.scale = Vector3.ONE * 0.01
	add_child(n)
	_fx.append({"node": n, "life": life, "max": life, "kind": "hitstar", "r": r})


func _build_enemy_meshes() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	var mat := _vertex_color_mat()
	_mm.body = _multimesh(sphere, mat)
	_mm.helmet = _multimesh(sphere, mat)
	var eye_mat := _vertex_color_mat(true)
	var small := SphereMesh.new()
	small.radius = 1.0
	small.height = 2.0
	small.radial_segments = 8
	small.rings = 4
	_mm.eye = _multimesh(small, eye_mat, false)
	_mm.pupil = _multimesh(small, eye_mat, false)
	var plume := CylinderMesh.new()
	plume.top_radius = 0.0
	plume.bottom_radius = 1.0
	plume.height = 2.0
	plume.radial_segments = 6
	_mm.plume = _multimesh(plume, mat, false)


const TIERS := [[0.62, 0.32, 0.55], [0.48, 0.78, 0.6], [0.34, 1.12, 0.65]]

## 무대마다 졸개 똥의 모습이 달라요 (2026-11-28 사용자: "적들도 챕터에 맞춰서 이미지도 다르게").
## body/hat: [보통, 빠른, 덩치] 순서
const ENEMY_LOOKS := {
	"yard": {"hat_kind": "helmet", "top": Color(0.85, 0.05, 0.1),
		"body": [Color(0.56, 0.33, 0.15), Color(0.72, 0.45, 0.18), Color(0.4, 0.22, 0.1)],
		"hat": [Color(0.62, 0.66, 0.74), Color(0.85, 0.3, 0.2), Color(0.35, 0.35, 0.4)]},
	"forest": {"hat_kind": "mushroom", "top": Color(0.45, 0.85, 0.25),
		"body": [Color(0.45, 0.5, 0.2), Color(0.62, 0.6, 0.22), Color(0.3, 0.36, 0.14)],
		"hat": [Color(0.9, 0.2, 0.15), Color(0.95, 0.6, 0.15), Color(0.55, 0.25, 0.6)]},
	"ice": {"hat_kind": "beanie", "top": Color(0.85, 0.97, 1.0),
		"body": [Color(0.6, 0.72, 0.85), Color(0.75, 0.88, 0.98), Color(0.4, 0.5, 0.7)],
		"hat": [Color(0.2, 0.45, 0.9), Color(0.95, 0.35, 0.45), Color(0.3, 0.3, 0.55)]},
	"lava": {"hat_kind": "horns", "top": Color(1.0, 0.85, 0.6),
		"body": [Color(0.32, 0.16, 0.12), Color(0.85, 0.35, 0.1), Color(0.18, 0.1, 0.1)],
		"hat": [Color(1.0, 0.5, 0.1), Color(1.0, 0.8, 0.2), Color(0.9, 0.2, 0.1)]},
	"lair": {"hat_kind": "horns", "top": Color(1.0, 0.8, 0.25),
		"body": [Color(0.42, 0.26, 0.5), Color(0.6, 0.35, 0.7), Color(0.25, 0.14, 0.32)],
		"hat": [Color(0.75, 0.45, 1.0), Color(1.0, 0.8, 0.25), Color(0.55, 0.2, 0.8)]},
	"nest": {"hat_kind": "horns", "top": Color(0.35, 0.55, 1.0),
		"body": [Color(0.48, 0.3, 0.2), Color(0.62, 0.4, 0.62), Color(0.3, 0.18, 0.28)],
		"hat": [Color(0.85, 0.75, 0.95), Color(0.35, 0.55, 1.0), Color(0.5, 0.25, 0.8)]},
	"altar": {"hat_kind": "helmet", "top": Color(1.0, 0.95, 0.6),
		"body": [Color(0.5, 0.32, 0.16), Color(0.66, 0.46, 0.2), Color(0.36, 0.22, 0.12)],
		"hat": [Color(1.0, 0.8, 0.25), Color(1.0, 0.9, 0.45), Color(0.9, 0.62, 0.15)]},
	"cloud": {"hat_kind": "beanie", "top": Color(1.0, 0.9, 0.25),
		"body": [Color(0.6, 0.42, 0.3), Color(0.75, 0.55, 0.4), Color(0.45, 0.32, 0.28)],
		"hat": [Color(1.0, 1.0, 1.0), Color(0.75, 0.88, 1.0), Color(0.85, 0.85, 0.95)]},
	"space": {"hat_kind": "helmet", "top": Color(1.0, 0.3, 0.35),
		"body": [Color(0.4, 0.68, 0.35), Color(0.55, 0.8, 0.45), Color(0.28, 0.5, 0.3)],
		"hat": [Color(0.75, 0.92, 1.0), Color(0.85, 0.95, 1.0), Color(0.6, 0.75, 0.9)]},
	"shadow": {"hat_kind": "horns", "top": Color(0.8, 0.4, 1.0),
		"body": [Color(0.24, 0.2, 0.28), Color(0.34, 0.26, 0.42), Color(0.14, 0.11, 0.18)],
		"hat": [Color(0.45, 0.2, 0.65), Color(0.6, 0.3, 0.85), Color(0.3, 0.12, 0.45)]},
}


## 각성 중 스킬 모양: 영웅마다 각성 빛깔로 꼬리·반짝이·터지는 자리 장식이 바뀌어요 (2026-12-15 오빠: "각성일 때는 스킬 나가는 모양이 멋지게")
const GOD_COL := {
	"prince": Color(1.0, 0.85, 0.25), "kid": Color(1.0, 0.55, 0.8), "runny": Color(1.0, 0.7, 0.15),
	"gassy": Color(0.55, 0.95, 0.35), "icy": Color(0.6, 0.9, 1.0), "rock": Color(1.0, 0.6, 0.25),
	"ddongyeon": Color(1.0, 0.45, 0.9), "ddonggun": Color(1.0, 0.4, 0.3),
}
var _god_on := false
var _god_fx_cd := 0.0


func _god_color() -> Color:
	return GOD_COL.get(_hero_id, Color(1.0, 0.85, 0.25))


## 반짝이는 네 갈래 별 (십자로 겹친 얇은 판), 점점 작아지며 사라져요
func _god_sparkle(p: Vector3, size: float, col: Color, life := 0.35) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	var m := Kit.mat(col.lightened(0.35), 2.2, 0.4, false, false)
	for a in 2:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 0.16, 0.16) if a == 0 else Vector3(0.16, 1.0, 0.16)
		b.mesh = bm
		b.material_override = m
		n.add_child(b)
	n.scale = Vector3.ONE * size
	add_child(n)
	_fx.append({"node": n, "life": life, "max": life, "kind": "puff", "s": size})


## 각성 중 영웅마다 다른 3D 조각 (2026-12-15 오빠: "각성 전이랑 똑같아"). 모양·움직임이 영웅 성격대로예요.
## 반환: 조각 노드. g=중력(+는 떨어짐, -는 떠오름), spin=빙글 속도, grow=커지는 정도
func _god_bit_node(hid: String) -> Node3D:
	var n := Node3D.new()
	match hid:
		"prince":    # 금빛 작은 왕관
			var gold := Color(1.0, 0.82, 0.2)
			Kit.cylinder(n, 0.16, 0.16, 0.12, gold, Vector3.ZERO, 1.4, false)
			for k in 3:
				var a := k * TAU / 3.0
				Kit.spike(n, 0.06, 0.2, gold, Vector3(cos(a) * 0.13, 0.06, sin(a) * 0.13), Vector3.UP, false)
		"kid":    # 분홍 꽃잎과 초록 잎
			if randf() < 0.6:
				Kit.sphere(n, 0.16, Color(1.0, 0.5, 0.75), Vector3.ZERO, Vector3(1.0, 0.22, 0.6), 0.8, false)
			else:
				Kit.sphere(n, 0.16, Color(0.4, 0.85, 0.3), Vector3.ZERO, Vector3(1.1, 0.2, 0.5), 0.6, false)
		"runny":    # 똥물 방울
			Kit.sphere(n, 0.13, Color(0.78, 0.55, 0.1), Vector3.ZERO, Vector3.ONE, 0.9, false)
			Kit.spike(n, 0.1, 0.22, Color(0.78, 0.55, 0.1), Vector3(0, 0.1, 0), Vector3.UP, false)
		"gassy":    # 초록 방귀 구름
			var gm := Color(0.55, 0.95, 0.3, 0.7)
			for c in [Vector3(0, 0, 0), Vector3(0.14, 0.04, 0.05), Vector3(-0.12, 0.02, -0.06)]:
				var b := Kit.sphere(n, 0.15, gm, c, Vector3.ONE, 0.5, false)
				Kit.fade(b, 0.2)
		"icy":    # 얼음 결정 (양쪽이 뾰족)
			var ic := Color(0.7, 0.93, 1.0)
			Kit.spike(n, 0.08, 0.3, ic, Vector3.ZERO, Vector3.UP, false)
			Kit.spike(n, 0.08, 0.3, ic, Vector3.ZERO, Vector3.DOWN, false)
			Kit.box(n, Vector3(0.22, 0.03, 0.03), ic.lightened(0.3), Vector3.ZERO, 1.2, false)
		"rock":    # 돌 조각과 불똥
			if randf() < 0.65:
				Kit.box(n, Vector3(0.2, 0.15, 0.18), Color(0.5, 0.4, 0.33), Vector3.ZERO, 0.0, true).rotation = Vector3(randf(), randf(), randf()) * 3.0
			else:
				Kit.sphere(n, 0.07, Color(1.0, 0.55, 0.15), Vector3.ZERO, Vector3.ONE, 2.0, false)
		"ddongyeon":    # 작은 UFO
			Kit.sphere(n, 0.17, Color(1.0, 0.5, 0.9), Vector3.ZERO, Vector3(1.0, 0.3, 1.0), 1.0, false)
			Kit.sphere(n, 0.09, Color(0.6, 1.0, 1.0), Vector3(0, 0.05, 0), Vector3.ONE, 1.4, false)
		"ddonggun":    # 아령
			var rd := Color(1.0, 0.4, 0.3)
			var bar := Kit.cylinder(n, 0.03, 0.03, 0.34, Color(0.35, 0.35, 0.4), Vector3.ZERO, 0.0, false)
			bar.rotation.z = PI * 0.5
			Kit.sphere(n, 0.11, rd, Vector3(0.17, 0, 0), Vector3.ONE, 0.8, false)
			Kit.sphere(n, 0.11, rd, Vector3(-0.17, 0, 0), Vector3.ONE, 0.8, false)
		_:
			Kit.sphere(n, 0.12, _god_color(), Vector3.ZERO, Vector3.ONE, 1.5, false)
	return n


## 영웅별 조각의 움직임: [중력, 빙글, 커짐, 수명, 크기]
const GOD_BIT_MOVE := {
	"prince": [0.0, 7.0, 0.0, 0.5, 1.0], "kid": [1.6, 5.0, 0.0, 0.7, 1.1], "runny": [9.0, 0.0, 0.0, 0.5, 1.0],
	"gassy": [-1.2, 1.0, 1.0, 0.6, 0.5], "icy": [1.8, 4.0, 0.0, 0.7, 1.0], "rock": [10.0, 8.0, 0.0, 0.45, 1.0],
	"ddongyeon": [-0.5, 9.0, 0.0, 0.6, 1.0], "ddonggun": [8.0, 12.0, 0.0, 0.5, 1.0],
}


func _god_bit(p: Vector3, vel := Vector3.ZERO) -> void:
	if _fx.size() > 100:
		return
	var mv: Array = GOD_BIT_MOVE.get(_hero_id, GOD_BIT_MOVE.prince)
	var n := _god_bit_node(_hero_id)
	n.position = p
	n.scale = Vector3.ONE * float(mv[4]) * 1.8    # 한눈에 보이게 (스킬 크기는 그대로, 조각만)
	n.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU) if _hero_id != "kid" else Vector3(0, randf() * TAU, 0)
	add_child(n)
	var life: float = float(mv[3])
	_fx.append({"node": n, "life": life, "max": life, "kind": "drift", "vel": vel + Vector3(randf_range(-0.5, 0.5), randf_range(0.0, 0.6), randf_range(-0.5, 0.5)),
		"g": float(mv[0]), "spin": float(mv[1]), "grow": float(mv[2]), "s": float(mv[4]) * 1.8})


## 스킬이 터질 때 영웅 고유 조각이 사방으로 (효과 수 제한, 고리는 헷갈려서 뺌 12-15)
func _god_accent(p: Vector3, r: float) -> void:
	if not _god_on or _god_fx_cd > 0.0 or _fx.size() > 90:
		return
	_god_fx_cd = 0.12
	var n := clampi(int(r * 1.2), 4, 7)
	for k in n:
		var a := k * TAU / n + randf() * 0.4
		var d := Vector3(cos(a), 0.0, sin(a))
		_god_bit(p + d * r * 0.5 + Vector3(0, 0.4, 0), d * 2.2 + Vector3(0, 1.8, 0))


## 스킬이 몸에서 나가는 순간 (각성 중): 나가는 방향으로 영웅 고유 조각이 튀어요
func _god_muzzle(vel: Vector2) -> void:
	if vel.length() < 1.0:
		return
	var d := Vector3(vel.x, 0, vel.y).normalized()
	for k in 4:
		_god_bit(hero3 + d * 0.7 + Vector3(0, 0.6, 0), d * 3.5 + Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)))


func _put(mm: MultiMesh, i: int, basis: Basis, origin: Vector3, color: Color) -> void:
	mm.set_instance_transform(i, Transform3D(basis, origin))
	mm.set_instance_color(i, color)


var _hit_on := false
var _hit_xf := Basis.IDENTITY
var _hit_at := Vector3.ZERO


## 맞은 적은 몸 전체(몸통·모자·눈)를 발밑 기준으로 함께 눌러서 놓아요
func _put_hit(mm: MultiMesh, i: int, basis: Basis, origin: Vector3, color: Color) -> void:
	if _hit_on:
		_put(mm, i, _hit_xf * basis, _hit_at + _hit_xf * (origin - _hit_at), color)
	else:
		_put(mm, i, basis, origin, color)


func _sync_enemies(rules) -> void:
	var body: MultiMesh = _mm.body.multimesh
	var helmet: MultiMesh = _mm.helmet.multimesh
	var eye: MultiMesh = _mm.eye.multimesh
	var pupil: MultiMesh = _mm.pupil.multimesh
	var plume: MultiMesh = _mm.plume.multimesh
	var n := 0
	var seen := {}
	_aim_seen.clear()
	for e in rules.enemies:
		if e.boss:
			seen[e.id] = true
			_sync_boss(e, rules)
			continue
		if n >= MAX_INST:
			break
		var p := to3(e.pos)
		var to: Vector3 = hero3 - p
		var yaw := atan2(to.x, to.z)
		var s: float = e.radius * 3.2 * K / 1.4
		var bob := absf(sin(_t * 9.0 + e.id)) * 0.08
		var rot := Basis(Vector3.UP, yaw)
		var tt := float(e.get("trip_t", 0.0))    # 바나나에 넘어진 적: 뒤로 뱅글 돌고 통통 튀어요
		var hop := 0.0
		if tt > 0.0:
			var kt := 1.0 - tt / Rules.TRIP_TIME
			if kt < 0.57:    # 뒤로 뱅글뱅글 날아가요
				var kf := kt / 0.57
				rot = rot * Basis(Vector3.FORWARD, kf * TAU * 2.0)
				hop = sin(kf * PI) * 0.9
			else:    # 벌러덩 누워서 움찔움찔 버둥거려요 (2026-11-29 사용자: "바로 사라지지 말고 좀 움찔")
				rot = rot * Basis(Vector3.FORWARD, PI * 0.5 + sin(_t * 38.0 + e.id) * 0.28)
				hop = absf(sin(_t * 26.0 + e.id)) * 0.08
		elif float(e.get("bump_t", 0.0)) > 0.0:    # 세게 밀린 적: 붕 떠서 뒤로 젖혀지며 날아가요
			var kb := 1.0 - float(e.bump_t) / Rules.BUMP_TIME
			var away: Vector2 = (e.pos - _hero_pos()).normalized()
			var tilt_axis := Vector3(away.y, 0, -away.x)
			if tilt_axis.length_squared() > 0.001:
				rot = Basis(tilt_axis.normalized(), sin(kb * PI) * 1.1) * rot
			hop = sin(kb * PI) * 0.7
		if float(e.get("spin_t", 0.0)) > 0.0:    # 방귀 개그: 뱅글뱅글 돌거나 뒤로 미끄덩 (그림만)
			var ks := 1.0 - float(e.spin_t) / Rules.SPIN_TIME
			if int(e.id) % 2 == 0:
				rot = Basis(Vector3.UP, ks * TAU * 2.0) * rot
				hop = sin(ks * PI) * 0.25
			else:
				rot = rot * Basis(Vector3.RIGHT, -sin(ks * PI) * 0.7)
				hop = sin(ks * PI) * 0.1
		var look: Dictionary = ENEMY_LOOKS.get(String(ST.props), ENEMY_LOOKS.yard)
		var ki := 1 if (e.kind == "runner" or e.kind == "archer" or e.kind == "mortar") else (2 if e.kind == "brute" else 0)
		var col: Color = look.body[ki]
		var hcol: Color = look.hat[ki]
		if e.kind == "archer":    # 원거리 똥: 무대 색에 밝은 모자, 겨눌 때 몸이 빨개져요
			hcol = (look.top as Color)
			if float(e.get("wind", 0.0)) > 0.0:
				col = col.lerp(Color(1, 0.3, 0.25), 0.6)
		if e.kind == "mortar":    # 포격 똥: 어두운 몸에 주황 모자, 겨눌 때 몸이 주황빛
			col = col.darkened(0.25)
			hcol = Color(1.0, 0.6, 0.15)
			if float(e.get("wind", 0.0)) > 0.0:
				col = col.lerp(Color(1, 0.55, 0.1), 0.6)
		var tcol: Color = look.top
		if float(e.get("slow_until", 0.0)) > rules.time:
			col = col.lerp(Color(0.62, 0.86, 1.0), 0.65)
			hcol = hcol.lerp(Color(0.8, 0.95, 1.0), 0.6)
		if e.flash > 0.0:
			var white := clampf(float(e.flash) / 0.12 * 1.3, 0.0, 0.85)    # 하얗게 번쩍했다가 스르르 제 색으로
			col = col.lerp(Color.WHITE, white)
			hcol = hcol.lerp(Color.WHITE, white)
		var base := p + Vector3(0, bob + hop, 0) * s
		_hit_on = e.flash > 0.0 and float(e.flash) < 0.12
		if _hit_on:    # 맞으면 꾹 눌리며 뒤로 젖혀졌다가 돌아와요
			var hk := sin(clampf(float(e.flash) / 0.12, 0.0, 1.0) * PI)
			var back: Vector3 = -to.normalized() if to.length_squared() > 0.001 else Vector3.BACK
			_hit_xf = Basis(Vector3(back.z, 0, -back.x), 0.22 * hk) * Basis.from_scale(Vector3(1.0 + 0.14 * hk, 1.0 - 0.2 * hk, 1.0 + 0.14 * hk))
			_hit_at = p
		if (e.kind == "archer" or e.kind == "mortar") and float(e.get("wind", 0.0)) > 0.0:
			_aim_mark(e, base, s)
			_aim_seen[e.id] = true
		var bald: bool = e.has("hat_off")
		if e.has("hat_pop"):    # 모자가 휙 날아가요 (한 번만)
			e.erase("hat_pop")
			_hat_fly(base + Vector3(0, 1.3 * s, 0), hcol, s)
		for ti in 3:
			var t: Array = TIERS[ti]
			_put_hit(body, n * 3 + ti, rot * Basis.from_scale(Vector3(t[0], t[0] * t[2], t[0] * 0.9) * s), base + Vector3(0, t[1], 0) * s, col)
		match String(look.hat_kind):
			"mushroom":    # 방귀 숲: 커다란 버섯 갓 + 새싹
				_put_hit(helmet, n, rot * Basis.from_scale(Vector3(0.58, 0.26, 0.58) * s), base + Vector3(0, 1.34, 0) * s, hcol)
				_put_hit(plume, n * 2, rot * Basis(Vector3.RIGHT, 0.4) * Basis.from_scale(Vector3(0.07, 0.16, 0.07) * s), base + rot * (Vector3(0.12, 1.66, 0) * s), tcol)
				_put_hit(plume, n * 2 + 1, rot * Basis(Vector3.RIGHT, -0.4) * Basis.from_scale(Vector3(0.07, 0.16, 0.07) * s), base + rot * (Vector3(-0.12, 1.66, 0) * s), tcol)
			"beanie":      # 얼음 동굴: 털모자 + 고드름 뿔
				_put_hit(helmet, n, rot * Basis.from_scale(Vector3(0.38, 0.3, 0.38) * s), base + Vector3(0, 1.32, 0) * s, hcol)
				_put_hit(plume, n * 2, rot * Basis.from_scale(Vector3(0.09, 0.24, 0.09) * s), base + Vector3(0, 1.68, 0) * s, tcol)
				_put_hit(plume, n * 2 + 1, Basis.from_scale(Vector3.ZERO), base, tcol)
			"horns":       # 똥 화산: 불꽃 왕관 + 뿔 두 개
				_put_hit(helmet, n, rot * Basis.from_scale(Vector3(0.3, 0.12, 0.3) * s), base + Vector3(0, 1.3, 0) * s, hcol)
				for k3 in 2:
					var hx := -0.2 if k3 == 0 else 0.2
					_put_hit(plume, n * 2 + k3, rot * Basis(Vector3.BACK, -hx * 2.2) * Basis.from_scale(Vector3(0.08, 0.22, 0.08) * s), base + rot * (Vector3(hx, 1.45, 0) * s), tcol)
			_:             # 성 안 마당: 투구 + 빨간 깃털
				_put_hit(helmet, n, rot * Basis.from_scale(Vector3(0.36, 0.2, 0.36) * s), base + Vector3(0, 1.32, 0) * s, hcol)
				_put_hit(plume, n * 2, rot * Basis.from_scale(Vector3(0.1, 0.2, 0.1) * s), base + Vector3(0, 1.6, 0) * s, tcol)
				_put_hit(plume, n * 2 + 1, Basis.from_scale(Vector3.ZERO), base, tcol)
		if bald:    # 모자를 잃은 졸개: 맨머리로 (모자·깃털 숨김)
			_put_hit(helmet, n, Basis.from_scale(Vector3.ZERO), base, hcol)
			_put_hit(plume, n * 2, Basis.from_scale(Vector3.ZERO), base, tcol)
			_put_hit(plume, n * 2 + 1, Basis.from_scale(Vector3.ZERO), base, tcol)
		for k2 in 2:
			var sx := -0.17 if k2 == 0 else 0.17
			_put_hit(eye, n * 2 + k2, Basis.from_scale(Vector3.ONE * 0.13 * s), base + rot * (Vector3(sx, 1.0, 0.38) * s), Color(1, 0.95, 0.8))
			_put_hit(pupil, n * 2 + k2, Basis.from_scale(Vector3.ONE * 0.07 * s), base + rot * (Vector3(sx, 1.02, 0.49) * s), Color(0.1, 0.02, 0.02))
		n += 1
	body.visible_instance_count = n * 3
	helmet.visible_instance_count = n
	plume.visible_instance_count = n * 2
	eye.visible_instance_count = n * 2
	pupil.visible_instance_count = n * 2
	for id in _bosses.keys():
		if not seen.has(id):
			var node: Node3D = _bosses[id]
			bskill_clear(int(id))
			_boss_down(node)
			_bosses.erase(id)


## 방귀 맞은 졸개의 모자가 빙글 날아가요 (한꺼번에 몇 개 안 만들고, 파편처럼 곧 사라져요)
var _hat_say_ms := 0


func _hat_fly(at: Vector3, col: Color, s: float) -> void:
	if _debris.size() > 40:
		return
	var d := Kit.sphere(self, 0.2 * maxf(s * 2.0, 0.6), col, at, Vector3(1.5, 0.45, 1.5), 0.0)
	_debris.append({"node": d, "v": Vector3(randf_range(-2.0, 2.0), randf_range(5.0, 7.0), randf_range(-1.0, 1.0)), "life": 0.9})
	var now := Time.get_ticks_msec()
	if now - _hat_say_ms > 900:    # 말풍선은 가끔만 (적이 많아도 글자로 뒤덮이지 않게)
		_hat_say_ms = now
		comic(screen_of(Vector2(at.x, at.z) / K) + Vector2(0, -60), Gags.pick(Gags.HAT_LINES), Color(1, 0.9, 0.6), 0.4)


# ------------------------------------------------------------------ 보스

func _sync_boss(e: Dictionary, rules = null) -> void:
	if not _bosses.has(e.id):
		match e.kind:
			"demon":
				_bosses[e.id] = _make_dragon_boss(String(ST.final) == "dragon_final", rules.boss_color("demon") if rules != null else Color(0, 0, 0, 0)) if ST.has("final") else _make_demon()
			"mutant":
				_bosses[e.id] = _make_mutant()
			"octo":
				_bosses[e.id] = _make_octo()
			"bat":
				_bosses[e.id] = _make_bat()
			"golem":
				_bosses[e.id] = _make_golem()
			"wyrm":
				_bosses[e.id] = _make_wyrm()
			_:
				_bosses[e.id] = _make_captain()
		# 대마왕은 8·9번 무대처럼 무대 색이 정해진 곳에서만 꾸며요 (1~5번 대마왕 모습은 그대로)
		_boss_aura(_bosses[e.id], e.kind in ["demon", "mutant", "octo"])
		_bosses[e.id].set_meta("born", _t)    # 등장: 하늘에서 쿵 떨어져요
		if rules != null and e.kind != "mutant" and e.kind != "octo" and (e.kind != "demon" or (not ST.has("final") and rules.boss_color("demon").a > 0.0)):
			_stage_boss_look(_bosses[e.id], rules.boss_color(String(e.kind)))
	var n: Node3D = _bosses[e.id]
	var p := to3(e.pos)
	n.position = p
	var to: Vector3 = hero3 - p
	n.rotation.y = atan2(to.x, to.z)
	var s: float = e.radius * 3.0 * K / 2.0
	if e.kind == "bat":    # 박쥐 왕은 졸개와 헷갈리지 않게 더 크게, 무사 대장도 살짝
		s *= 1.5
	elif e.kind == "captain":
		s *= 1.22
	var squash := 1.0 + sin(_t * 6.0) * 0.04
	n.scale = Vector3(s, s * squash, s)
	var age: float = _t - float(n.get_meta("born", -9.0))
	if age < 0.75:
		var kf := age / 0.55
		if kf < 1.0:
			n.position.y += 5.0 * (1.0 - kf * kf)
			n.scale *= Vector3(0.85, 1.2, 0.85)
		else:
			var kl := (age - 0.55) / 0.2    # 착지: 납작하게 찌그러졌다 돌아와요
			n.scale *= Vector3(1.0 + 0.25 * (1.0 - kl), 1.0 - 0.25 * (1.0 - kl), 1.0 + 0.25 * (1.0 - kl))
			if not n.has_meta("landed"):
				n.set_meta("landed", true)
				var lc: Color = AURA_COLORS.get(String(ST.props), Color(1, 0.4, 0.3))
				burst(p + Vector3(0, 0.3, 0), lc, 24, 1.8)
				burst(p + Vector3(0, 0.3, 0), Color(0.55, 0.3, 0.12), 14, 1.5)
				hit_stop(0.06)
	# 몸동작: 준비 중엔 뒤로 젖히며 부들부들, 터지는 순간엔 앞으로 쿵 내리꽂아요
	var lean := 0.0
	if e.has("skill_zones"):    # 스킬 준비 중: 부들부들 커졌다 작아졌다 (곧 터진다는 신호)
		n.scale *= 1.0 + 0.1 * sin(_t * 22.0)
		lean = -0.28
		n.position.y += 0.12
	var la: float = _t - float(n.get_meta("lunge", -9.0))
	if la < 0.3:
		lean = 0.42 * (1.0 - la / 0.3)
		n.scale *= Vector3(1.0 - 0.1 * (1.0 - la / 0.3), 1.0 + 0.12 * (1.0 - la / 0.3), 1.0 - 0.1 * (1.0 - la / 0.3))
	n.rotation.x = lerpf(n.rotation.x, lean, 0.35)
	var body: Node3D = n.get_node("Body")
	if n.has_node("Aura"):
		var au: Node3D = n.get_node("Aura")
		au.rotation.y = _t * 0.9
		var pu := 1.0 + 0.06 * sin(_t * 4.0)
		au.scale = Vector3(pu, 1.0, pu)
	var white: bool = e.flash > 0.0
	for part in n.get_meta("parts"):
		var mi: MeshInstance3D = part
		mi.material_override = Kit.mat(Color(1, 1, 1) if white else n.get_meta("color", POOP))
	if n.has_meta("wings"):
		for w in n.get_meta("wings"):
			(w as Node3D).rotation.z = (w as Node3D).get_meta("side") * (-0.3 + sin(_t * 14.0) * 0.5)
	if n.has_meta("bubbles"):
		Mutant3D.sway(n.get_meta("bubbles"), _t)
	if n.has_meta("octo"):
		Octo3D.sway(n.get_meta("octo"), _t, e.flash > 0.0, _raid_mat != null)
		return
	if _raid_mat != null:
		_raid_mat.albedo_color.a = 0.22 + 0.2 * (0.5 + 0.5 * sin(_t * 12.0))
	if n.has_meta("dragon"):
		var dg = n.get_meta("dragon")
		if white:
			dg.flash = 0.08
		var swoop: bool = e.has("dash") and e.dash < 0.0
		dg.wings_up = swoop or sin(_t * 0.7) > 0.3
		dg.mouth_open = 0.9 if swoop else 0.35 + sin(_t * 2.5) * 0.25
		dg.angry = 0.6 if swoop else 0.15
		body.position.y = (0.35 if swoop else 0.0) + absf(sin(_t * 2.0)) * 0.05
		return
	if e.has("dash") and e.dash < 0.0:
		n.scale *= Vector3(0.9, 0.9, 1.25)
	body.position.y = absf(sin(_t * 5.0)) * 0.08


## 쓰러지는 보스: 번쩍이며 부들부들 떨다가 부풀어 오르고 팡! 터져요 (0.9초). 무대 색 파편이 사방으로 튀어요.
var _dying: Array = []


func _boss_down(node: Node3D) -> void:
	var col: Color = AURA_COLORS.get(String(ST.props), Color(1, 0.4, 0.3))
	if node.has_node("Aura"):
		node.get_node("Aura").queue_free()
	burst(node.position + Vector3(0, 1, 0), Color(0.55, 0.3, 0.12), 18, 1.6)
	hit_stop(0.1)
	_dying.append({"node": node, "t": 0.0, "col": col, "s": node.scale, "p": node.position, "w2": false})


func _step_dying(delta: float) -> void:
	for d in _dying.duplicate():
		d.t += delta
		var node: Node3D = d.node
		var k: float = minf(d.t / 0.9, 1.0)
		node.position = (d.p as Vector3) + Vector3(sin(d.t * 70.0), 0, cos(d.t * 83.0)) * 0.05 * (1.0 + k * 3.0)
		var swell := 1.0 + 0.22 * k * k if k < 0.9 else 1.0 + 0.22 * 0.81 * (1.0 - (k - 0.9) * 10.0)
		node.scale = (d.s as Vector3) * swell
		var white: bool = int(d.t * 18.0) % 2 == 0
		if node.has_meta("parts") and not node.has_meta("octo"):
			for part in node.get_meta("parts"):
				(part as MeshInstance3D).material_override = Kit.mat(Color(1, 1, 1) if white else node.get_meta("color", POOP), 1.5 if white else 0.0)
		if not d.w2 and k > 0.5:
			d.w2 = true
			burst(node.position + Vector3(0, 1.2, 0), d.col, 22, 1.8)
		if k >= 1.0:
			var at: Vector3 = (d.p as Vector3) + Vector3(0, 1.1, 0)
			burst(at, d.col, 40, 3.0)
			burst(at, Color(1, 0.9, 0.5), 24, 2.4)
			burst(at, Color(0.55, 0.3, 0.12), 24, 2.2)
			node.queue_free()
			_dying.erase(d)


## 보스 발밑 기운: 무대 색으로 빛나는 고리 두 겹과 사방 뾰족 빛 (불투명이라 어느 렌더러에서도 안 끊겨요)
const AURA_COLORS := {"yard": Color(1.0, 0.35, 0.3), "forest": Color(0.6, 1.0, 0.3), "ice": Color(0.5, 0.9, 1.0), "lava": Color(1.0, 0.5, 0.1),
	"lair": Color(0.75, 0.4, 1.0), "nest": Color(1.0, 0.7, 0.35), "altar": Color(1.0, 0.85, 0.3), "cloud": Color(1.0, 0.95, 0.6),
	"space": Color(0.5, 1.0, 0.8), "shadow": Color(0.8, 0.3, 1.0)}


func _boss_aura(n: Node3D, big: bool) -> void:
	var col: Color = AURA_COLORS.get(String(ST.props), Color(1, 0.4, 0.3))
	var au := Node3D.new()
	au.name = "Aura"
	n.add_child(au)
	var r := 1.5 if big else 1.25
	Kit.torus(au, r - 0.05, r + 0.05, col, Vector3(0, 0.03, 0), 0.9, false)
	Kit.torus(au, r * 0.72 - 0.03, r * 0.72 + 0.03, col.lightened(0.15), Vector3(0, 0.03, 0), 0.7, false)
	for k in 8:
		var a := k * TAU / 8.0
		var sp := Kit.spike(au, 0.09, 0.32 if k % 2 == 0 else 0.2, col, Vector3(cos(a) * (r + 0.12), 0.04, sin(a) * (r + 0.12)), Vector3(cos(a), 0.0, sin(a)), false)
		sp.material_override = Kit.mat(col, 1.0)


## 무대마다 중간 보스 모습이 달라요: 몸 색 + 무대 장식 (숲 = 버섯과 새싹, 얼음 = 고드름, 화산 = 불꽃)
func _stage_boss_look(n: Node3D, col: Color) -> void:
	if col.a > 0.0:
		n.set_meta("color", col)
	var body: Node3D = n.get_node("Body")
	match String(ST.props):
		"forest":
			Kit.cylinder(body, 0.06, 0.08, 0.5, Color(0.9, 0.85, 0.7), Vector3(0.35, 1.75, 0))
			Kit.sphere(body, 0.35, Color(0.9, 0.2, 0.2), Vector3(0.35, 2.0, 0), Vector3(1, 0.5, 1))
			for k in 3:
				Kit.sphere(body, 0.06, Color(1, 1, 1), Vector3(0.25 + k * 0.1, 2.12, 0.15 - k * 0.12), Vector3.ONE, 0.0, false)
			Kit.sphere(body, 0.2, Color(0.4, 0.8, 0.3), Vector3(-0.3, 1.85, 0), Vector3(1.6, 0.4, 0.8))
		"ice":
			for k in 5:
				var a := -0.6 + k * 0.3
				Kit.spike(body, 0.1, 0.6, Color(0.75, 0.95, 1.0), Vector3(sin(a) * 0.5, 1.6 + cos(a) * 0.2, 0), Vector3(sin(a), 1.0, 0)).material_override = Kit.mat(Color(0.75, 0.95, 1.0), 0.6)
		"lava":
			for k in 4:
				var a := -0.6 + k * 0.4
				Kit.spike(body, 0.13, 0.55 + (k % 2) * 0.3, Color(1, 0.45, 0.1), Vector3(sin(a) * 0.45, 1.6, 0), Vector3(sin(a) * 0.5, 1.0, 0), false).material_override = Kit.mat(Color(1, 0.5, 0.1), 2.2)
		"nest":
			# 둥지: 머리에 나뭇가지 두 개
			for sx in [-1.0, 1.0]:
				var tw := Kit.cylinder(body, 0.04, 0.05, 0.7, Color(0.45, 0.3, 0.16), Vector3(sx * 0.25, 1.8, 0))
				tw.rotation.z = sx * -0.5
		"altar":
			# 제단: 금빛 고리
			Kit.torus(body, 0.4, 0.5, Color(1, 0.85, 0.3), Vector3(0, 2.0, 0), 1.5, false)
		"cloud":
			# 구름 왕국: 머리 위 작은 구름 + 번개
			for k in 3:
				Kit.sphere(body, 0.2, Color(1, 1, 1), Vector3(-0.22 + k * 0.22, 2.15 + (k % 2) * 0.08, 0), Vector3(1, 0.75, 1))
			Kit.spike(body, 0.08, 0.4, Color(1, 0.9, 0.2), Vector3(0.1, 2.0, 0), Vector3(0.3, -1, 0), false).material_override = Kit.mat(Color(1, 0.9, 0.2), 2.0)
		"space":
			# 우주 똥별: 더듬이 두 개와 반짝 구슬
			for sx in [-1.0, 1.0]:
				Kit.spike(body, 0.04, 0.6, Color(0.75, 0.9, 0.6), Vector3(sx * 0.2, 1.75, 0), Vector3(sx * 0.4, 1, 0))
				Kit.sphere(body, 0.1, Color(1, 0.35, 0.45), Vector3(sx * 0.42, 2.3, 0), Vector3.ONE, 2.2, false)
		"shadow":
			# 그림자 제국: 보라로 빛나는 눈썹 뿔 + 보라 불꽃
			for sx in [-1.0, 1.0]:
				Kit.spike(body, 0.1, 0.45, Color(0.3, 0.15, 0.45), Vector3(sx * 0.3, 1.85, 0), Vector3(sx * 0.5, 1, 0))
			Kit.spike(body, 0.16, 0.5, Color(0.75, 0.35, 1.0), Vector3(0, 2.0, 0), Vector3.UP, false).material_override = Kit.mat(Color(0.75, 0.35, 1.0), 2.0)
		"lair":
			# 원작 드래곤처럼 등에 보라 가시
			for k in 5:
				Kit.spike(body, 0.12, 0.45 + (k % 2) * 0.2, Color(0.55, 0.3, 0.85), Vector3(0, 1.1 + k * 0.18, -0.5 + k * 0.05), Vector3(0, 0.6, -1.0))


func hit_boss(_e: Dictionary) -> void:
	pass


func _make_captain() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	Kit.shadow(n, 0.9)
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	var parts: Array = []
	for t in TIERS:
		parts.append(Kit.sphere(body, t[0] * 1.25, POOP, Vector3(0, t[1] * 1.25, 0), Vector3(1, t[2], 0.9)))
	# 금 투구와 빨간 망토 (제안)
	Kit.sphere(body, 0.5, Color(1, 0.78, 0.12), Vector3(0, 1.62, 0), Vector3(1, 0.6, 1))
	Kit.spike(body, 0.14, 0.6, Color(0.85, 0.05, 0.1), Vector3(0, 1.85, 0), Vector3(0, 1, -0.3))
	var cape := Kit.prism(body, Vector3(1.6, 1.6, 0.12), Color(0.8, 0.1, 0.12), Vector3(0, 0.9, -0.6))
	cape.rotation.x = -0.15
	for sx in [-0.2, 0.2]:
		Kit.fierce_eye(body, Vector3(sx, 1.05, 0.6), 0.13, Color(1, 0.95, 0.8), Color(0.1, 0.02, 0.02))
		Kit.brow(body, Vector3(sx, 1.22, 0.66), 0.26, 0.45 if sx > 0 else -0.45)
	var blade := Kit.box(body, Vector3(0.12, 1.6, 0.05), Color(0.85, 0.9, 1.0), Vector3(0.85, 1.2, 0.3))
	blade.material_override = Kit.metal(Color(0.85, 0.9, 1.0))
	n.set_meta("parts", parts)
	return n


## 똥 박쥐 왕: 커다란 박쥐 날개를 퍼덕이며 지그재그로 날아와요
func _make_bat() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	Kit.shadow(n, 0.8)
	var body := Node3D.new()
	body.name = "Body"
	body.position.y = 0.7
	n.add_child(body)
	var parts: Array = []
	for t in [[0.55, 0.3, 0.6], [0.42, 0.75, 0.65], [0.28, 1.05, 0.7]]:
		parts.append(Kit.sphere(body, t[0], Color(0.42, 0.25, 0.3), Vector3(0, t[1], 0), Vector3(1, t[2], 0.9)))
	for sx in [-1.0, 1.0]:
		Kit.spike(body, 0.1, 0.4, Color(0.3, 0.12, 0.2), Vector3(sx * 0.22, 1.2, 0), Vector3(sx * 0.3, 1, 0))
		Kit.fierce_eye(body, Vector3(sx * 0.16, 0.85, 0.42), 0.11, Color(1, 0.9, 0.3), Color(0.7, 0.05, 0.05))
	var wings: Array = []
	for sx in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 0.4, 0.7, -0.1)
		w.set_meta("side", sx)
		body.add_child(w)
		var mem := Kit.prism(w, Vector3(1.6, 0.9, 0.05), Color(0.35, 0.1, 0.3), Vector3(sx * 0.85, 0.1, 0))
		mem.rotation.z = sx * -0.25
		for i in 3:
			Kit.spike(w, 0.04, 1.3 - i * 0.3, Color(0.18, 0.05, 0.15), Vector3.ZERO, Vector3(sx * (1.0 - i * 0.15), 0.6 - i * 0.4, 0))
		wings.append(w)
	n.set_meta("parts", parts)
	n.set_meta("wings", wings)
	n.set_meta("color", Color(0.42, 0.25, 0.3))
	return n


## 바위 똥 골렘: 회색 돌 덩어리 똥, 이끼와 빛나는 눈
func _make_golem() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	Kit.shadow(n, 1.1)
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	var stone := Color(0.5, 0.48, 0.5)
	var parts: Array = []
	for t in [[0.95, 0.5, 0.6], [0.75, 1.2, 0.62], [0.52, 1.75, 0.7]]:
		parts.append(Kit.sphere(body, t[0], stone, Vector3(0, t[1], 0), Vector3(1, t[2], 0.95)))
	for i in 7:
		var a := i * 0.9
		Kit.box(body, Vector3(0.3, 0.25, 0.3), stone.darkened(0.25), Vector3(cos(a) * 0.8, 0.4 + (i % 3) * 0.45, sin(a) * 0.7)).rotation = Vector3(a, a * 0.5, 0)
	Kit.sphere(body, 0.4, Color(0.35, 0.5, 0.22), Vector3(0.2, 2.0, 0.1), Vector3(1.2, 0.35, 1.0))
	for sx in [-0.22, 0.22]:
		Kit.sphere(body, 0.11, Color(1, 0.55, 0.1), Vector3(sx, 1.5, 0.55), Vector3.ONE, 2.5, false)
	for sx in [-1.0, 1.0]:
		Kit.sphere(body, 0.38, stone.darkened(0.1), Vector3(sx * 1.05, 1.0, 0.2), Vector3(1, 1.2, 1))
	n.set_meta("parts", parts)
	n.set_meta("color", stone)
	return n


## 꼬마 보라 드래곤: 가시 머리, 가끔 확 돌진
func _make_wyrm() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	Kit.shadow(n, 0.9)
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	var purple := Color(0.5, 0.25, 0.7)
	var parts: Array = []
	for i in 5:
		parts.append(Kit.sphere(body, 0.5 - i * 0.07, purple, Vector3(0, 0.55 + i * 0.05, 0.3 - i * 0.45), Vector3(1, 0.85, 1)))
	parts.append(Kit.sphere(body, 0.48, purple, Vector3(0, 0.9, 0.75), Vector3(1, 0.9, 1.2)))
	Kit.sphere(body, 0.3, purple.lightened(0.15), Vector3(0, 0.78, 1.15), Vector3(1, 0.7, 1))
	for i in 4:
		Kit.spike(body, 0.12, 0.4, Color(0.2, 0.45, 1.0), Vector3(0, 1.3 - i * 0.05, 0.6 - i * 0.4), Vector3(0, 1, -0.3))
	for sx in [-0.2, 0.2]:
		Kit.fierce_eye(body, Vector3(sx, 1.05, 1.1), 0.1, Color(1, 0.9, 0.2), Color(0.6, 0.0, 0.1))
	for sx in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 0.4, 1.0, 0.2)
		w.set_meta("side", sx)
		body.add_child(w)
		var mem := Kit.prism(w, Vector3(1.0, 0.6, 0.04), purple.darkened(0.3), Vector3(sx * 0.5, 0.1, 0))
		mem.rotation.z = sx * -0.3
	n.set_meta("parts", parts)
	n.set_meta("color", purple)
	n.set_meta("wings", [body.get_child(body.get_child_count() - 2), body.get_child(body.get_child_count() - 1)])
	return n


## 6·7·10번 무대 5분 보스: 대마왕 대신 똥 드래곤 (원작 6장 그림처럼 파란 큰 가시). 7번 무대는 가슴이 금빛으로 빛나요(제안)
func _make_dragon_boss(final: bool, tint := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	var d := Dragon3D.new()
	d.blue_spikes = true
	d.chest_glow = final
	d.tint = tint    # 10번 그림자 똥 드래곤: 어두운 몸 (제안)
	d.head_target = Vector3(1.4, 2.6, 0)
	d.rotation.y = -PI / 2.0    # 드래곤 머리(+x)가 왕자 쪽(+z)을 보게
	d.scale = Vector3.ONE * 0.72
	d.position = Vector3(0, 0, -0.4)
	body.add_child(d)
	n.set_meta("parts", [])
	n.set_meta("dragon", d)
	return n


## 레이드 보스 돌연변이 똥드래곤 (제안): 초록 몸에 보라 거품이 부글부글, 기괴하지만 귀엽게 (무섭거나 이상한 모양은 넣지 않아요)
func _make_octo() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var info := Octo3D.build(n)    # 레이드 창과 같은 모델 (scripts/view3d/octo_3d.gd)
	n.set_meta("parts", [])
	n.set_meta("octo", info)
	return n


func _make_mutant() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var info := Mutant3D.build(n)    # 레이드 창과 같은 모델 (scripts/view3d/mutant_3d.gd)
	n.set_meta("parts", [])
	n.set_meta("dragon", info.dragon)
	n.set_meta("bubbles", info.bubbles)
	return n


## 빨간 예고 동그라미 (2초 뒤 쾅!). 한 번에 하나만 있어요
var _raid_ring: Node3D = null
var _raid_mat: StandardMaterial3D = null


func raid_warn(pos: Vector2, radius: float, add := false) -> void:
	if not add:
		raid_clear()
	var r := radius * K
	var g := Node3D.new()
	g.position = to3(pos, 0.05)
	if _raid_ring == null or not is_instance_valid(_raid_ring):
		_raid_ring = Node3D.new()
		add_child(_raid_ring)
	_raid_ring.add_child(g)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.02
	cyl.radial_segments = 48
	disc.mesh = cyl
	_raid_mat = StandardMaterial3D.new()
	_raid_mat.albedo_color = Color(1, 0.15, 0.15, 0.3)
	_raid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_raid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = _raid_mat
	g.add_child(disc)
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.07
	tm.outer_radius = r + 0.07
	var ring := MeshInstance3D.new()
	ring.mesh = tm
	ring.scale = Vector3(1, 0.4, 1)
	ring.material_override = Kit.mat(Color(1, 0.3, 0.25), 2.0, 0.5, true, false)
	g.add_child(ring)


func raid_clear() -> void:
	if _raid_ring != null and is_instance_valid(_raid_ring):
		_raid_ring.queue_free()
	_raid_ring = null
	_raid_mat = null


## 보스 고유 스킬 예고: 보스 id -> 구역 하나하나의 그림 (빨간 바닥, 터질 때 번쩍하고 사라져요)
var _bskill := {}


func bskill_warn(id: int, zones: Array) -> void:
	bskill_clear(id)
	var root := Node3D.new()
	add_child(root)
	_bskill[id] = {"root": root, "nodes": []}
	for z in zones:
		var g := Node3D.new()
		root.add_child(g)
		var red := Kit.mat(Color(1, 0.3, 0.25), 2.0, 0.5, true, false)
		var fill := StandardMaterial3D.new()
		fill.albedo_color = Color(1, 0.15, 0.15, 0.3)
		fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		match String(z.shape):
			"circle":
				g.position = to3(z.pos, 0.05)
				_flat_disc(g, float(z.r) * K, fill)
				_flat_ring(g, float(z.r) * K, red)
			"donut":
				g.position = to3(z.pos, 0.05)
				_flat_disc(g, float(z.r) * K, fill)
				var safe := StandardMaterial3D.new()    # 가운데 안전한 곳은 초록
				safe.albedo_color = Color(0.3, 1, 0.45, 0.28)
				safe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				safe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				var inner := _flat_disc(g, float(z.rin) * K, safe)
				inner.position.y = 0.01
				_flat_ring(g, float(z.r) * K, red)
				_flat_ring(g, float(z.rin) * K, Kit.mat(Color(0.4, 1, 0.5), 2.0, 0.5, true, false))
			_:
				var dir := Vector2.from_angle(float(z.ang))
				var len := float(z.len) * K
				var hw := float(z.r) * K
				g.position = to3(Vector2(z.pos) + dir * float(z.len) * 0.5, 0.05)
				g.rotation.y = -float(z.ang)
				var box := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(len, 0.02, hw * 2.0)
				box.mesh = bm
				box.material_override = fill
				g.add_child(box)
				for sz in [-1.0, 1.0]:    # 양쪽 가장자리 빨간 줄
					var edge := MeshInstance3D.new()
					var em := BoxMesh.new()
					em.size = Vector3(len, 0.04, 0.08)
					edge.mesh = em
					edge.material_override = red
					edge.position = Vector3(0, 0.01, sz * hw)
					g.add_child(edge)
		_bskill[id].nodes.append({"g": g, "fill": fill, "at": float(z.at)})
	get_tree().create_timer(3.5).timeout.connect(bskill_clear.bind(id, root))


## 겨누는 원거리 똥 머리 위 표시: 3D 활(똥 활) 또는 대포 + 깜빡이는 빨간 느낌표 구슬. 겨누는 쪽으로 향해요.
var _aim_marks := {}
var _aim_seen := {}


func _aim_mark(e, base: Vector3, s: float) -> void:
	var m: Node3D = _aim_marks.get(e.id)
	if m == null:
		m = Node3D.new()
		var wood := Kit.mat(Color(0.62, 0.36, 0.14), 0.0, 0.6, false, true)
		var glow := Kit.mat(Color(1.0, 0.25, 0.2), 3.0, 0.4, true, false)
		var arm := Node3D.new()    # 몸 앞쪽(+X)으로 들고 있는 도구
		arm.name = "arm"
		m.add_child(arm)
		if e.kind == "archer":
			for i in 9:    # 휜 활: 짧은 막대 9개를 호로 이어요 (밝은 금빛 나무)
				var a0 := (float(i) / 8.0 - 0.5) * 2.2
				var seg := MeshInstance3D.new()
				var cm := CapsuleMesh.new()
				cm.radius = 0.1
				cm.height = 0.5
				seg.mesh = cm
				seg.material_override = Kit.mat(Color(1.0, 0.8, 0.3), 0.8, 0.5, false, true)
				seg.position = Vector3(0.35 + cos(a0) * 0.65, 0, sin(a0) * 0.65)
				seg.basis = Basis(Vector3.UP, -a0) * Basis(Vector3.RIGHT, PI / 2.0)
				arm.add_child(seg)
			var str_ := MeshInstance3D.new()    # 시위
			var sc := CylinderMesh.new()
			sc.top_radius = 0.02
			sc.bottom_radius = 0.02
			sc.height = 1.35
			str_.mesh = sc
			str_.material_override = Kit.mat(Color(1, 1, 0.9), 1.5, 0.4, true, false)
			str_.position = Vector3(0.64, 0, 0)
			str_.rotation.x = PI / 2.0
			arm.add_child(str_)
			var arrow := MeshInstance3D.new()    # 걸린 화살
			var ac := CylinderMesh.new()
			ac.top_radius = 0.03
			ac.bottom_radius = 0.03
			ac.height = 1.0
			arrow.mesh = ac
			arrow.material_override = glow
			arrow.position = Vector3(1.15, 0, 0)
			arrow.rotation.z = PI / 2.0
			arm.add_child(arrow)
		else:
			# 한눈에 대포: 굵은 쇠 포신(입구 쪽 굵은 테) + 뒤쪽 둥근 꼬리 + 나무 받침대 + 바퀴 둘 + 입구의 불꽃
			var iron := Kit.mat(Color(0.2, 0.21, 0.26), 0.0, 0.3, false, true)
			var brass := Kit.mat(Color(0.85, 0.62, 0.2), 0.3, 0.35, false, true)
			var cn := Node3D.new()
			cn.position = Vector3(0.35, 0.0, 0)
			arm.add_child(cn)
			var tube := Node3D.new()    # 포신 (+X 방향, 입구가 살짝 위로)
			tube.position = Vector3(0, 0.12, 0)
			tube.rotation.z = 0.3
			cn.add_child(tube)
			var bm := MeshInstance3D.new()
			var bcy := CylinderMesh.new()
			bcy.top_radius = 0.2
			bcy.bottom_radius = 0.27
			bcy.height = 1.1
			bm.mesh = bcy
			bm.material_override = iron
			bm.position = Vector3(0.5, 0, 0)
			bm.rotation.z = -PI / 2.0
			tube.add_child(bm)
			var tail := MeshInstance3D.new()    # 뒤쪽 둥근 꼬리
			var ts := SphereMesh.new()
			ts.radius = 0.27
			ts.height = 0.54
			tail.mesh = ts
			tail.material_override = iron
			tail.position = Vector3(-0.05, 0, 0)
			tube.add_child(tail)
			for ring_x in [0.15, 1.02]:    # 놋쇠 테
				var rg := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.2
				tm.outer_radius = 0.3
				rg.mesh = tm
				rg.material_override = brass
				rg.position = Vector3(ring_x, 0, 0)
				rg.rotation.z = PI / 2.0
				tube.add_child(rg)
			var hole := MeshInstance3D.new()    # 까만 입구 + 불꽃
			var hm := CylinderMesh.new()
			hm.top_radius = 0.17
			hm.bottom_radius = 0.17
			hm.height = 0.04
			hole.mesh = hm
			hole.material_override = Kit.mat(Color(0.02, 0.02, 0.03), 0.0, 0.9, false, true)
			hole.position = Vector3(1.07, 0, 0)
			hole.rotation.z = -PI / 2.0
			tube.add_child(hole)
			var mouth := MeshInstance3D.new()
			var ms := SphereMesh.new()
			ms.radius = 0.15
			ms.height = 0.3
			mouth.mesh = ms
			mouth.material_override = Kit.mat(Color(1.0, 0.55, 0.1), 3.0, 0.4, true, false)
			mouth.position = Vector3(1.18, 0, 0)
			tube.add_child(mouth)
			var cart := MeshInstance3D.new()    # 나무 받침대
			var cb := BoxMesh.new()
			cb.size = Vector3(0.9, 0.14, 0.5)
			cart.mesh = cb
			cart.material_override = wood
			cart.position = Vector3(0.35, -0.2, 0)
			cn.add_child(cart)
			for wz in [-0.3, 0.3]:    # 바퀴
				var wh := MeshInstance3D.new()
				var wc := CylinderMesh.new()
				wc.top_radius = 0.26
				wc.bottom_radius = 0.26
				wc.height = 0.1
				wh.mesh = wc
				wh.material_override = wood
				wh.position = Vector3(0.3, -0.2, wz)
				wh.rotation.x = PI / 2.0
				cn.add_child(wh)
				var hub := MeshInstance3D.new()
				var hs := SphereMesh.new()
				hs.radius = 0.09
				hs.height = 0.18
				hub.mesh = hs
				hub.material_override = brass
				hub.position = Vector3(0.3, -0.2, wz * 1.12)
				cn.add_child(hub)
		var orb := MeshInstance3D.new()    # 머리 위 경고 구슬
		orb.name = "orb"
		var os := SphereMesh.new()
		os.radius = 0.22
		os.height = 0.44
		orb.mesh = os
		orb.material_override = glow
		orb.position = Vector3(0, 1.0, 0)
		m.add_child(orb)
		add_child(m)
		_aim_marks[e.id] = m
	m.position = base + Vector3(0, 0.9 * s, 0)
	m.scale = Vector3.ONE * s * 2.0
	(m.get_node("arm") as Node3D).rotation.y = -float(e.get("aim", 0.0))
	var pulse := 1.0 + 0.35 * sin(Time.get_ticks_msec() * 0.03)
	(m.get_node("orb") as Node3D).scale = Vector3.ONE * pulse


func _aim_cleanup() -> void:
	for id in _aim_marks.keys():
		if not _aim_seen.has(id):
			(_aim_marks[id] as Node3D).queue_free()
			_aim_marks.erase(id)


## 원거리 똥 예고 줄: 겨눈 방향으로 가느다란 빨간 줄 (bskill 그림을 id 음수로 재사용)
func eshot_warn(id: int, pos: Vector2, ang: float, at: float) -> void:
	bskill_warn(-id, [{"shape": "lane", "pos": pos, "ang": ang, "len": 560.0, "r": 5.0, "at": at, "i": 0}])


## 날아가는 탄: rules.eshots 를 매 프레임 따라가요 (모양은 무대 졸개 색)
var _eshots := {}


func _sync_eshots(rules) -> void:
	var look: Dictionary = ENEMY_LOOKS.get(String(ST.props), ENEMY_LOOKS.yard)
	var seen := {}
	for sh in rules.eshots:
		seen[sh.id] = true
		var m: Node3D = _eshots.get(sh.id)
		if m == null:
			# 진짜 화살: 금속 촉 + 나무 몸대 + 빨간 깃 3장 + 은은한 빛 꼬리 (앞쪽 +X, 날아가는 방향으로 돌려요)
			m = Node3D.new()
			var rr: float = Rules.ARCHER_SHOT_R * K * 1.1  # 2.6 -> 1.1 (오빠 "화살 너무 커")
			var L := rr * 4.2
			var arrow := Node3D.new()
			arrow.name = "arrow"
			m.add_child(arrow)
			var shaft := MeshInstance3D.new()
			var sc := CylinderMesh.new()
			sc.top_radius = rr * 0.16
			sc.bottom_radius = rr * 0.16
			sc.height = L
			sc.radial_segments = 10
			shaft.mesh = sc
			shaft.material_override = Kit.mat(Color(0.95, 0.72, 0.3), 0.9, 0.45, false, true)
			shaft.rotation.z = PI / 2.0
			arrow.add_child(shaft)
			var head := MeshInstance3D.new()
			var hc := CylinderMesh.new()
			hc.top_radius = 0.0
			hc.bottom_radius = rr * 0.55
			hc.height = rr * 1.5
			hc.radial_segments = 4
			head.mesh = hc
			head.material_override = Kit.mat(Color(0.85, 0.9, 1.0), 1.4, 0.2, false, true)
			head.rotation.z = -PI / 2.0
			head.position = Vector3(L * 0.5 + rr * 0.6, 0, 0)
			arrow.add_child(head)
			var fmat := Kit.mat(Color(1.0, 0.25, 0.2), 1.6, 0.5, false, true)
			for fi in 3:
				var fin := MeshInstance3D.new()
				var fb := BoxMesh.new()
				fb.size = Vector3(rr * 1.2, rr * 0.05, rr * 0.7)
				fin.mesh = fb
				fin.material_override = fmat
				fin.position = Vector3(-L * 0.5 + rr * 0.55, 0, 0)
				fin.rotation.x = fi * PI / 3.0
				fin.position += Vector3(0, 0, 0)
				arrow.add_child(fin)
			var trail := MeshInstance3D.new()
			var tc := CylinderMesh.new()
			tc.top_radius = rr * 0.04
			tc.bottom_radius = rr * 0.3
			tc.height = L * 0.6
			trail.mesh = tc
			var tm := StandardMaterial3D.new()
			tm.albedo_color = Color(1.0, 0.8, 0.35, 0.28)
			tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			trail.material_override = tm
			trail.rotation.z = PI / 2.0
			trail.position = Vector3(-L * 0.7, 0, 0)
			arrow.add_child(trail)
			if sh.has("vel"):
				arrow.rotation.y = -atan2(float(sh.vel.y), float(sh.vel.x))
			add_child(m)
			_eshots[sh.id] = m
		m.position = to3(sh.pos, 0.8)
		m.scale = Vector3.ONE
	for id in _eshots.keys():
		if not seen.has(id):
			(_eshots[id] as Node3D).queue_free()
			_eshots.erase(id)


func _flat_disc(parent: Node3D, r: float, mat: Material) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.02
	cyl.radial_segments = 48
	disc.mesh = cyl
	disc.material_override = mat
	parent.add_child(disc)
	return disc


func _flat_ring(parent: Node3D, r: float, mat: Material) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.07
	tm.outer_radius = r + 0.07
	var ring := MeshInstance3D.new()
	ring.mesh = tm
	ring.scale = Vector3(1, 0.4, 1)
	ring.material_override = mat
	parent.add_child(ring)


## 구역 하나가 터져요: 하얗게 번쩍하고 사라져요
func bskill_fire(id: int, zone: Dictionary) -> void:
	if not _bskill.has(id):
		return
	var n: Dictionary = _bskill[id].nodes[int(zone.i)]
	var g: Node3D = n.g
	if not is_instance_valid(g):
		return
	(n.fill as StandardMaterial3D).albedo_color = Color(1, 0.9, 0.8, 0.85)
	if _bosses.has(id):
		(_bosses[id] as Node3D).set_meta("lunge", _t)
	var tw := create_tween()
	tw.tween_property(n.fill, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(g.queue_free)
	burst(g.position + Vector3(0, 0.4, 0), Color(1, 0.5, 0.2), 6, 1.0)
	_bskill_impact(zone, g.position)


## 3D 임팩트: 터진 모양 그대로 충격파·불꽃·파편이 솟고 화면이 살짝 흔들려요 (글자 없음)
func _bskill_impact(zone: Dictionary, at: Vector3) -> void:
	var hot := Color(1, 0.55, 0.2)
	match String(zone.shape):
		"circle":    # 바위 쿵: 둥근 충격파 + 솟는 바위 파편
			_bs_wave(at, float(zone.r) * K, Color(1, 0.7, 0.35))
			for i in 8:
				var a := TAU * i / 8.0
				var rock := Kit.sphere(self, randf_range(0.14, 0.26), Color(0.42, 0.36, 0.32), at + Vector3(cos(a), 0.1, sin(a)) * float(zone.r) * K * 0.5)
				_bs_fly(rock, Vector3(cos(a) * 1.4, randf_range(2.0, 3.2), sin(a) * 1.4))
			shake(0.2, 0.3)
		"donut":    # 링: 가운데서 바깥으로 퍼지는 큰 충격파 두 겹
			_bs_wave(at, float(zone.r) * K, hot)
			get_tree().create_timer(0.12).timeout.connect(_bs_wave.bind(at, float(zone.r) * K * 0.8, Color(1, 0.9, 0.6)))
			shake(0.16, 0.26)
		_:    # 줄: 줄 따라 불꽃 기둥이 차례로 솟아요
			var dir := Vector2.from_angle(float(zone.ang))
			for i in 7:
				var f := (i + 0.5) / 7.0
				var pos := to3(Vector2(zone.pos) + dir * float(zone.len) * f, 0.2)
				get_tree().create_timer(0.03 * i).timeout.connect(func() -> void:
					var fl := Kit.sphere(self, 0.28 + float(zone.r) * K * 0.3, hot.lightened(0.3), pos)
					fl.material_override = Kit.mat(hot.lightened(0.3), 2.5, 0.5, true, false)
					_bs_fly(fl, Vector3(0, 2.4, 0), 0.35)
					burst(pos + Vector3(0, 0.3, 0), hot, 3, 0.8))
			shake(0.12, 0.22)


func _bs_wave(at: Vector3, r: float, col: Color) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	var ring := MeshInstance3D.new()
	ring.mesh = tm
	ring.scale = Vector3(0.2, 0.5, 0.2)
	ring.material_override = _fx_mat(Color(col.r, col.g, col.b, 0.9), 3.0)
	ring.position = at + Vector3(0, 0.15, 0)
	add_child(ring)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(r, 0.5, r), 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring.material_override, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(ring.queue_free)


func _bs_fly(n: Node3D, vel: Vector3, life: float = 0.6) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(n, "position", n.position + vel * life, life).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector3.ONE * 0.1, life).set_delay(life * 0.5)
	tw.chain().tween_callback(n.queue_free)


func bskill_clear(id: int, only: Node3D = null) -> void:
	if not _bskill.has(id):
		return
	if only != null and _bskill[id].root != only:
		return
	if is_instance_valid(_bskill[id].root):
		_bskill[id].root.queue_free()
	_bskill.erase(id)


func _make_demon() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	Kit.shadow(n, 1.1)
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	# 보라 망토와 박쥐 날개, 빨간 초승달 뿔 (원작 그림)
	var cape := Kit.prism(body, Vector3(2.0, 2.2, 0.15), CAPE, Vector3(0, 1.1, -0.55))
	cape.rotation.x = -0.1
	for sx in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 0.6, 1.7, -0.5)
		w.rotation.z = sx * -0.5
		body.add_child(w)
		for i in 3:
			Kit.spike(w, 0.05, 1.5 - i * 0.25, Color(0.2, 0.05, 0.2), Vector3.ZERO, Vector3(sx * (0.5 + i * 0.5), 1.0 - i * 0.3, 0))
		var mem := Kit.prism(w, Vector3(1.6, 1.2, 0.04), Color(0.35, 0.05, 0.25), Vector3(sx * 0.7, 0.4, 0))
		mem.rotation.z = sx * -0.6
	var parts: Array = []
	for t in [[0.95, 0.5, 0.55], [0.75, 1.2, 0.6], [0.55, 1.75, 0.66]]:
		parts.append(Kit.sphere(body, t[0], POOP, Vector3(0, t[1], 0), Vector3(1, t[2], 0.9)))
	for sx in [-1.0, 1.0]:
		var horn := Node3D.new()
		horn.position = Vector3(sx * 0.35, 2.05, 0)
		body.add_child(horn)
		for i in 5:
			var t := i / 4.0
			var a := t * 1.6
			Kit.sphere(horn, 0.17 * (1.0 - t * 0.75), HORN_RED, Vector3(sx * (sin(a) * 0.45), (1.0 - cos(a)) * 0.15 + t * 0.55, 0))
	for sx in [-0.25, 0.25]:
		Kit.fierce_eye(body, Vector3(sx, 1.35, 0.68), 0.14)
		Kit.brow(body, Vector3(sx, 1.55, 0.74), 0.3, 0.5 if sx > 0 else -0.5)
	Kit.light(body, Vector3(0, 1.4, 1.0), Color(1, 0.2, 0.3), 1.5, 4.0)
	n.set_meta("parts", parts)
	return n


# ------------------------------------------------------------------ 무기 연출

var _crescent: ArrayMesh


## 반달 모양 칼자국 (앞이 +z)
func _crescent_mesh() -> ArrayMesh:
	if _crescent:
		return _crescent
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 20
	for i in seg:
		var a0 := lerpf(-1.25, 1.25, float(i) / seg)
		var a1 := lerpf(-1.25, 1.25, float(i + 1) / seg)
		# 가운데가 두껍고 양 끝이 뾰족해요
		var w0 := 0.45 * sin(PI * float(i) / seg)
		var w1 := 0.45 * sin(PI * float(i + 1) / seg)
		var o0 := Vector3(sin(a0), 0, cos(a0))
		var o1 := Vector3(sin(a1), 0, cos(a1))
		var p0 := o0 * 1.0
		var p1 := o1 * 1.0
		var q0 := o0 * (1.0 - w0)
		var q1 := o1 * (1.0 - w1)
		for v in [p0, p1, q0, q0, p1, q1]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	_crescent = st.commit()
	return _crescent


## ---- 똥건 스킬 3D 연출 (2026-12-03) ----
## 노란 별 (한눈에 "쾅!"으로 읽혀요)
## 튀는 조각 (2026-12-29): 동그란 공 대신 각진 조각이 튀어요. 메시를 함께 써서 공을 매번 만드는 것보다 가벼워요
func burst(at: Vector3, color: Color, count := 10, size := 1.0) -> void:
	_chips(at, "chip", color, count, size)


func _chips(at: Vector3, id: String, color: Color, count: int, size := 1.0) -> void:
	for i in count:
		var c := SkillFx.put(self, id, at, color if i % 3 else color.darkened(0.35), 0.25 if i % 2 else 0.0, i % 2 == 0)
		c.scale = Vector3.ONE * randf_range(0.18, 0.4) * size
		c.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var v := Vector3(randf_range(-1, 1), randf_range(0.4, 1.4), randf_range(-0.3, 0.8)).normalized() * randf_range(3.0, 7.0) * size
		_debris.append({"node": c, "v": v, "life": randf_range(0.35, 0.6)})


## 둘레로 뾰족뾰족 퍼지는 만화 충격파
func _shock(p: Vector3, r: float, col: Color, life := 0.35) -> void:
	var n := SkillFx.put(self, "shock", p + Vector3(0, 0.04, 0), Color(col.r, col.g, col.b), 0.35)
	n.rotation.y = randf() * TAU
	n.scale = Vector3.ONE * 0.05
	_fx.append({"node": n, "life": life, "max": life, "kind": "spread", "r": r, "spin": 0.0, "from": 0.25})


## 땅이 지그재그로 갈라져요
func _crack(p: Vector3, r: float, life := 0.8) -> void:
	var n := SkillFx.put(self, "crack", p + Vector3(0, 0.05, 0), Color.WHITE, 0.0, false)
	n.rotation.y = randf() * TAU
	n.scale = Vector3.ONE * 0.05
	_fx.append({"node": n, "life": life, "max": life, "kind": "spread", "r": r, "spin": 0.0, "from": 0.5, "quick": 5.0})


func _cute_star(col: Color, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	SkillFx.put(n, "star", Vector3.ZERO, col, 0.4).rotation.x = -0.9    # 카메라를 봐요
	return n


func _dust_ring(r: float, n: int, col: Color, size := 0.3) -> void:
	for k in n:
		var d := Vector3(cos(k * TAU / n + 0.3), 0, sin(k * TAU / n + 0.3))
		var puff := _cloud_node(col, hero3)
		_fx.append({"node": puff, "life": 0.5, "max": 0.5, "kind": "puff_out", "dir": d, "r": r, "s": size})


func _star_burst(r: float, n: int, base_dir: Vector3 = Vector3.ZERO, spread := TAU) -> void:
	for k in n:
		var a := (float(k) / n - 0.5) * spread if base_dir != Vector3.ZERO else k * TAU / n
		var d := base_dir.rotated(Vector3.UP, a) if base_dir != Vector3.ZERO else Vector3(cos(a), 0, sin(a))
		var col := Color(1, 0.85, 0.25) if k % 2 == 0 else Color(1, 1, 0.75)
		var star := _cute_star(col, hero3)
		_fx.append({"node": star, "life": 0.6, "max": 0.6, "kind": "star_fly", "from": hero3, "dir": d, "r": r, "s": 0.55})


## 스킬을 쓰는 순간 몸에 힘을 실어요. 한 프레임에 여러 발이 나가도 한 번만.
func _cast(dir: Vector3, lean: float, stretch: float, push: float) -> void:
	if _act != "" or _cast_frame == Engine.get_process_frames():
		return
	_cast_frame = Engine.get_process_frames()
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		_cast_dir = dir.normalized()
	var feel: Array = CAST_FEEL.get(_hero_id, CAST_FEEL.prince)
	# 원하는 크기만큼 움직이도록 용수철 빳빳함에 맞춰 밀어요
	_cast_v += Vector3(lean, stretch, push) * sqrt(float(feel[0])) * 1.8 * float(feel[2])
	_cast_v = _cast_v.clamp(Vector3(-9, -7, -9), Vector3(9, 7, 9))


func _step_cast(delta: float) -> void:
	var feel: Array = CAST_FEEL.get(_hero_id, CAST_FEEL.prince)
	var left := minf(delta, 0.1)
	while left > 0.0001:    # 프레임이 느려도 튀지 않게 잘게 나눠 계산해요
		var h := minf(left, 0.012)
		_cast_v += (-_cast_p * float(feel[0]) - _cast_v * float(feel[1])) * h
		_cast_p += _cast_v * h
		left -= h
	_cast_p = _cast_p.clamp(Vector3(-0.5, -0.3, -0.6), Vector3(0.5, 0.3, 0.6))


## 똥연 광선검: 몸을 살짝 내밀며 분홍 광선검이 앞쪽을 휙 베고, 그 칼날 빛이 날아가요
func on_saber(dir: Vector2, evo: bool) -> void:
	var d3 := Vector3(dir.x, 0, dir.y).normalized()
	_cast(d3, 0.2, 0.06, 0.32)
	if prince3d and prince3d.has_method("swing_saber"):
		prince3d.swing_saber()
	var col := Color(1.0, 0.45, 0.95)
	var n := Node3D.new()
	n.position = hero3 + Vector3(0, 0.9, 0)
	add_child(n)
	var len := 2.4 if evo else 1.8
	Kit.cylinder(n, 0.07, 0.07, 0.4, Color(0.7, 0.72, 0.8), Vector3(0, 0, 0.35), 0.0, false).rotation.x = PI / 2
	var blade := Kit.cylinder(n, 0.1, 0.1, len, Color(1, 0.7, 0.98), Vector3(0, 0, 0.55 + len * 0.5), 2.5, false)
	blade.rotation.x = PI / 2
	blade.material_override = Kit.mat(Color(1, 0.62, 0.95), 2.5, 0.3, true, false)
	_fx.append({"node": n, "life": 0.26, "max": 0.26, "kind": "saber_swing", "yaw": atan2(d3.x, d3.z)})
	burst(hero3 + d3 * 1.3 + Vector3(0, 0.9, 0), col, 8, 1.0)
	if evo:
		burst(hero3 + d3 * 1.8 + Vector3(0, 0.9, 0), Color(1, 0.85, 1.0), 8, 1.2)


## 6팩 박치기: 몸이 앞으로 푹 숙였다 쾅! 둘레로 노란 별이 튀어요. 범위는 몸 둘레 radius만큼만 (큰 주먹이 하늘에서 내려오지 않아요)
func on_headbutt(radius: float, evo: bool) -> void:
	_act_start("headbutt", 0.5, _face3, 0.0)
	var r := radius * K
	var face := _face3
	# 머리를 뒤로 젖혔다가(0.14초) 이마로 쾅! 부딪히는 순간에 충격이 터져요
	get_tree().create_timer(0.14).timeout.connect(func() -> void:
		on_slam(radius, Color(1.0, 0.6, 0.2) if evo else Color(1.0, 0.85, 0.3))
		_star_burst(r * 0.95, 10 if evo else 7)
		_dust_ring(r * 0.8, 6, Color(0.82, 0.7, 0.55), 0.26)
		var head := hero3 + face * 0.9 + Vector3(0, 1.1, 0)
		burst(head, Color(1, 0.95, 0.5), 14, 1.1)
		shake(0.16, 0.18))


## 돌진 어깨치기: 정말로 어깨를 내밀고 앞으로 쑥 달려 나갔다 돌아와요. 지나간 길에 속도 줄과 먼지, 끝에 별
func on_shoulder(dirs: Array, reach: float, evo: bool) -> void:
	var main: Vector2 = dirs[0]
	var d0 := Vector3(main.x, 0, main.y).normalized()
	_act_start("tackle", 0.55, d0, reach * K * 0.85)
	for d in dirs:
		var dir := Vector3((d as Vector2).x, 0, (d as Vector2).y).normalized()
		var len := reach * K
		# 지나간 길: 꼬리가 말린 바람 줄기, 맨 앞엔 쿵 부딪힌 별
		var wind := SkillFx.put(self, "gust", hero3, Color.WHITE, 0.4, false)
		wind.rotation.y = atan2(dir.x, dir.z)
		_fx.append({"node": wind, "life": 0.42, "max": 0.42, "kind": "gust", "at": hero3 + Vector3(0, 0.3, 0), "dir": dir, "r": len})
		_hit_star(hero3 + dir * len + Vector3(0, 0.6, 0), 1.0, Color(1, 0.8, 0.3), 0.32)
		# 길 끝에서 별이 튀어요
		for k in 3:
			var star := _cute_star(Color(1, 0.85, 0.25), hero3 + dir * len)
			_fx.append({"node": star, "life": 0.5, "max": 0.5, "kind": "star_fly", "from": hero3 + dir * len, "dir": dir.rotated(Vector3.UP, (k - 1) * 0.7), "r": 1.6, "s": 0.5})
		# 출발 자리 먼지
		for k in 3:
			var puff := _cloud_node(Color(0.82, 0.7, 0.55), hero3)
			_fx.append({"node": puff, "life": 0.5, "max": 0.5, "kind": "puff_at", "from": hero3, "dir": -dir.rotated(Vector3.UP, (k - 1) * 0.5), "r": 1.0, "s": 0.2})
	shake(0.12, 0.16)


## 팔굽혀 쿵: 몸이 납작 엎드렸다 일어나며 바닥이 갈라지고 둥근 먼지와 별이 퍼져요
func _pushup_fx(radius: float) -> void:
	_act_start("pushup", 0.8, _face3, 0.0)
	var r := radius * K
	# 2026-12-29: 충격은 엎드려 쿵 찍는 순간에 (예전엔 적이 다 날아간 0.5초 뒤에 땅이 갈라졌어요)
	await get_tree().create_timer(0.08).timeout
	if not is_inside_tree():
		return
	_crack(hero3, r)
	_shock(hero3, r, Color(1.0, 0.75, 0.45), 0.4)
	for k in 8:
		var a := k * TAU / 8.0 + 0.2
		var rk := SkillFx.put(self, "earth", hero3 + Vector3(cos(a), 0, sin(a)) * r * 0.8, Color.WHITE)
		rk.rotation.y = a * 2.0
		_rise(rk, 0.6, 0.5)
	_star_burst(r * 0.8, 6)
	burst(hero3 + Vector3(0, 0.3, 0), Color(0.8, 0.65, 0.45), 10, 1.2)
	shake(0.18, 0.22)


## 똥건 "참았다가 한 방!": 발을 쿵쿵 구르고 이마로 날아가 들이받아요. 부딪히는 순간은 on_endure
const GIANT_LEN := 1.25
const GIANT_REACH := 1.7
func on_endure_wind(dir: Vector2) -> void:
	_act = ""
	_act_start("giant", GIANT_LEN, Vector3(dir.x, 0, dir.y).normalized(), GIANT_REACH)


func on_endure(dir: Vector2, hits: Array) -> void:
	var d := Vector3(dir.x, 0, dir.y).normalized()
	var look: Dictionary = ENEMY_LOOKS.get(String(ST.props), ENEMY_LOOKS.yard)
	var blow := EndureBlow.new()
	add_child(blow)
	blow.start(self, d, hits, look)
	shake(0.3, 0.32)
	hit_stop(0.09)


func _act_start(kind: String, dur: float, dir: Vector3, reach: float) -> void:
	if _act == "giant":    # 초대형 박치기는 다른 스킬 몸짓이 끊지 않아요
		return
	_act = kind
	_act_t = 0.0
	_act_dur = dur
	_act_dir = dir
	_act_reach = reach


## 똥건 스킬 몸동작 곡선: u는 0~1. 돌려주는 값 = 앞으로 간 거리 비율, 높이, 앞 숙임, 옆돌기(yaw), 옆기울기(roll), 납작 눌림
func _act_curve(kind: String, u: float) -> Dictionary:
	match kind:
		"giant":
			# 0~0.28 몸을 젖히고 쿵쿵 발 구르기 → 0.28~0.36 이마로 날아가 쾅 → 0.52까지 밀고 → 폴짝 돌아옴
			var lean := lerpf(0.85, 0.48, clampf(_act_dir.z, 0.0, 1.0))    # 카메라 쪽으로 갈 땐 덜 숙여서 얼굴이 보여요
			if u < 0.28:
				var a := u / 0.28
				return {"f": -0.2 * sin(a * PI * 0.5), "y": 0.16 * absf(sin(a * PI * 2.0)), "pitch": -0.38 * sin(a * PI * 0.5), "yaw": 0.0, "roll": 0.09 * sin(a * PI * 4.0), "sq": 0.0}
			if u < 0.36:
				var b := (u - 0.28) / 0.08
				return {"f": lerpf(-0.2, 0.9, b * b), "y": 0.4 * b, "pitch": lerpf(-0.38, lean, b), "yaw": 0.0, "roll": 0.0, "sq": 0.0}
			if u < 0.52:
				var h := (u - 0.36) / 0.16
				return {"f": lerpf(0.9, 1.05, h), "y": 0.4, "pitch": lean, "yaw": 0.0, "roll": 0.0, "sq": 0.0}
			var c := (u - 0.52) / 0.48
			c = c * c * (3.0 - 2.0 * c)
			return {"f": lerpf(1.05, 0.0, c), "y": lerpf(0.4, 0.0, c) + 0.25 * sin(c * PI), "pitch": lerpf(lean, 0.0, c), "yaw": 0.0, "roll": 0.0, "sq": 0.0}
		"headbutt":
			# 0~0.28 머리 뒤로 젖힘 → 0.28~0.42 이마로 쾅 → 천천히 돌아옴
			if u < 0.28:
				var a := u / 0.28
				return {"f": -0.25 * a, "y": 0.0, "pitch": -0.5 * a, "yaw": 0.0, "roll": 0.0, "sq": 0.0}
			if u < 0.42:
				var b := (u - 0.28) / 0.14
				b = b * b
				return {"f": lerpf(-0.25, 0.8, b), "y": -0.05 * b, "pitch": lerpf(-0.5, 1.05, b), "yaw": 0.0, "roll": 0.0, "sq": 0.0}
			var c := (u - 0.42) / 0.58
			c = 1.0 - pow(1.0 - c, 2.0)
			return {"f": lerpf(0.8, 0.0, c), "y": lerpf(-0.05, 0.0, c), "pitch": lerpf(1.05, 0.0, c), "yaw": 0.0, "roll": 0.0, "sq": 0.0}
		"tackle":
			# 0~0.2 몸을 옆으로 돌려 어깨를 앞으로 → 0.2~0.55 어깨로 돌진 → 돌아옴
			if u < 0.2:
				var a := u / 0.2
				return {"f": -0.12 * a, "y": 0.0, "pitch": 0.15 * a, "yaw": 1.15 * a, "roll": 0.25 * a, "sq": 0.0}
			if u < 0.55:
				var b := (u - 0.2) / 0.35
				b = 1.0 - pow(1.0 - b, 3.0)
				return {"f": lerpf(-0.12, 1.0, b), "y": 0.0, "pitch": 0.35, "yaw": 1.15, "roll": 0.25, "sq": 0.0}
			var c := (u - 0.55) / 0.45
			c = c * c * (3.0 - 2.0 * c)
			return {"f": lerpf(1.0, 0.0, c), "y": 0.0, "pitch": lerpf(0.35, 0.0, c), "yaw": lerpf(1.15, 0.0, c), "roll": lerpf(0.25, 0.0, c), "sq": 0.0}
		"pushup":
			# 앞으로 엎드려 손을 짚고(0~0.2) → 내려갔다 올라오길 두 번 → 마지막에 쿵 눌림
			if u < 0.1:    # 확 엎드려 첫 쿵
				var a := u / 0.1
				return {"f": 0.0, "y": -0.1 * a, "pitch": 1.25 * a, "yaw": 0.0, "roll": 0.0, "sq": 0.0}
			if u < 0.8:
				var b := (u - 0.1) / 0.7
				var dip := 0.5 + 0.5 * cos(b * TAU * 2.0)
				return {"f": 0.0, "y": -0.28 * dip, "pitch": 1.25, "yaw": 0.0, "roll": 0.0, "sq": 0.0}
			var c := (u - 0.8) / 0.2
			c = c * c * (3.0 - 2.0 * c)
			return {"f": 0.0, "y": -0.28 * (1.0 - c), "pitch": lerpf(1.25, 0.0, c), "yaw": 0.0, "roll": 0.0, "sq": 0.0}
	return {"f": 0.0, "y": 0.0, "pitch": 0.0, "yaw": 0.0, "roll": 0.0, "sq": 0.0}


func on_swing(dirs: Array, reach: float) -> void:
	prince3d.pose = Prince3D.Pose.SWING
	_swing_left = 0.25
	if not dirs.is_empty():
		_cast(Vector3((dirs[0] as Vector2).x, 0, (dirs[0] as Vector2).y), 0.2, 0.05, 0.2)
	for d in dirs:
		var dir: Vector2 = d
		var tint := Color.WHITE if _hero_fx.is_empty() else Color(_hero_fx.swing.r, _hero_fx.swing.g, _hero_fx.swing.b)
		var arc := SkillFx.put(self, "crescent", hero3, tint, 0.45)
		_fx.append({"node": arc, "life": 0.28, "max": 0.28, "kind": "swing", "dir": dir, "r": reach * K})


## 생명력 똥(빨간 하트 똥)과 자석 똥(파란 똥 + 말굽 자석)
func _sync_items(rules) -> void:
	var list: Array = rules.items
	for i in list.size():
		var it: Dictionary = list[i]
		if i >= _items.size():
			_items.append(null)
			_item_kinds.append("")
		var ik: String = it.kind if it.kind != "rune" else "rune|" + String(it.rid)    # 룬은 등급마다 빛깔이 달라요
		if it.kind == "outfit":
			ik = "outfit|" + String(it.oid)
		if _items[i] == null or _item_kinds[i] != ik:
			if _items[i] != null:
				_items[i].queue_free()
			_items[i] = _make_item(ik)
			_item_kinds[i] = ik
		var n := _items[i]
		n.visible = true
		var fall_h := maxf(1.0 - float(it.get("age", 1.0)) / 0.9, 0.0) * 9.0 if it.has("fall") else 0.0    # 똥비 날: 하늘에서 쿵 떨어져요
		n.position = to3(it.pos, 0.25 + absf(sin(_t * 3.0 + i)) * 0.25 + fall_h)
		n.rotation.y = _t * 1.5 + i + fall_h * 0.8
		n.scale = Vector3.ONE * (minf(1.0, float(it.get("age", 1.0)) * 3.0) if it.kind == "outfit" else 1.0)    # 옷 상자는 뿅 하고 커져요
	for i in range(list.size(), _items.size()):
		if _items[i] != null:
			_items[i].visible = false


func _make_item(kind: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	if kind == "bread":
		_item_label(n, "썩은 빵", Color(1.0, 0.82, 0.5), 1.5)
		return _make_bread(n)
	if kind == "rocket":
		_item_label(n, "방귀 로켓", Color(0.7, 0.92, 0.5), 1.8)
		return _make_rocket(n)
	if kind == "atkbean":
		_item_label(n, "공격력 콩", Color(1.0, 0.55, 0.4), 1.4)
		return _make_bean(n, true)
	if kind == "defbean":
		_item_label(n, "방어력 콩", Color(0.55, 0.75, 1.0), 1.4)
		return _make_bean(n, false)
	if kind.begins_with("outfit|"):    # 옷 선물 상자: 금빛 상자 + 빨간 리본 + 이름표
		var oid := kind.get_slice("|", 1)
		var og := Rules.outfit_grade(oid) if Rules.EQUIP.has(oid) else 1
		var gc: Color = Rules.OUTFIT_GRADES[og].color
		var oname := "[%s] %s" % [String(Rules.OUTFIT_GRADES[og].name), String(Rules.EQUIP[oid].name)] if Rules.EQUIP.has(oid) else "새 옷"
		_item_label(n, oname, gc.lightened(0.25), 1.9 + og * 0.1)
		var bs := 1.0 + og * 0.18    # 등급이 높을수록 상자가 커요
		var beam_h := 5.0 + og * 1.5
		var beam := Kit.cylinder(n, 0.04 + og * 0.01, 0.09 + og * 0.02, beam_h, gc, Vector3(0, beam_h * 0.5, 0), 1.0, false)    # 멀리서도 보이는 빛 기둥
		Kit.fade(beam, 0.7)
		var ring := Kit.sphere(n, 0.8 * bs, gc, Vector3(0, 0.02, 0), Vector3(1, 0.06, 1), 0.5, false)
		Kit.fade(ring, 0.5)
		Kit.box(n, Vector3(0.6, 0.45, 0.6) * bs, gc, Vector3(0, 0.25 * bs, 0), 1.0, false)
		Kit.box(n, Vector3(0.64, 0.12, 0.64) * bs, gc.lightened(0.45), Vector3(0, 0.52 * bs, 0), 1.0, false)
		Kit.box(n, Vector3(0.12, 0.5, 0.66) * bs, Color(0.9, 0.2, 0.25), Vector3(0, 0.26 * bs, 0), 1.0, false)
		Kit.box(n, Vector3(0.66, 0.5, 0.12) * bs, Color(0.9, 0.2, 0.25), Vector3(0, 0.26 * bs, 0), 1.0, false)
		Kit.sphere(n, 0.12 * bs, Color(0.9, 0.2, 0.25), Vector3(-0.1, 0.65 * bs, 0), Vector3.ONE, 0.6)
		Kit.sphere(n, 0.12 * bs, Color(0.9, 0.2, 0.25), Vector3(0.1, 0.65 * bs, 0), Vector3.ONE, 0.6)
		return n
	if kind.begins_with("rune|"):
		return make_rune(n, kind.get_slice("|", 1))
	var c := Color(0.95, 0.25, 0.3) if kind == "heal" else Color(0.3, 0.55, 1.0)
	for t in [[0.32, 0.0, 0.55], [0.24, 0.22, 0.6], [0.15, 0.4, 0.7]]:
		Kit.sphere(n, t[0], c, Vector3(0, t[1], 0), Vector3(1, t[2], 1), 0.6)
	Kit.spike(n, 0.08, 0.2, c, Vector3(0, 0.48, 0), Vector3(0.3, 1, 0))
	if kind == "heal":
		# 하얀 십자
		Kit.box(n, Vector3(0.28, 0.08, 0.05), Color(1, 1, 1), Vector3(0, 0.12, 0.3), 1.0, false)
		Kit.box(n, Vector3(0.08, 0.28, 0.05), Color(1, 1, 1), Vector3(0, 0.12, 0.3), 1.0, false)
	else:
		# 빨강·은색 말굽 자석
		for sx in [-1.0, 1.0]:
			Kit.box(n, Vector3(0.1, 0.32, 0.1), Color(0.9, 0.2, 0.2), Vector3(sx * 0.14, 0.75, 0), 0.4)
			Kit.box(n, Vector3(0.1, 0.1, 0.1), Color(0.9, 0.9, 0.95), Vector3(sx * 0.14, 0.56, 0), 0.6)
		Kit.box(n, Vector3(0.38, 0.1, 0.1), Color(0.9, 0.2, 0.2), Vector3(0, 0.92, 0), 0.4)
	var glow := Kit.sphere(n, 0.5, c, Vector3(0, 0.02, 0), Vector3(1, 0.08, 1), 0.5, false)
	Kit.fade(glow, 0.6)
	return n


## 공격력 콩(빨강, 불끈 눈썹) / 방어력 콩(파랑, 하얀 방패): 통통 큰 콩에 눈, 둘레에 반짝 고리
func _make_bean(n: Node3D, atk: bool) -> Node3D:
	var base := Color(0.95, 0.28, 0.22) if atk else Color(0.28, 0.58, 1.0)
	var dark := base.darkened(0.35)
	var body := Kit.sphere(n, 0.34, base, Vector3(0, 0.4, 0), Vector3(1.0, 1.25, 0.9), 0.5)
	body.rotation.z = -0.3
	Kit.sphere(n, 0.12, Color(1, 1, 1, 1), Vector3(-0.12, 0.62, 0.22), Vector3(0.7, 1, 0.5), 0.8, false)    # 반짝
	for sx in [-1.0, 1.0]:
		Kit.sphere(n, 0.075, Color(1, 1, 1), Vector3(sx * 0.12, 0.42, 0.28))
		Kit.sphere(n, 0.04, Color(0.1, 0.05, 0.05), Vector3(sx * 0.12, 0.42, 0.34))
	if atk:
		for sx in [-1.0, 1.0]:
			var br := Kit.box(n, Vector3(0.16, 0.04, 0.04), dark, Vector3(sx * 0.12, 0.54, 0.3), 0.8, false)
			br.rotation.z = -sx * 0.4
		Kit.spike(n, 0.07, 0.2, Color(1.0, 0.85, 0.2), Vector3(0, 0.82, 0), Vector3(0, 1, 0))    # 불꽃 뿔
	else:
		Kit.box(n, Vector3(0.2, 0.22, 0.05), Color(1, 1, 1), Vector3(0, 0.22, 0.32), 0.8, false)    # 방패
		Kit.box(n, Vector3(0.1, 0.12, 0.06), base, Vector3(0, 0.22, 0.34), 0.8, false)
	var ring := Kit.sphere(n, 0.5, base.lightened(0.3), Vector3(0, 0.02, 0), Vector3(1, 0.08, 1), 0.5, false)
	Kit.fade(ring, 0.5)
	return n


## 방귀 로켓: 빨간 로켓에 똥 창문, 꽁무니에 초록 방귀
func _make_rocket(n: Node3D) -> Node3D:
	var body := Kit.capsule(n, 0.2, 0.8, Color(0.92, 0.25, 0.2), Vector3(0, 0.5, 0))
	body.rotation.z = 0.0
	Kit.spike(n, 0.2, 0.3, Color(0.95, 0.9, 0.85), Vector3(0, 0.95, 0), Vector3.UP)
	Kit.sphere(n, 0.09, Color(0.56, 0.33, 0.15), Vector3(0, 0.6, 0.18))
	for k in 3:
		var a := k * TAU / 3.0
		Kit.box(n, Vector3(0.05, 0.22, 0.16), Color(1, 0.8, 0.2), Vector3(cos(a) * 0.2, 0.2, sin(a) * 0.2))
	for k in 3:
		var puff := Kit.sphere(n, 0.1 + k * 0.04, Color(0.65, 0.9, 0.35), Vector3(0, 0.05 - k * 0.12, 0), Vector3.ONE, 0.8, false)
		Kit.fade(puff, 0.4)
	var glow := Kit.sphere(n, 0.5, Color(1, 0.5, 0.3), Vector3(0, 0.02, 0), Vector3(1, 0.08, 1), 0.5, false)
	Kit.fade(glow, 0.6)
	return n


## 썩은 빵: 갈색 식빵에 초록 곰팡이, 냄새 김이 모락모락
func _make_bread(n: Node3D) -> Node3D:
	var crust := Color(0.62, 0.42, 0.2)
	Kit.box(n, Vector3(0.62, 0.5, 0.36), crust, Vector3(0, 0.3, 0), 0.6)
	Kit.sphere(n, 0.33, crust, Vector3(0, 0.56, 0), Vector3(1, 0.55, 0.58), 0.6)
	Kit.box(n, Vector3(0.52, 0.42, 0.02), Color(0.93, 0.85, 0.6), Vector3(0, 0.3, 0.185), 0.8, false)
	for sp in [Vector3(-0.15, 0.4, 0.2), Vector3(0.12, 0.22, 0.2), Vector3(0.05, 0.62, 0.12), Vector3(0.22, 0.48, 0.1), Vector3(-0.2, 0.15, 0.19)]:
		Kit.sphere(n, 0.07, Color(0.45, 0.75, 0.2), sp, Vector3(1, 1, 0.5), 0.7)
	for k in 3:
		var puff := Kit.sphere(n, 0.1 + k * 0.03, Color(0.65, 0.85, 0.35), Vector3(-0.1 + k * 0.1, 0.85 + k * 0.17, 0), Vector3.ONE, 0.6, false)
		Kit.fade(puff, 0.45)
	var glow := Kit.sphere(n, 0.5, Color(0.5, 0.8, 0.2), Vector3(0, 0.02, 0), Vector3(1, 0.08, 1), 0.5, false)
	Kit.fade(glow, 0.6)
	return n


## 똥의 신 각성 충격파: 금빛 고리 두 겹 + 번쩍
func on_god_wave(radius: float) -> void:
	_god_wave_fx(radius)
	burst(hero3 + Vector3(0, 0.6, 0), _god_color(), 24, 1.6)
	flash(_god_color().lightened(0.4), 0.5)
	shake(0.35, 0.4)
	for k in 10:    # 각성 시작: 영웅 고유 조각이 사방으로 터져요
		var a := k * TAU / 10.0
		_god_bit(hero3 + Vector3(0, 0.7, 0), Vector3(cos(a), 0.6, sin(a)) * 4.0)


## 각성 시작 충격: 영웅마다 모양이 달라요 (2026-12-15 오빠: "임팩트도 걍 원형인데 케릭에 맞게").
## 조각들이 실제 피해 범위 끝까지 퍼져 나가요. 흰 고리·원형 판은 쓰지 않아요.
func _god_wave_fx(radius: float) -> void:
	var g := Node3D.new()
	g.position = hero3 + Vector3(0, 0.1, 0)
	add_child(g)
	var R := radius * K
	var hid := _hero_id
	var n := 12
	var col := _god_color()
	var life := 0.7
	var arc := 0.0       # 포물선 높이
	var spin := 0.0
	var grow := 0.0
	var stay := false
	match hid:
		"prince":    # 금빛 햇살 기둥
			n = 14
			for k in n:
				var a := k * TAU / n
				var c := Node3D.new()
				var ray := Kit.box(c, Vector3(0.14, 0.1, 1.6), Color(1.0, 0.85, 0.25), Vector3.ZERO, 2.0, false)
				ray.rotation.y = 0.0
				c.set_meta("dir", Vector3(cos(a), 0, sin(a)))
				c.rotation.y = atan2(cos(a), sin(a))
				g.add_child(c)
		"kid":    # 꽃잎 소나기
			n = 18
			arc = 1.4
			spin = 6.0
			for k in n:
				var a := k * TAU / n
				var c := _god_bit_node("kid")
				c.scale = Vector3.ONE * 2.2
				c.set_meta("dir", Vector3(cos(a), 0, sin(a)))
				g.add_child(c)
		"runny":    # 똥물이 사방으로 튀어요
			n = 16
			arc = 2.0
			for k in n:
				var a := k * TAU / n
				var c := _god_bit_node("runny")
				c.scale = Vector3.ONE * 2.6
				c.set_meta("dir", Vector3(cos(a), 0, sin(a)))
				g.add_child(c)
		"gassy":    # 초록 방귀 구름이 번져요
			n = 9
			grow = 1.5
			life = 0.9
			for k in n:
				var a := k * TAU / n
				var c := _god_bit_node("gassy")
				c.scale = Vector3.ONE * 1.8
				c.set_meta("dir", Vector3(cos(a), 0, sin(a)))
				g.add_child(c)
		"icy":    # 땅에서 얼음 가시가 솟아요
			n = 16
			stay = true
			life = 0.9
			for k in n:
				var a := k * TAU / n
				var c := Node3D.new()
				Kit.spike(c, 0.22, 1.1, Color(0.75, 0.95, 1.0), Vector3.ZERO, Vector3.UP, true)
				c.set_meta("dir", Vector3(cos(a), 0, sin(a)))
				g.add_child(c)
		"rock":    # 돌덩이가 튀고 구르며
			n = 12
			arc = 1.6
			spin = 7.0
			for k in n:
				var a := k * TAU / n
				var c := Node3D.new()
				Kit.box(c, Vector3(0.5, 0.4, 0.45), Color(0.5, 0.4, 0.33), Vector3.ZERO, 0.0, true)
				c.set_meta("dir", Vector3(cos(a), 0, sin(a)))
				g.add_child(c)
		"ddongyeon":    # 작은 UFO 떼가 날아가요
			n = 8
			arc = 0.6
			spin = 8.0
			for k in n:
				var a := k * TAU / n
				var c := _god_bit_node("ddongyeon")
				c.scale = Vector3.ONE * 2.6
				c.set_meta("dir", Vector3(cos(a), 0, sin(a)))
				g.add_child(c)
		_:    # 근육: 굵은 빨간 충격 뿔이 바깥으로
			n = 10
			for k in n:
				var a := k * TAU / n
				var c := Node3D.new()
				var d := Vector3(cos(a), 0, sin(a))
				Kit.spike(c, 0.3, 1.5, Color(1.0, 0.4, 0.3), Vector3.ZERO, d, true)
				c.set_meta("dir", d)
				g.add_child(c)
	_fx.append({"node": g, "life": life, "max": life, "kind": "godwave", "R": R, "arc": arc, "spin": spin, "grow": grow, "stay": stay})


## 진화한 범위 스킬이 터질 때: 가운데서 금빛 가시가 별 모양으로 쫙 뻗어요 (실제 범위 안쪽까지만, 고리 아님)
func on_evo_mark(p: Vector3, radius: float) -> void:
	if _fx.size() > 110:
		return
	var R := clampf(radius * K * 0.8, 0.6, 4.0)
	var g := Node3D.new()
	g.position = p + Vector3(0, 0.12, 0)
	g.rotation.y = randf() * TAU
	add_child(g)
	var n := 6
	for k in n:
		var a := k * TAU / n
		var d := Vector3(cos(a), 0, sin(a))
		var len := R * (1.0 if k % 2 == 0 else 0.65)
		var c := Kit.spike(g, 0.16 + R * 0.04, len, Color(1.0, 0.8, 0.25) if k % 2 == 0 else Color(1.0, 0.6, 0.2), Vector3.ZERO, d, true)
		c.position = d * len * 0.5
	var crown := Node3D.new()    # 가운데 작은 금 왕관 별
	g.add_child(crown)
	for k in 5:
		var a := k * TAU / 5.0
		Kit.spike(crown, 0.07, 0.32, Color(1.0, 0.88, 0.35), Vector3(cos(a) * 0.14, 0.05, sin(a) * 0.14), Vector3.UP, false)
	g.scale = Vector3(0.2, 1.0, 0.2)
	var tw := create_tween()
	tw.tween_property(g, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.2)
	tw.tween_property(g, "scale", Vector3(1.1, 0.01, 1.1), 0.2)
	tw.tween_callback(g.queue_free)


func on_slam(radius: float, col := Color(1, 0.8, 0.3, 0.8)) -> void:
	_cast(_face3, 0.08, -0.2, 0.0)
	_shock(hero3, radius * K, col)
	burst(hero3 + Vector3(0, 0.3, 0), Color(0.6, 0.5, 0.45), 8, 1.0)


## 근육 주먹: 커다란 주먹이 하늘에서 쾅 내리쳐요 (2026-11-29 사용자: "근육 주먹이 안 보여"). 진화하면 주황빛.
func on_fist_slam(radius: float, evo: bool) -> void:
	on_slam(radius, Color(1.0, 0.55, 0.2) if evo else Color(1.0, 0.8, 0.3))
	var fist := Node3D.new()
	var land := hero3 + _face3 * 1.3    # 2026-12-29: 영웅을 덮지 않게 바로 앞에, 크기도 줄였어요
	fist.position = land + Vector3(0, 4.6, 0)
	fist.scale = Vector3.ONE * 0.78
	add_child(fist)
	# 2026-12-08 주인님 "주먹처럼 안 생겼어" → 손가락 네 개 + 엄지 + 손목밴드 + 팔뚝 (Kit.fist)
	var f := Kit.fist(fist, Color(1.0, 0.7, 0.45))
	f.rotation.x = -1.0
	var tw := create_tween()
	tw.tween_property(fist, "position", land + Vector3(0, 0.75, 0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _fist_cracks(radius))
	tw.tween_property(fist, "scale", Vector3(1.0, 0.5, 1.0), 0.06)
	tw.tween_property(fist, "scale", Vector3.ONE * 0.78, 0.1)
	tw.tween_interval(0.2)
	tw.tween_property(fist, "scale", Vector3.ZERO, 0.18)
	tw.tween_callback(fist.queue_free)


## 주먹이 닿은 자리의 갈라진 땅 금 (잠깐 보였다 사라져요)
func _fist_cracks(radius: float) -> void:
	_crack(hero3, radius * K * 0.95)
	for k in 7:    # 둘레 땅이 들썩 솟아요
		var d := Vector3(cos(k * TAU / 7.0), 0, sin(k * TAU / 7.0))
		var rk := SkillFx.put(self, "earth", hero3 + d * radius * K * 0.85, Color.WHITE)
		rk.rotation.y = k * 1.7
		_rise(rk, 0.55, 0.55)
	burst(hero3 + _face3 * 1.3 + Vector3(0, 0.4, 0), Color(0.75, 0.6, 0.45), 14, 1.4)
	shake(0.14, 0.18)


## 줄넘기: 양손 손잡이를 쥔 채 분홍 줄 고리가 빙글빙글 휘돌아요 (2026-11-29 사용자: "줄넘기 임팩트가 원형인데 다른 스킬과 똑같지 않나")
func on_rope(radius: float, col := Color(1, 0.45, 0.7)) -> void:
	_cast(_face3, 0.0, 0.2, 0.0)
	var R := radius * K
	var g := Node3D.new()
	g.position = hero3 + Vector3(0, 0.45, 0)
	add_child(g)
	var c := Color(col.r, col.g, col.b)
	for ghost in 3:
		var arm := Node3D.new()
		arm.rotation.y = -0.32 * ghost    # 뒤따르는 흐린 줄 = 휙휙 잔상
		g.add_child(arm)
		var a := 1.0 - ghost * 0.38
		var m := Kit.mat(Color(c.r, c.g, c.b, a) if ghost > 0 else c, 0.3, 0.5, false, ghost == 0)
		var n := 16
		var prev := Vector3.ZERO
		for i in range(1, n + 1):
			var t := float(i) / n
			# 손잡이 두 개에서 나와 멀리 둥글게 돌아오는 고리 모양
			var p := Vector3(sin(TAU * t) * R * 0.32, sin(PI * t) * 0.25 * R * 0.3, sin(PI * t) * R)
			var seg := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.07
			cy.bottom_radius = 0.07
			cy.height = 1.0
			cy.radial_segments = 6
			cy.rings = 1
			seg.mesh = cy
			seg.material_override = m
			arm.add_child(seg)
			Kit.stretch_between(seg, prev, p)
			prev = p
		if ghost == 0:
			for sx in [-1.0, 1.0]:
				var h := Kit.capsule(arm, 0.09, 0.4, Color(1, 0.85, 0.2), Vector3(sx * 0.16, 0, 0.05))
				h.rotation.x = PI / 2
	_fx.append({"node": g, "life": 0.42, "max": 0.42, "kind": "rope2"})


func on_boom(pos: Vector2, radius: float, col := Color(1, 0.6, 0.15, 0.75), word := "펑!", fx := "") -> void:
	if fx != "":
		_pop_fx(fx, pos, radius, Color(col.r, col.g, col.b))
		# 물기둥·돌가시·사탕 같은 스킬에는 불꽃 폭발을 덧씌우지 않아요 (2026-11-29 사용자: "스킬에 맞게 임팩트를")
		if not fx in ["meteor", "bombard"]:
			if randf() < 0.4:
				comic(screen_of(pos), word, col.lightened(0.2), 0.6)
			return
	var debris := Color(0.5, 0.28, 0.1)
	if word == "펑!" and not _hero_fx.is_empty():
		col = Color(_hero_fx.main.r, _hero_fx.main.g, _hero_fx.main.b, 0.75)
		word = _hero_fx.word
		debris = _hero_fx.debris
	_boom3d(to3(pos, 0.2), radius * K, col)
	if word == "펑!" and _hero_id == "prince":
		_rise(SkillFx.put(self, "splash", to3(pos), Color(0.68, 0.4, 0.18)), 0.5, clampf(radius * K * 1.2, 0.8, 1.8))
		_chips(to3(pos, 0.5), "poop", Color(0.72, 0.42, 0.18), 7, 1.3)
	_hit_star(to3(pos, 0.5), minf(radius * K * 0.85, 1.6), Color(col.r, col.g, col.b), 0.3)
	burst(to3(pos, 0.4), debris, 8, 1.0)
	if randf() < 0.4:
		comic(screen_of(pos), word, col.lightened(0.2), 0.6)


## 바닥 스킬 모양 하나 만들기
func _build_floor_skill(h: Node3D, style: String, col: Color) -> void:
	var c := Color(col.r, col.g, col.b)
	match style:
		"banana":
			# 노란 껍질 세 장이 쫙 벌어져 있고 가운데 꼭지
			for k in 3:
				var a := TAU * k / 3.0 + 0.3
				var peel := Kit.capsule(h, 0.22, 1.0, Color(1, 0.86, 0.2), Vector3(cos(a) * 0.4, 0.14, sin(a) * 0.4))
				peel.rotation = Vector3(0, -a, PI / 2 - 0.25)
				peel.scale = Vector3(1, 1, 0.75)
				Kit.sphere(h, 0.07, Color(0.45, 0.3, 0.1), Vector3(cos(a) * 0.78, 0.12, sin(a) * 0.78))
			Kit.sphere(h, 0.17, Color(1, 0.95, 0.75), Vector3(0, 0.15, 0), Vector3(1, 0.6, 1))
			Kit.cylinder(h, 0.06, 0.08, 0.25, Color(0.45, 0.3, 0.1), Vector3(0, 0.3, 0))
		"gravity":
			# 중력 구슬: 반질한 보라 블랙홀 + 빙글 도는 빛 고리 두 겹 + 빨려 드는 작은 별
			Kit.sphere(h, 0.42, Color(0.1, 0.05, 0.22), Vector3(0, 0.5, 0))
			SkillFx.put(h, "hole", Vector3(0, 0.06, 0), Color.WHITE, 0.35, false).scale = Vector3(1.7, 1.7, 1.7)
			var halo := Kit.torus(h, 0.5, 0.6, Color(1.0, 0.65, 1.0), Vector3(0, 0.5, 0), 1.6, false)    # 구슬을 비스듬히 감은 빛 고리
			halo.rotation.x = 0.7
			for k in 4:
				var ga := TAU * k / 4.0
				SkillFx.put(h, "star", Vector3(cos(ga) * 1.35, 0.4, sin(ga) * 1.35), Color(1, 0.85, 0.4), 0.5).scale = Vector3.ONE * 0.35
		"mine":
			# 반쯤 묻힌 초록 냄새 폭탄 + 불 붙은 심지 + 빨간 불빛
			Kit.sphere(h, 0.45, c.darkened(0.2), Vector3(0, 0.15, 0), Vector3(1, 0.7, 1))
			Kit.torus(h, 0.3, 0.42, Color(0.3, 0.3, 0.3), Vector3(0, 0.08, 0))
			Kit.cylinder(h, 0.04, 0.04, 0.35, Color(0.55, 0.4, 0.25), Vector3(0, 0.6, 0))
			Kit.sphere(h, 0.09, Color(1, 0.3, 0.1), Vector3(0, 0.8, 0), Vector3.ONE, 3.0, false)
			for k in 3:
				Kit.sphere(h, 0.12, Color(0.6, 0.85, 0.3), Vector3(cos(k * 2.1) * 0.5, 0.45 + k * 0.1, sin(k * 2.1) * 0.5), Vector3.ONE, 0.3)
		"slide":
			# 반질반질 미끄러운 설사길 + 하얀 반짝 줄
			var blob := Kit.cylinder(h, 1.0, 1.0, 0.05, c, Vector3(0, 0.02, 0), 0.2)
			blob.scale = Vector3(1, 1, 0.75)
			Kit.box(h, Vector3(0.6, 0.02, 0.08), Color(1, 1, 0.9), Vector3(-0.2, 0.06, -0.25), 1.5, false).rotation.y = 0.4
			Kit.sphere(h, 0.12, c.lightened(0.2), Vector3(0.45, 0.06, 0.2), Vector3(1, 0.5, 1))
		"ice":
			# 육각 얼음판 + 작은 얼음 결정
			var tile := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.0
			cm.bottom_radius = 1.0
			cm.height = 0.06
			cm.radial_segments = 6
			tile.mesh = cm
			tile.material_override = Kit.mat(c, 0.5, 0.2)
			tile.position = Vector3(0, 0.03, 0)
			h.add_child(tile)
			for k in 3:
				var a := k * 2.1
				Kit.spike(h, 0.08, 0.3, Color(0.85, 0.97, 1.0), Vector3(cos(a) * 0.5, 0.05, sin(a) * 0.5), Vector3.UP).material_override = Kit.mat(Color(0.85, 0.97, 1.0), 1.0)
		_:
			# 보통 웅덩이: 반들반들한 고인 물 + 부글 거품
			var pool := Kit.cylinder(h, 1.0, 1.0, 0.05, c, Vector3(0, 0.02, 0), 0.25)
			pool.scale = Vector3(1, 1, 0.9)
			for k in 3:
				var a := k * 2.3
				Kit.sphere(h, 0.1, c.lightened(0.25), Vector3(cos(a) * 0.45, 0.06, sin(a) * 0.4), Vector3(1, 0.6, 1))


## 입체 효과용 재료: 빛을 받는 크레용 3D + 살짝 빛나요 (2026-11-28 사용자: "스킬 이펙트를 3D처럼")
## 만화 구름 뭉치 하나: 큰 공 가운데 + 둘레 작은 공 넷 + 위 혹 하나 (2026-11-29 사용자: "방구면 구름 모양", "죄다 동그래")
## 하나짜리 모양이든 여러 공 뭉치든 같이 흐려져요
func _fade(node: Node3D, t: float) -> void:
	if node is GeometryInstance3D:
		Kit.fade(node, t)
	for c in node.get_children():
		if c is GeometryInstance3D:
			Kit.fade(c, t)


func _cloud_node(col: Color, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var m := _fx_mat(col, 0.25)
	var ml := _fx_mat(col.lightened(0.18), 0.25)
	for t in [[0.0, 0.1, 0.0, 0.85], [0.75, 0.0, 0.1, 0.6], [-0.72, 0.02, -0.05, 0.62], [0.1, 0.0, 0.62, 0.58], [-0.1, 0.0, -0.6, 0.56], [0.25, 0.62, 0.1, 0.55]]:
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = t[3]
		sm.height = t[3] * 2.0
		sm.radial_segments = 16
		sm.rings = 8
		b.mesh = sm
		b.material_override = ml if t[1] > 0.5 else m
		b.position = Vector3(t[0], t[1], t[2])
		n.add_child(b)
	n.rotation.y = randf() * TAU
	n.scale = Vector3.ONE * 0.3
	return n


func _fx_mat(col: Color, glow := 1.0) -> Material:
	return Kit.mat(Color(col.r, col.g, col.b), glow * 0.45, 0.5, false, true)


## 입체 폭발: 가운데 하얀 불덩이 + 둘레에 뭉게뭉게 구름 덩이들이 부풀며 솟아요
func _boom3d(p: Vector3, r: float, col: Color) -> void:
	var g := Node3D.new()
	g.position = p
	add_child(g)
	var core := Kit.sphere(g, 0.45, col.lightened(0.6), Vector3(0, 0.35, 0), Vector3.ONE, 2.5, false)
	core.material_override = Kit.mat(col.lightened(0.6), 2.5, 0.5, true, false)
	var n := 5 if _fx.size() < 80 else 3
	for i in n:
		var a := TAU * i / n + randf() * 0.5
		var d := Vector3(cos(a), 0, sin(a)) * randf_range(0.35, 0.55)
		var c := col.lerp(Color(0.45, 0.4, 0.4), 0.15 + randf() * 0.25) if i % 2 else col
		var puff := Kit.sphere(g, randf_range(0.3, 0.42), c, d + Vector3(0, randf_range(0.2, 0.55), 0))
		puff.material_override = _fx_mat(c, 1.2)
	if _fx.size() < 40 and randf() < 0.5:
		Kit.light(g, Vector3(0, 0.8, 0), Color(col.r, col.g, col.b), 3.0, r * 2.5)
	_fx.append({"node": g, "life": 0.42, "max": 0.42, "kind": "boom3d", "r": r})


## 부메랑 모양 (ㄱ자로 꺾인 두꺼운 날개, 크기 1)
func _boomerang_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for arm in [-1.0, 1.0]:
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 0.22, 0.32)
		st.append_from(bm, 0, Transform3D(Basis(Vector3.UP, arm * 0.6), Vector3(0, 0, 0)).translated_local(Vector3(0.45, 0, 0)))
	st.generate_normals()
	return st.commit()


## 부메랑이 적을 맞혔어요: 퍽!
## 크리티컬! 금빛 별 터짐 + 큰 숫자 + 살짝 번쩍
func on_crit(pos: Vector2, dmg: float) -> void:
	var p := to3(pos, 0.7)
	_chips(p, "star", Color(1, 0.85, 0.2), 4, 1.1)
	burst(p, Color(1, 0.4, 0.2), 4, 0.8)
	_hit_star(p, 0.85, Color(1, 0.75, 0.15), 0.3)
	comic(screen_of(pos) + Vector2(randf_range(-20, 20), -60), "크리티컬! %d" % int(dmg), Color(1, 0.82, 0.2), 0.8)
	shake(0.06, 0.08)


## 얼음똥이 맞았어요: 얼음 파편이 튀고 파란 고리가 퍼지고 "꽁!"
func on_ice_hit(pos: Vector2, evo: bool) -> void:
	if _debris.size() < 90:
		burst(to3(pos, 0.6), Color(0.75, 0.95, 1.0), 7 if evo else 5, 0.8)
	_hit_star(to3(pos, 0.5), (66.0 if evo else 48.0) * K, Color(0.65, 0.92, 1.0))
	if randf() < 0.22:
		comic(screen_of(pos), "꽁!" if randf() < 0.6 else "얼음!", Color(0.6, 0.9, 1.0), 0.6)
	shake(0.03, 0.06)


## 던지는 스킬이 맞은 순간: 스킬 색 조각 + 작은 3D 고리 + 가끔 의성어 (2026-11-29 사용자: "뚫어뻥 같은 스킬 임팩트가 없네")
var _shot_hit_cd := 0.0
## 던진 것마다 맞을 때 튀는 조각 모양이 달라요: 얼음은 얼음 조각, 물총은 물방울, 종이비행기는 종이 조각, 돌은 돌 부스러기, 방귀는 초록 뭉치
const SHOT_STYLE := {"shard": "ice", "blizzard": "ice", "snowball": "snow", "icicle": "ice",
	"squirt": "water", "spray": "mud", "plane": "paper", "slingshot": "rock", "gravel": "rock", "boulder": "rock", "barbell": "rock",
	"gasball": "fart", "twister": "fart", "beans": "fart", "marbles": "glass", "candy": "candy", "plunger": "plunger"}


func on_shot_hit(pos: Vector2, col: Color, word: String, big: bool, src := "") -> void:
	var style: String = SHOT_STYLE.get(src, "")
	if _debris.size() < 90:
		_shot_chips(to3(pos, 0.5), style, col, 6 if big else 4)
	if _shot_hit_cd > _t:
		return
	_shot_hit_cd = _t + 0.05
	_hit_star(to3(pos, 0.55), (62.0 if big else 42.0) * K, Color(col.r, col.g, col.b).lightened(0.1))
	if word != "" and randf() < (0.45 if big else 0.25):
		comic(screen_of(pos), word, col.lightened(0.35), 0.6 if big else 0.5)
	shake(0.04 if big else 0.02, 0.07)


func _shot_chips(p: Vector3, style: String, col: Color, n: int) -> void:
	for i in n:
		var v := Vector3(randf_range(-1, 1), randf_range(0.5, 1.4), randf_range(-0.4, 0.8)).normalized() * randf_range(3.0, 6.0)
		var bit: MeshInstance3D
		match style:
			"ice":
				bit = Kit.cylinder(self, 0.0, 0.07, 0.3, Color(0.75, 0.95, 1.0), p, 0.8, false)
				bit.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
			"snow":
				bit = Kit.sphere(self, 0.1, Color(1, 1, 1), p, Vector3.ONE, 0.5, false)
			"water", "mud":
				bit = Kit.sphere(self, 0.08, col.lightened(0.2), p, Vector3(1, 1.4, 1), 0.6, false)
				v.y *= 1.3
			"paper":
				bit = Kit.box(self, Vector3(0.2, 0.02, 0.14), Color(1, 1, 0.97), p, 0.2, false)
				bit.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
				v *= 0.6
			"rock":
				var m := SphereMesh.new()
				m.radius = 0.1
				m.height = 0.18
				m.radial_segments = 5
				m.rings = 3
				bit = MeshInstance3D.new()
				bit.mesh = m
				bit.material_override = Kit.mat(Color(0.55, 0.5, 0.45) if i % 2 else col)
				bit.position = p
				add_child(bit)
			"fart":
				bit = Kit.sphere(self, 0.16, Color(0.6, 0.82, 0.32), p, Vector3.ONE, 0.2, false)
				v *= 0.45
			"candy":
				bit = Kit.sphere(self, 0.09, [Color(1, 0.4, 0.7), Color(1, 0.85, 0.2), Color(0.4, 0.75, 1.0)][i % 3], p, Vector3(1.5, 0.7, 0.7), 0.6, false)
			"glass":
				bit = Kit.sphere(self, 0.07, col.lightened(0.4), p, Vector3.ONE, 1.2, false)
			"plunger":
				bit = Kit.sphere(self, 0.09, Color(0.9, 0.2, 0.2) if i % 2 else Color(0.6, 0.4, 0.2), p, Vector3.ONE, 0.3, false)
			_:
				bit = Kit.sphere(self, randf_range(0.06, 0.12), col.lightened(0.15), p, Vector3.ONE, 0.8, false)
		_debris.append({"node": bit, "v": v, "life": randf_range(0.3, 0.5)})


func on_bhit(pos: Vector2, evo: bool) -> void:
	if _debris.size() < 90:
		burst(to3(pos, 0.5), Color(1, 0.8, 0.3) if evo else Color(0.7, 0.45, 0.2), 5, 0.9)
	if randf() < 0.18:
		comic(screen_of(pos), "퍽!", Color(1, 0.75, 0.25), 0.55)
	shake(0.03, 0.08)


## 보라 광선 (진화하면 무지개): 손끝이 번쩍 → 굵은 빛줄기(하얀 심 + 보라 빛) → 맞은 곳마다 불꽃
func on_beam(from: Vector2, dir: Vector2, length: float, width: float, evo: bool, hits: Array = []) -> void:
	_cast(Vector3(dir.x, 0, dir.y), -0.16, -0.06, -0.24)    # 광선의 힘에 뒤로 밀려요
	var col := Color(0.72, 0.3, 1.0)
	if not _hero_fx.is_empty():
		col = _hero_fx.main
	if evo:
		col = Color.from_hsv(fmod(_t * 0.7 + randf(), 1.0), 0.75, 1.0)
	var a := to3(from, 0.6)
	var c := to3(from + dir * length, 0.6)
	var yaw := atan2(dir.x, dir.y)
	for layer in 2:
		var b := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = 12
		b.mesh = cm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if layer == 0 else BaseMaterial3D.BLEND_MODE_MIX
		m.albedo_color = Color(col.lightened(0.1), 0.75) if layer == 0 else Color(1, 0.95, 1.0, 0.95)
		b.material_override = m
		b.position = (a + c) * 0.5
		b.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2)
		var w := width * K * (1.6 if layer == 0 else 0.5)
		add_child(b)
		_fx.append({"node": b, "life": 0.35, "max": 0.35, "kind": "beam", "mat": m, "w": w, "len": length * K, "yaw": yaw, "a0": m.albedo_color.a})
	# 광선을 휘감는 나선 빛줄기 (2026-12-29). 진화한 무지개 광선은 여러 줄기라 화면이 꽉 차서 빼요
	if not evo:
		var hx := SkillFx.put(self, "helix", (a + c) * 0.5, col.lightened(0.25), 0.8, false)
		hx.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * 0.01)
		_fx.append({"node": hx, "life": 0.4, "max": 0.4, "kind": "helix", "w": width * K * 1.5, "len": length * K, "yaw": yaw})
	# 손끝 번쩍
	_hit_star(a, width * K * 2.0, col, 0.24)
	# 맞은 곳마다 보라 불꽃
	for i in mini(hits.size(), 6):
		burst(to3(hits[i], 0.6), col.lightened(0.3), 4, 0.8)
	flash(col.lightened(0.5), 0.14)
	shake(0.06, 0.15)
	if hits.size() > 0 and randf() < 0.45:
		comic(screen_of(from + dir * minf(length * 0.45, 260.0)), "콰앙!" if _hero_fx.is_empty() else String(_hero_fx.beam), col.lightened(0.35), 0.8)


## 번개 (하늘에서 쾅)
func on_bolt(pos: Vector2, radius: float) -> void:
	_cast(to3(pos) - hero3, -0.12, 0.14, 0.0)
	var p := to3(pos)
	var bolt := Node3D.new()
	add_child(bolt)
	var bcol := Color(1, 0.95, 0.4)
	var hid: String = _hero_id
	if hid == "icy" or hid == "runny":
		# 얼음 똥은 우박, 설사 똥은 철퍽 떨어지는 덩어리: 하늘에서 큰 덩이가 줄줄이
		bcol = Color(0.85, 0.97, 1.0) if hid == "icy" else Color(0.7, 0.48, 0.15)
		for i in 4:
			Kit.sphere(bolt, 0.28 - i * 0.04, bcol, Vector3(randf_range(-0.2, 0.2), 0.4 + i * 1.3, 0), Vector3.ONE, 1.0, i == 0)
		burst(p + Vector3(0, 0.3, 0), bcol, 6, 1.0)
		if randf() < 0.3:
			comic(screen_of(pos), "우박!" if hid == "icy" else "철퍽!", bcol, 0.55)
	else:
		if hid == "gassy":
			bcol = Color(0.6, 1.0, 0.35)
		elif hid == "kid":
			bcol = Color(1, 0.6, 0.9)
		var tint := Color.WHITE if hid == "prince" else bcol
		var stem := SkillFx.put(bolt, "bolt%d" % (randi() % 4), Vector3.ZERO, tint, 0.8, false)
		stem.rotation.y = randf_range(-0.4, 0.4)
	bolt.position = p
	_fx.append({"node": bolt, "life": 0.3, "max": 0.3, "kind": "bolt"})
	_crack(p, minf(radius * K * 1.2, 1.2), 0.5)
	burst(p + Vector3(0, 0.3, 0), bcol, 6, 1.0)
	_hit_star(p + Vector3(0, 0.3, 0), minf(radius * K, 1.5), bcol, 0.3)


## 가시가 사방으로
func on_thorns(radius: float) -> void:
	for i in 12:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
		var sp := Kit.spike(self, 0.06, 0.5, Color(0.75, 0.75, 0.85) if _hero_fx.is_empty() else _hero_fx.debris, hero3 + Vector3(0, 0.5, 0), d)
		_fx.append({"node": sp, "life": 0.3, "max": 0.3, "kind": "thorn", "dir": d, "r": radius * K})


## ---------------------------------------------------------------- 잘 보이는 스킬 모습
## (2026-11-29 사용자: "스킬들 중에 눈에 안 보이는 것들이 좀 있어, 투사체라든지 확실히 보였으면")

## 하늘에서 떨어지는 스킬: 바닥에 떨어질 곳 표시 + 떨어지는 3D 물체 + 꼬리
func on_drop(pos: Vector2, fall: float, radius: float, col: Color, fx: String) -> void:
	var b := to3(pos, 0.25)
	_cast(b - hero3, -0.14, 0.14, 0.0)    # 하늘을 올려다보며 쭉 펴요
	var mark := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	mark.mesh = tm
	mark.material_override = Kit.mat(Color(col.r, col.g, col.b), 1.5, 0.5, true, false)
	mark.position = to3(pos, 0.05)
	add_child(mark)
	_fx.append({"node": mark, "life": fall, "max": fall, "kind": "mark", "r": maxf(radius * K, 0.45)})
	var n := Node3D.new()
	add_child(n)
	var a := b + Vector3(-1.6, 7.5, -2.2)
	var info := {"node": n, "life": fall, "max": fall, "kind": "fall", "a": a, "b": b}
	match fx:
		"meteor":    # 불타는 커다란 운석
			SkillFx.put(n, "rock", Vector3.ZERO, Color(0.85, 0.55, 0.42)).scale = Vector3.ONE * 1.25
			var fire := SkillFx.put(n, "flame", Vector3(0, 0.1, 0), Color(1, 0.55, 0.12), 0.8, false)    # 위로 타오르는 불꽃
			fire.scale = Vector3(1.1, 1.5, 1.1)
			info.spin = 3.0
			info.trail = Color(1, 0.55, 0.15, 0.7)
			info.ts = 0.75
		"bombard":    # 초록 방귀탄: 통통한 폭탄 + 꼬리 날개 + 불붙은 심지
			Kit.sphere(n, 0.36, Color(0.5, 0.78, 0.22), Vector3.ZERO, Vector3(1, 1.15, 1))
			for k in 3:
				var fin := Kit.box(n, Vector3(0.05, 0.28, 0.24), Color(0.3, 0.5, 0.15), Vector3(cos(k * TAU / 3.0) * 0.18, 0.4, sin(k * TAU / 3.0) * 0.18))
				fin.rotation.y = -k * TAU / 3.0
			Kit.sphere(n, 0.09, Color(1, 0.4, 0.1), Vector3(0, -0.4, 0), Vector3.ONE, 3.0, false)
			a = b + Vector3(-0.8, 6.5, -1.0)
			info.a = a
			info.spin = 6.0
			info.trail = Color(0.65, 0.9, 0.35, 0.6)
			info.ts = 0.45
		"ufo":    # 작은 UFO가 하늘에서 슝 날아와요
			SkillFx.put(n, "saucer", Vector3.ZERO, Color.WHITE, 0.15).scale = Vector3.ONE * 1.1
			b = b + Vector3(0, 1.7, 0)    # 땅에 닿지 않고 위에 떠서 광선을 쏴요
			a = b + Vector3(-3.0, 4.5, -2.0)
			info.a = a
			info.b = b
			info.spin = 4.0
			info.trail = Color(1, 0.6, 0.95, 0.55)
			info.ts = 0.16
		"icicle":    # 뾰족한 고드름이 아래로 쨍
			var sp := SkillFx.put(n, "ice", Vector3(0, 0.9, 0), Color.WHITE, 0.1)    # 거꾸로 선 얼음 수정
			sp.rotation.x = PI
			sp.scale = Vector3(1.0, 1.15, 1.0)
			a = b + Vector3(-0.3, 6.0, -0.4)
			info.a = a
			info.trail = Color(0.75, 0.95, 1.0, 0.35)
			info.ts = 0.14    # 큰 비눗방울처럼 보이지 않게 가는 꼬리만
	n.position = a
	if info.has("trail"):    # 떨어지는 길을 따라 매끈한 꼬리 (동그란 덩이를 줄줄이 남기지 않아요)
		var stk := MeshInstance3D.new()
		stk.mesh = _streak_mesh_cached()
		stk.material_override = _streak_mat_of(info.trail)
		stk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stk.scale = Vector3.ONE * 0.01
		stk.position = a
		add_child(stk)
		info.streak = stk
		info.face = Basis.looking_at(b - a, Vector3.UP, true)
	_fx.append(info)


## 땅 위 스킬이 터지는 순간: 스킬마다 다른 3D 모양
func _pop_fx(fx: String, pos: Vector2, radius: float, col: Color) -> void:
	var p := to3(pos)
	var r := radius * K
	_god_accent(p, r)
	match fx:
		"meteor":
			_rise(Kit.cylinder(self, 1.0, 1.0, 0.04, Color(0.2, 0.12, 0.08), p + Vector3(0, 0.03, 0)), 0.9, r * 0.8, 0.0, "puff")
			for k in 6:
				var d := Vector3(cos(k * TAU / 6.0), 0, sin(k * TAU / 6.0))
				_rise(_leaning("earth", p + d * r * 0.6, d, 0.5, Color(0.8, 0.65, 0.6)), 0.7, 0.85)
			_crack(p, r)
			_shock(p, r, Color(1, 0.6, 0.2), 0.4)
			_rise(SkillFx.put(self, "flame", p, Color(1, 0.5, 0.12), 0.7, false), 0.45, 1.3)    # 불길이 확 솟아요
			burst(p + Vector3(0, 0.5, 0), Color(1, 0.55, 0.15), 14, 1.5)
			burst(p + Vector3(0, 0.4, 0), Color(0.45, 0.3, 0.2), 10, 1.3)
			_hit_star(p + Vector3(0, 0.4, 0), minf(r * 0.9, 1.7), Color(1, 0.6, 0.15), 0.32)
			flash(Color(1, 0.6, 0.2), 0.16)
			shake(0.22, 0.3)
		"ufo":    # UFO 광선: 하늘의 접시에서 분홍 빛 기둥이 쏟아져요
			var g := Node3D.new()
			g.position = p
			add_child(g)
			var cone := Kit.cylinder(g, 0.18, maxf(r, 0.6), 1.7, Color(1, 0.7, 0.95), Vector3(0, 0.85, 0), 1.6, false)
			cone.material_override = Kit.mat(Color(1, 0.62, 0.95, 0.5), 1.6, 0.5, true, false)
			var ufo := SkillFx.put(g, "saucer", Vector3(0, 1.7, 0), Color.WHITE, 0.15)
			ufo.scale = Vector3.ONE * 1.1
			ufo.set_meta("saucer", true)
			_fx.append({"node": g, "life": 0.55, "max": 0.55, "kind": "ufo_beam"})
			burst(p + Vector3(0, 0.4, 0), Color(1, 0.6, 0.95), 12, 1.2)
			for k in 4:
				var star := _cute_star(Color(1, 0.88, 0.45) if k % 2 == 0 else Color(1, 0.7, 0.95), p)
				_fx.append({"node": star, "life": 0.55, "max": 0.55, "kind": "star_fly", "from": p, "dir": Vector3(cos(k * TAU / 4.0 + 0.5), 0, sin(k * TAU / 4.0 + 0.5)), "r": maxf(r * 0.8, 0.8), "s": 0.5})
			shake(0.05, 0.1)
		"bombard":
			for k in 6:
				var d := Vector3(cos(k * TAU / 6.0), 0, sin(k * TAU / 6.0))
				var puff := _cloud_node(Color(0.5, 0.72, 0.26), p)
				_fx.append({"node": puff, "life": 0.55, "max": 0.55, "kind": "puff_at", "dir": d, "r": r * 1.0, "s": 0.2, "from": p})
			shake(0.05, 0.1)
		"icicle":
			for k in 3:
				var d := Vector3(cos(k * 2.1), 0, sin(k * 2.1))
				if k > 0:
					_rise(_leaning("ice", p + d * 0.3, d, 0.45, Color.WHITE, 0.1), 0.6, 0.6)
			_rise(SkillFx.put(self, "ice", p, Color.WHITE, 0.1), 0.65, 1.1)
			burst(p + Vector3(0, 0.4, 0), Color(0.6, 0.9, 1.0), 6, 0.9)
			_hit_star(p + Vector3(0, 0.2, 0), 0.6, Color(0.7, 0.93, 1.0))
		"spike":    # 돌가시: 앞으로 하나씩 차례로 쑥
			var wait := (pos - _hero_pos()).length() * 0.0012
			var rk := SkillFx.put(self, "spire", p, Color.WHITE)
			rk.rotation.y = randf() * TAU
			_rise(rk, 0.65, 1.55, wait)
			_fx[-1].dust = Color(0.6, 0.55, 0.52)
		"quake":    # 지진: 바위 기둥이 땅을 뚫고 솟아요
			_crack(p, r * 1.3)
			for k in 3:
				var d := Vector3(cos(k * TAU / 3.0 + 0.4), 0, sin(k * TAU / 3.0 + 0.4))
				_rise(_leaning("earth", p + d * r * 0.55, d, 0.5), 0.65, 0.7, 0.04 * k)
			_rise(SkillFx.put(self, "earth", p, Color.WHITE), 0.7, 1.25)
			burst(p + Vector3(0, 0.3, 0), Color(0.55, 0.42, 0.3), 10, 1.2)
			shake(0.08, 0.15)
		"geyser":    # 설사 간헐천: 철퍽 솟는 걸쭉한 덩어리와 사방으로 튀는 방울 (2026-12-29. 곧은 기둥은 빼요: 2026-11-29 사용자)
			Kit.fade(_puddle_mark(p, r, col.darkened(0.1), 0.6), 0.2)
			var jet := SkillFx.put(self, "splash", p, col.lightened(0.3), 0.15)
			jet.rotation.y = randf() * TAU
			_rise(jet, 0.6, maxf(r * 1.6, 1.0))
			_chips(p + Vector3(0, 0.7, 0), "drop", col.lightened(0.25), 8, 1.1)
		"candy":    # 사탕 폭탄: 알록달록 사탕 조각과 별이 팡!
			var cc := [Color(1, 0.4, 0.7), Color(1, 0.85, 0.2), Color(0.4, 0.75, 1.0), Color(0.5, 0.9, 0.4), Color(1, 1, 1)]
			for k in 14:
				var d := Vector3(randf_range(-1, 1), randf_range(0.6, 1.5), randf_range(-1, 1)).normalized() * randf_range(3.5, 7.0)
				var bit := Kit.sphere(self, 0.11, cc[k % cc.size()], p + Vector3(0, 0.5, 0), Vector3(1.6, 0.7, 0.7), 0.6, false)
				bit.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
				_debris.append({"node": bit, "v": d, "life": randf_range(0.4, 0.65)})
			_hit_star(p + Vector3(0, 0.4, 0), r * 0.9, Color(1, 0.5, 0.8), 0.3)
			shake(0.04, 0.08)
		"fartpop":    # 방귀 풍선·냄새 지뢰: 초록 방귀 뭉치가 뭉게뭉게
			for k in 7:
				var d := Vector3(cos(k * TAU / 7.0), 0, sin(k * TAU / 7.0))
				var c := Color(0.5, 0.72, 0.26) if k % 2 else Color(0.62, 0.8, 0.32)
				var puff := _cloud_node(c, p)
				_fx.append({"node": puff, "life": 0.55, "max": 0.55, "kind": "puff_at", "dir": d, "r": r * 0.9, "s": 0.22, "from": p})
		"flush":    # 변기 물 소용돌이
			var w := Node3D.new()
			w.position = p + Vector3(0, 0.08, 0)
			add_child(w)
			SkillFx.put(w, "whirl", Vector3.ZERO, Color.WHITE, 0.15)    # 나선 물살이 가운데로 빨려 들어가요
			for k in 6:    # 가장자리에서 튀는 물방울
				var a := k * TAU / 6.0
				_debris.append({"node": Kit.sphere(self, 0.09, Color(0.6, 0.88, 1.0), p + Vector3(cos(a) * r, 0.3, sin(a) * r), Vector3(0.8, 1.3, 0.8), 0.3, true), "v": Vector3(cos(a) * 1.5, 4.5, sin(a) * 1.5), "life": 0.5})
			_fx.append({"node": w, "life": 0.65, "max": 0.65, "kind": "whirl", "r": maxf(r * 1.3, 0.9)})


## 둘레로 퍼지는 스킬: 줄넘기 줄, 방귀 뭉치, 얼음 가시, 돌덩이
func on_ring_fx(fx: String, radius: float, col: Color) -> void:
	var r := radius * K
	_god_accent(hero3, r * 0.6)
	_cast(_face3, 0.06, -0.2, 0.0)    # 몸을 꾹 눌렀다 튕기며 퍼뜨려요
	match fx:
		"rope":
			var n := Node3D.new()
			add_child(n)
			var rope := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.93
			tm.outer_radius = 1.0
			tm.rings = 48
			rope.mesh = tm
			rope.material_override = Kit.mat(Color(1, 0.45, 0.7), 1.2)
			rope.scale = Vector3(1, 1.6, 1)
			n.add_child(rope)
			for s in [-1.0, 1.0]:
				Kit.capsule(n, 0.08, 0.36, Color(0.95, 0.75, 0.2), Vector3(s, 0.05, 0))
			_fx.append({"node": n, "life": 0.45, "max": 0.45, "kind": "rope", "r": r, "yaw": randf() * TAU})
		"stink":
			for k in 12:
				var d := Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0))
				var c := Color(0.48, 0.68, 0.24) if k % 2 else Color(0.58, 0.76, 0.3)
				var puff := _cloud_node(c, hero3)
				_fx.append({"node": puff, "life": 0.6, "max": 0.6, "kind": "puff_out", "dir": d, "r": r * 0.9, "s": 0.28})
		"frost":
			for k in 14:
				var d := Vector3(cos(k * TAU / 14.0), 0, sin(k * TAU / 14.0))
				var ic := _leaning("ice", hero3 + d * r * (0.85 if k % 2 else 0.62), d, 0.35, Color.WHITE, 0.1)
				_rise(ic, 0.8, 0.95 if k % 2 else 0.65, 0.0 if k % 2 == 0 else 0.05)    # 안쪽에서 바깥으로 얼어붙어요
		"psychic":    # 염력 파동: 보랏빛 고리가 몇 겹으로 퍼지고, 별이 둘레로 튀어요
			for k in 2:    # 휘어진 빛 띠가 감기며 퍼져요 (안쪽 것은 거꾸로 돌아요)
				var mw := SkillFx.put(self, "mind", hero3, Color.WHITE, 0.5)
				mw.rotation.y = randf() * TAU
				if k == 1:
					mw.basis = Basis(Vector3.FORWARD, PI)
				mw.scale = Vector3.ONE * 0.05
				_fx.append({"node": mw, "life": 0.6, "max": 0.6, "kind": "spread", "r": r * (1.0 - k * 0.35), "spin": 5.0 if k == 0 else -5.0, "from": 0.2, "hero": true})
			for k in 8:
				var d := Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0))
				var star := _cute_star(Color(0.72, 0.45, 1.0) if k % 2 == 0 else Color(1, 0.65, 0.95), hero3)
				_fx.append({"node": star, "life": 0.6, "max": 0.6, "kind": "star_fly", "from": hero3, "dir": d, "r": r * 0.9, "s": 0.5})
			burst(hero3 + Vector3(0, 1.8, 0), Color(0.8, 0.65, 1.0), 8, 0.9)
		"pushup":
			_pushup_fx(radius)
		"stomp":
			for k in 12:
				var d := Vector3(cos(k * TAU / 12.0 + 0.2), 0, sin(k * TAU / 12.0 + 0.2))
				_rise(_leaning("rocks", hero3 + d * r * (0.85 if k % 2 else 0.6), d, 0.6), 0.6, 0.8 if k % 2 else 0.6, 0.05 if k % 2 else 0.0)
			_crack(hero3, r)
			burst(hero3 + Vector3(0, 0.3, 0), Color(0.6, 0.5, 0.4), 12, 1.3)
			shake(0.1, 0.18)


## 바깥(d)으로 기운 무더기
func _leaning(id: String, p: Vector3, d: Vector3, lean: float, tint := Color.WHITE, glow := 0.0) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = p
	add_child(pivot)
	SkillFx.put(pivot, id, Vector3.ZERO, tint, glow).basis = Kit.basis_along((Vector3.UP + d * lean).normalized())
	return pivot


## 바닥에 잠깐 남는 물 자국
func _puddle_mark(p: Vector3, r: float, col: Color, life: float) -> MeshInstance3D:
	var m := Kit.cylinder(self, 1.0, 1.0, 0.04, col, p + Vector3(0, 0.03, 0), 0.2, false)
	m.scale = Vector3(r, 1.0, r * 0.9)
	_fx.append({"node": m, "life": life, "max": life, "kind": "plain"})
	return m


## 근육 갑옷: 부딪힌 적 쪽으로 근육 방패가 불쑥 튀어나와 튕겨 내요 (2026-12-29, 전엔 아무것도 안 보였어요)
func on_guard(hits: Array, evo: bool) -> void:
	_cast(_face3, 0.0, 0.16, 0.0)
	var used: Array = []
	for h in hits:
		var d2: Vector2 = h - _hero_pos()
		var slot := int(round(d2.angle() / (TAU / 6.0))) % 6    # 같은 쪽에는 하나만
		if slot in used or used.size() >= 4:
			continue
		used.append(slot)
		var d := Vector3(d2.x, 0, d2.y).normalized()
		var sh := SkillFx.put(self, "shield", hero3, Color.WHITE, 0.45 if evo else 0.2)
		sh.rotation.y = atan2(d.x, d.z)
		_fx.append({"node": sh, "life": 0.34, "max": 0.34, "kind": "guard", "dir": d, "s": 1.05 if evo else 0.8})
		_hit_star(hero3 + d * 1.0 + Vector3(0, 0.6, 0), 0.5, Color(1, 0.8, 0.3), 0.22)


func _rise(node: Node3D, life: float, s: float, wait := 0.0, kind := "rise") -> void:
	node.scale = Vector3(s, 0.01, s)
	var f := {"node": node, "life": life, "max": life, "kind": kind, "s": s}
	if kind == "puff":
		node.scale = Vector3(s, 1.0, s)
	if wait > 0.0:
		f.wait = wait
		node.visible = false
	_fx.append(f)


## 밑동을 축으로 솟는 뾰족 가시 (끝이 dir 쪽)
func _spike_at(base_r: float, length: float, col: Color, pos: Vector3, dir: Vector3, glow := 0.0) -> Node3D:
	var pivot := Node3D.new()
	pivot.basis = Kit.basis_along(dir)
	pivot.position = pos
	add_child(pivot)
	var c := Kit.cylinder(pivot, 0.0, base_r, length, col, Vector3(0, length * 0.5, 0), glow)
	if glow > 0.0:
		c.material_override = Kit.mat(col, glow, 0.2)
	return pivot


func _hero_pos() -> Vector2:
	return Vector2(hero3.x, hero3.z) / K


## 개그: 엉덩이 뒤로 초록 방귀 뭉치 뿡!
## 캐릭터마다 다른 장난 방귀 (2026-11-29 사용자: "기본 방구들 케릭 특성에 맞게 이펙트 다르게")
## [뭉치 색 두 가지, 같이 튀는 것, 의성어]
const FART_STYLE := {
	"kid": [Color(1.0, 0.62, 0.8), Color(0.75, 0.9, 1.0), "bubble", ["뽀옹!", "뿡!", "뿌웅~"]],
	"runny": [Color(0.72, 0.52, 0.2), Color(0.85, 0.72, 0.3), "drip", ["뿌지직!", "부륵!", "철퍽 뿡!"]],
	"gassy": [Color(0.45, 0.72, 0.2), Color(0.62, 0.82, 0.25), "skull", ["뿌우우웅!!", "부와앙!", "푸쉬이익!"]],
	"icy": [Color(0.75, 0.92, 1.0), Color(0.95, 0.98, 1.0), "flake", ["뽀드득 뿡!", "쌩~ 뿡!", "후우웅~"]],
	"rock": [Color(0.6, 0.55, 0.5), Color(0.72, 0.62, 0.48), "pebble", ["쿠르릉 뿡!", "퉁!", "덜컹 뿡!"]],
	"prince": [Color(1.0, 0.82, 0.3), Color(0.55, 0.78, 0.3), "star", ["뿌앙~!", "왕방귀!", "뿡빠라밤!"]],
	"ddonggun": [Color(0.95, 0.5, 0.25), Color(0.78, 0.4, 0.22), "muscle", ["단백질 뿡!", "근육 뿡!", "으랏차! 뿡!"]],
	"ddongyeon": [Color(0.75, 0.55, 1.0), Color(1.0, 0.7, 0.95), "star", ["우주 뿡!", "슈웅 뿡!", "뿌우웅~"]],
}


func fart_color() -> Color:
	return FART_STYLE.get(_hero_id, FART_STYLE.prince)[0]


func fart_word() -> String:
	return (FART_STYLE.get(_hero_id, FART_STYLE.prince)[3] as Array).pick_random()


## 장난 방귀가 둘레로 퍼져요: 캐릭터마다 색과 같이 튀는 것이 달라요
func on_fart(radius: float) -> void:
	_cast(_face3, 0.2, -0.12, 0.2)
	var st: Array = FART_STYLE.get(_hero_id, FART_STYLE.prince)
	var r := radius * K
	var n := 14 if _hero_id == "gassy" else 10
	for k in n:
		var d := Vector3(cos(k * TAU / n), 0, sin(k * TAU / n))
		var c: Color = st[0] if k % 2 else st[1]
		var puff := _cloud_node(c, hero3)
		_fx.append({"node": puff, "life": 0.6, "max": 0.6, "kind": "puff_out", "dir": d, "r": r * 0.9, "s": 0.34 if _hero_id == "gassy" else 0.26})
	var p := hero3 + Vector3(0, 0.5, 0)
	for i in 10:
		var v := Vector3(randf_range(-1, 1), randf_range(0.6, 1.6), randf_range(-1, 1)).normalized() * randf_range(3.0, 6.5)
		var bit: MeshInstance3D
		match String(st[2]):
			"bubble":    # 꼬마: 비눗방울 같은 동글동글
				bit = Kit.sphere(self, randf_range(0.1, 0.18), [Color(1, 0.7, 0.9), Color(0.7, 0.9, 1), Color(1, 1, 0.75)][i % 3], p, Vector3.ONE, 0.8, false)
				v *= 0.5
			"drip":    # 설사: 누런 방울이 튀어요
				bit = Kit.sphere(self, 0.1, st[0], p, Vector3(1, 1.4, 1), 0.2, false)
				v.y *= 1.3
			"skull":    # 방귀: 진한 초록 독구름 덩어리
				bit = Kit.sphere(self, 0.2, Color(0.35, 0.55, 0.15), p, Vector3.ONE, 0.2, false)
				v *= 0.45
			"flake":    # 얼음: 눈송이 조각
				bit = Kit.box(self, Vector3(0.22, 0.03, 0.06), Color(0.9, 0.97, 1.0), p, 0.9, false)
				bit.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
			"pebble":    # 돌: 돌 부스러기
				var m := SphereMesh.new()
				m.radius = 0.1
				m.height = 0.16
				m.radial_segments = 5
				m.rings = 3
				bit = MeshInstance3D.new()
				bit.mesh = m
				bit.material_override = Kit.mat(Color(0.5, 0.47, 0.44))
				bit.position = p
				add_child(bit)
			"muscle":    # 똥건: 힘줄 때 터지는 주황 근육 덩어리와 땀방울
				if i % 3 == 0:
					bit = Kit.sphere(self, 0.07, Color(0.7, 0.9, 1.0), p, Vector3(0.8, 1.3, 0.8), 0.6, false)
				else:
					bit = Kit.sphere(self, 0.15, Color(0.9, 0.45, 0.22), p, Vector3(1.2, 0.9, 1.0), 0.15, false)
				v *= 0.7
			_:    # 왕자: 반짝 금가루
				bit = Kit.sphere(self, 0.08, Color(1, 0.88, 0.35), p, Vector3.ONE, 2.0, false)
		_debris.append({"node": bit, "v": v, "life": randf_range(0.4, 0.7)})
	if _hero_id == "gassy" or _hero_id == "rock" or _hero_id == "ddonggun":
		shake(0.06, 0.12)


## 진화한 무기가 쏠 때 전용 연출 (2026-11-29 사용자: 진화하면 임팩트도 진화에 맞게)
## 무기마다 색과 모양이 달라요. 금색 링이 퍼지고, 무기 색 조각이 흩날려요.
const EVO_COL := {
	"stink": Color(0.55, 1.0, 0.3), "mine": Color(0.45, 0.85, 0.3), "gasball": Color(0.6, 0.95, 0.4),
	"candy": Color(1, 0.5, 0.8), "rope": Color(1, 0.85, 0.3), "plane": Color(0.95, 0.95, 1.0),
	"flush": Color(0.4, 0.75, 1.0), "geyser": Color(0.95, 0.75, 0.25), "plunger": Color(1, 0.3, 0.3),
	"snowball": Color(0.9, 0.97, 1.0), "frost": Color(0.6, 0.9, 1.0), "icicle": Color(0.75, 0.95, 1.0),
	"boulder": Color(0.55, 0.45, 0.35), "quake": Color(0.75, 0.55, 0.3), "stomp": Color(0.7, 0.5, 0.3),
}


func evo_fire(pos2: Vector2, id: String) -> void:
	var col: Color = EVO_COL.get(id, Color(1.0, 0.85, 0.3))
	var p := to3(pos2, 0.5)
	# 스킬마다 똑같던 노란 고리는 빼고, 무기 색과 금색 별이 튀어요 (2026-12-29)
	_chips(p + Vector3(0, 0.3, 0), "star", col.lerp(Color(1, 0.85, 0.3), 0.5), 5, 1.0)
	# 진화 직후 잠깐은 바뀐 모습을 크게 보여 줘요 (글자 대신, 2026-12-01 주인님)
	if _evo_spot > 0.0 and id == _evo_id:
		_shock(p - Vector3(0, 0.4, 0), 3.2, col, 0.5)
		for k in 8:
			var a2 := TAU * k / 8.0
			var star := Kit.sphere(self, 0.13, col.lightened(0.4), p + Vector3(0, 0.6, 0), Vector3.ONE, 2.6, false)
			_debris.append({"node": star, "v": Vector3(cos(a2) * 2.2, 4.5, sin(a2) * 2.2), "life": 0.55})


## 스킬이 진화한 순간: 글자 없이 바뀐 스킬을 강조해요 (2026-12-01 주인님 "진화 글자는 별로, 변한 모습만 강조")
## 무기 색 충격파 두 겹 + 땅이 번쩍 + 반짝이가 솟고, 카메라가 살짝 다가가요. 1초 안에 끝나요.
const EVO_SPOT := 1.0
var _evo_spot := 0.0
var _evo_id := ""


## 합체 필살기 (2026-12-29): 무기 둘이 합쳐진 3D 조각들이 화면을 덮어요 (scripts/view3d/combo_fx.gd)
func combo_fire(info: Dictionary, radius: float) -> void:
	ComboFx.play(self, hero3 + Vector3(0, 0.1, 0), info, radius * K)
	var col: Color = info.col
	flash(col.lightened(0.3), 0.35)
	shake(0.3, 0.35)
	burst(hero3 + Vector3(0, 0.8, 0), col, 20, 1.5)
	hit_stop(0.09)


func evo_showcase(id: String) -> void:
	_evo_spot = EVO_SPOT
	_evo_id = id
	var col: Color = EVO_COL.get(id, Color(1.0, 0.85, 0.3))
	var p := hero3 + Vector3(0, 0.15, 0)
	# 충격파 두 겹: 무기 색 + 금빛, 조금 늦게 하나 더
	for i in 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.86
		tm.outer_radius = 1.0
		ring.mesh = tm
		ring.material_override = _fx_mat(col if i == 0 else Color(1, 0.88, 0.4), 3.0)
		ring.position = p
		add_child(ring)
		_fx.append({"node": ring, "life": 0.6, "max": 0.6, "kind": "ring_at", "r": 4.5 if i == 0 else 3.4, "wait": 0.12 * i})
	# 땅이 무기 색으로 번쩍 (납작한 원판, 캐릭터 발밑)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	disc.mesh = cm
	disc.material_override = _fx_mat(col.lightened(0.3), 2.5)
	disc.position = hero3 + Vector3(0, 0.04, 0)
	add_child(disc)
	_fx.append({"node": disc, "life": 0.45, "max": 0.45, "kind": "ring_at", "r": 2.6})
	# 반짝이가 캐릭터 둘레에서 위로 솟아요 (캐릭터를 가리지 않게 바깥쪽으로)
	for k in 14:
		var a := TAU * k / 14.0 + randf() * 0.2
		var st := Kit.sphere(self, 0.12 if k % 2 else 0.09, col.lightened(0.35) if k % 2 else Color(1, 0.95, 0.6), p + Vector3(cos(a), 0.2, sin(a)) * 0.9, Vector3.ONE, 2.6, false)
		_debris.append({"node": st, "v": Vector3(cos(a) * 3.0, randf_range(5.0, 7.0), sin(a) * 3.0), "life": randf_range(0.6, 0.85)})
	shake(0.08, 0.2)


func evo_slow() -> float:
	## 진화 순간 처음 0.45초만 시간이 느려져요 (게임 속도 0.35배 → 1배로 부드럽게)
	if _evo_spot <= 0.0:
		return 1.0
	var k := clampf((EVO_SPOT - _evo_spot) / 0.45, 0.0, 1.0)
	return lerpf(0.35, 1.0, k * k)


func fart_puff(life := 0.8) -> void:
	var back := -Vector3(sin(prince3d.rotation.y), 0, cos(prince3d.rotation.y))
	var st: Array = FART_STYLE.get(_hero_id, FART_STYLE.prince)
	var item := life > 0.8    # 아이템 방귀: 오래 남지만 캐릭터를 가리지 않게 뒤로·낮게·옅게 (2026-11-29 사용자 "방귀 때문에 캐릭터가 안 보여")
	for i in 3:
		var sz := 0.22 + i * 0.08
		var pc: Color = (st[0] as Color).lerp(st[1], i * 0.4)
		var dist := (0.95 + i * 0.4) if item else (0.5 + i * 0.3)
		var puff := Kit.sphere(self, 1.0, pc, hero3 + back * dist + Vector3(0, 0.15 if item else 0.3, 0), Vector3.ONE * sz, 0.0, true)
		puff.material_override = _fx_mat(pc, 0.18 if item else 0.3)    # 빛을 받는 뭉게 방귀
		_fx.append({"node": puff, "life": life, "max": life, "kind": "puff", "s": sz * (1.25 if item else 1.6)})


func on_kill(e: Dictionary) -> void:
	if _debris.size() < 70:
		# 무대 졸개 몸 색 꼬마 똥 조각 + 노란 반짝 조각 (덩치는 더 많이·크게)
		var look: Dictionary = ENEMY_LOOKS.get(String(ST.props), ENEMY_LOOKS.yard)
		var bi := 2 if String(e.kind) == "brute" else (1 if String(e.kind) == "runner" else 0)
		var big := 1.0 if bi == 2 else 0.7
		_chips(to3(e.pos, 0.4), "poop", Color(look.body[bi]), 5 if bi == 2 else 3, big)
		burst(to3(e.pos, 0.6), Color(look.top).lightened(0.2), 2, 0.5)


func _step_fx(delta: float) -> void:
	for f in _fx.duplicate():
		var node: Node3D = f.node
		if f.get("wait", 0.0) > 0.0:    # 차례를 기다려요 (돌가시가 앞으로 하나씩 솟게)
			f.wait -= delta
			node.visible = f.wait <= 0.0
			if node.visible and f.has("dust"):
				burst(node.position + Vector3(0, 0.3, 0), f.dust, 3, 0.8)
			continue
		f.life -= delta
		if f.life <= 0.0:
			node.queue_free()
			if f.has("streak"):
				(f.streak as Node).queue_free()
			_fx.erase(f)
			continue
		var k: float = 1.0 - f.life / f.max
		match f.kind:
			"swing":
				var dir: Vector2 = f.dir
				node.position = hero3 + Vector3(0, 0.45, 0)
				node.rotation.y = atan2(dir.x, dir.y) + lerpf(-0.75, 0.5, 1.0 - pow(1.0 - k, 3.0))    # 휙 베고 끝에서 스르르
				node.scale = Vector3.ONE * f.r * (0.75 + (1.0 - pow(1.0 - k, 3.0)) * 0.3)
				_fade(node, maxf(k - 0.35, 0.0) / 0.65)
				continue
			"rope2":
				node.position = hero3 + Vector3(0, 0.45, 0)
				node.rotation.y = k * TAU * 1.25
				node.rotation.z = sin(k * TAU) * 0.15
				node.scale = Vector3.ONE * minf(1.0, 0.4 + k * 3.0)
				continue
			"saber_swing":    # 광선검이 몸 앞쪽을 부채꼴로 휙 휘둘러요
				node.position = hero3 + Vector3(0, 0.9, 0)
				node.rotation.y = f.yaw + lerpf(-1.1, 1.1, k * (2.0 - k))
				_fade(node, maxf(k - 0.6, 0.0) / 0.4)
				continue
			"ufo_beam":    # UFO 광선 기둥이 점점 가늘어지며 사라져요
				node.scale = Vector3(1.0 - k * 0.5, 1.0, 1.0 - k * 0.5)
				_fade(node, maxf(k - 0.4, 0.0) / 0.6)
				for c in node.get_children():
					if c.has_meta("saucer"):
						c.position.y = 1.7 + sin(k * 30.0) * 0.04
						c.rotation.y += delta * 9.0
				continue
			"star_fly":    # 귀여운 별이 바닥 위로 포물선을 그리며 날아가요
				var ks: float = 1.0 - (1.0 - k) * (1.0 - k)
				node.position = (f.from as Vector3) + (f.dir as Vector3) * f.r * ks + Vector3(0, 0.5 + sin(ks * PI) * 0.9, 0)
				(node.get_child(0) as Node3D).rotate_object_local(Vector3.BACK, delta * 8.0)    # 별 얼굴이 보인 채로 돌아요 (눕혀 돌리면 하얀 막대처럼 보였어요)
				node.scale = Vector3.ONE * float(f.s) * (0.5 + sin(minf(k * 2.0, 1.0) * PI * 0.5) * 0.7)
				_fade(node, maxf(k - 0.55, 0.0) / 0.45)
				continue
			"spread":    # 확 퍼지고 끝에서 스르르. hero: 영웅을 따라다녀요
				var ks2: float = 1.0 - pow(1.0 - minf(k * float(f.get("quick", 1.0)), 1.0), 3.0)
				var rs2: float = float(f.r) * lerpf(float(f.from), 1.0, ks2)
				node.scale = Vector3(rs2, minf(rs2, 1.6), rs2)
				node.rotation.y += float(f.spin) * delta * (1.0 - k * 0.6)
				if f.get("hero", false):
					node.position = hero3 + Vector3(0, 0.1, 0)
				_fade(node, maxf(k - 0.45, 0.0) / 0.55)
				continue
			"gust":    # 바람이 길을 따라 쓸고 지나가요
				var kg: float = 1.0 - pow(1.0 - k, 2.0)
				node.position = (f.at as Vector3) + (f.dir as Vector3) * float(f.r) * 0.45 * kg
				node.scale = Vector3(1.0, 1.0 + 0.4 * sin(k * PI), 0.35 + 0.65 * kg) * Vector3(1.1, 1.1, float(f.r) * 0.75)
				_fade(node, maxf(k - 0.4, 0.0) / 0.6)
				continue
			"guard":    # 근육 방패가 툭 튀어나와 밀쳐 내요
				var kb: float = sin(minf(k * 2.2, 1.0) * PI * 0.5)
				node.position = hero3 + Vector3(0, 0.55, 0) + (f.dir as Vector3) * (0.45 + 0.4 * kb)
				node.scale = Vector3.ONE * float(f.s) * kb
				_fade(node, maxf(k - 0.5, 0.0) / 0.5)
				continue
			"hitstar":
				var kh: float = minf(k / 0.4, 1.0)
				kh = 1.0 - pow(1.0 - kh, 3.0)
				node.scale = Vector3.ONE * float(f.r) * (0.3 + 0.7 * kh) * (1.0 - 0.25 * maxf(k - 0.5, 0.0))
				node.rotation.y += delta * 1.5
				_fade(node, maxf(k - 0.35, 0.0) / 0.65)
				continue
			"ring":
				var r: float = f.r * (0.2 + (1.0 - pow(1.0 - k, 3.0)) * 0.9)    # 확 퍼지고 끝에서 부드럽게 멈춰요
				node.scale = Vector3(r, minf(r * 0.45, 1.3), r)    # 두툼한 입체 고리
				node.position = hero3 + Vector3(0, 0.1, 0)
			"boom":
				var r2: float = f.r * (0.3 + k * 0.8)
				node.scale = Vector3.ONE * r2
			"boom3d":
				var r4: float = f.r * (0.22 + sqrt(k) * 0.33)
				node.scale = Vector3(r4, r4 * (0.8 + k * 0.5), r4)
				node.position.y += delta * 0.8
				for c in node.get_children():
					if c is GeometryInstance3D:
						Kit.fade(c, maxf(k - 0.35, 0.0) / 0.65)
					elif c is OmniLight3D:
						(c as OmniLight3D).light_energy = 3.0 * (1.0 - k)
				continue
			"beam":
				# 확 굵어졌다가 가늘어지며 사라져요
				var grow: float = minf(k / 0.15, 1.0)
				var wv: float = f.w * grow * (1.0 - maxf(k - 0.4, 0.0) * 1.5)
				node.scale = Vector3(maxf(wv, 0.001), f.len, maxf(wv, 0.001) * 0.6)
				f.mat.albedo_color.a = f.a0 * (1.0 - maxf(k - 0.5, 0.0) * 2.0)
				continue
			"helix":    # 광선을 감고 앞으로 빙글빙글 나아가요
				var hw: float = f.w * (0.7 + 0.5 * k)
				node.basis = Basis(Vector3.UP, f.yaw) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, -k * 9.0) * Basis.from_scale(Vector3(hw, float(f.len) / 6.0, hw))
				_fade(node, maxf(k - 0.35, 0.0) / 0.65)
				continue
			"bolt":    # 번쩍 굵게 내리쳤다가 가늘어지며 사라져요
				var bw: float = 1.35 - 1.0 * k
				node.scale = Vector3(bw, 1.0, bw)
				_fade(node, maxf(k - 0.4, 0.0) / 0.6)
				continue
			"puff":
				node.scale = Vector3.ONE * f.s * (1.0 - k * 0.7)
			"godwave":    # 각성 시작 충격: 조각들이 범위 끝까지 퍼져요
				var ke: float = 1.0 - (1.0 - k) * (1.0 - k)
				for c in node.get_children():
					var cd: Vector3 = c.get_meta("dir")
					c.position = cd * float(f.R) * ke + Vector3(0, sin(ke * PI) * float(f.arc), 0)
					if float(f.spin) > 0.0:
						c.rotation += Vector3(0.6, 1.0, 0.5) * float(f.spin) * delta
					if float(f.grow) > 0.0:
						c.scale = Vector3.ONE * (1.0 + float(f.grow) * ke) * 1.8
				_fade_deep(node, maxf(k - 0.7, 0.0) / 0.3)
				continue
			"drift":    # 영웅 각성 조각: 중력·빙글·(구름은 커짐)
				f.vel = (f.vel as Vector3) + Vector3(0, -float(f.g) * delta, 0)
				node.position += (f.vel as Vector3) * delta
				node.rotation += Vector3(0.7, 1.0, 0.4) * float(f.spin) * delta
				node.scale = Vector3.ONE * float(f.s) * (1.0 + float(f.grow) * k) * (1.0 - maxf(k - 0.6, 0.0) * 2.0)
				continue
			"fog":
				node.position += (f.dir as Vector3) * delta * 4.0
				node.scale = Vector3.ONE * float(f.s) * (1.0 + k * 1.5)
			"ring_at":
				var r3: float = f.r * (0.3 + 1.0 - pow(1.0 - k, 3.0))
				node.scale = Vector3(r3, minf(r3 * 0.45, 1.3), r3)
			"thorn":
				node.position = hero3 + Vector3(0, 0.5, 0) + f.dir * f.r * k
				continue
			"fall":    # 하늘에서 점점 빨라지며 떨어져요
				node.position = (f.a as Vector3).lerp(f.b, k * k)
				node.rotation.y += delta * float(f.get("spin", 0.0))
				if f.has("streak"):
					var stk: Node3D = f.streak
					stk.position = node.position + ((f.a as Vector3) - (f.b as Vector3)).normalized() * float(f.ts) * 0.6    # 물건을 덮지 않게 바로 뒤에서 시작
					var tl: float = minf(((f.b as Vector3) - (f.a as Vector3)).length() * k * k, float(f.ts) * 5.5)
					stk.basis = (f.face as Basis) * Basis.from_scale(Vector3(f.ts * 1.5, f.ts * 1.5, maxf(tl, 0.01)))
				continue
			"mark":    # 떨어질 곳 바닥 표시: 점점 커지며 깜빡
				var rm: float = f.r * (0.35 + k * 0.65)
				node.scale = Vector3(rm, 0.5, rm)
				Kit.fade(node, 0.25 + 0.3 * absf(sin(k * 18.0)))
				continue
			"rise":    # 땅에서 쑥 솟았다가 들어가요
				var up: float = minf(k / 0.18, 1.0)
				up = up * (2.0 - up)    # 쑥 솟아요
				var down: float = clampf((k - 0.65) / 0.35, 0.0, 1.0)
				var hs: float = maxf(up * (1.0 - down), 0.01)
				node.scale = Vector3(f.s * (1.0 - down * 0.3), f.s * hs, f.s * (1.0 - down * 0.3))
				continue
			"column":    # 설사 간헐천: 위로 콸 솟았다가 내려앉아요
				var hc: float = sin(minf(k, 1.0) * PI)
				node.scale = Vector3(f.s * (0.7 + hc * 0.3), maxf(f.h * hc, 0.01), f.s * (0.7 + hc * 0.3))
				continue
			"whirl":    # 변기 소용돌이: 빙글빙글 돌며 오므라들어요
				node.rotation.y -= delta * 11.0
				var rw: float = f.r * (1.0 - k * 0.55)
				node.scale = Vector3(rw, 1.0, rw)
				_fade(node, maxf(k - 0.6, 0.0) / 0.4)
				continue
			"rope":    # 줄넘기 줄이 둘레를 휙휙 돌아요
				node.position = hero3 + Vector3(0, 0.3, 0)
				node.rotation.y = f.yaw + k * TAU * 1.5
				node.rotation.x = sin(k * TAU * 1.5) * 0.35
				var rs: float = f.r * (0.85 + k * 0.15)
				node.scale = Vector3(rs, 1.0, rs)
				for c in node.get_children():
					if c is GeometryInstance3D:
						Kit.fade(c, maxf(k - 0.7, 0.0) / 0.3)
				continue
			"puff_at":
				var ka: float = 1.0 - (1.0 - k) * (1.0 - k)
				node.position = (f.from as Vector3) + Vector3(0, 0.3 + ka * 0.3, 0) + f.dir * f.r * ka
				node.scale = Vector3.ONE * f.s * (0.6 + ka)
				_fade(node, maxf(k - 0.45, 0.0) / 0.55)
				continue
			"puff_out":    # 방귀 뭉치가 둘레로 확 퍼져요
				var ko: float = 1.0 - (1.0 - k) * (1.0 - k)
				node.position = hero3 + Vector3(0, 0.35 + ko * 0.25, 0) + f.dir * f.r * ko
				node.scale = Vector3.ONE * f.s * 0.6 * (0.6 + ko * 0.9)    # 0.6배: 캐릭터·적 가림 줄이기 (오빠 "스킬 쓸 때 안 보여")
				_fade(node, clampf(0.3 + maxf(k - 0.15, 0.0) / 0.85 * 0.7, 0.3, 1.0))
				continue
		var gi := node as GeometryInstance3D
		if gi:
			Kit.fade(gi, k)


# ------------------------------------------------------------------ 매 프레임

## 캐릭터 초월 ★3: 몸에 금빛 3D 오라 (2026-12-13). 빛 구슬 하나 + 도는 고리 둘 + 위로 오르는 별빛
var hero_star := 0


## 펫 (2026-12-19): 영웅 옆 뒤쪽을 따라다니며 통통 뛰어요. 날개 있는 펫은 날개를 퍼덕여요
var pet3d: Node3D
var _pet_pos := Vector3.ZERO


func set_pet(id: String) -> void:
	if pet3d:
		pet3d.queue_free()
		pet3d = null
	if id == "":
		return
	pet3d = PetModels.make(id)
	pet3d.scale = Vector3.ONE * 0.5
	pet3d.position = hero3 + Vector3(1.0, 0, 0.6)
	_pet_pos = pet3d.position
	add_child(pet3d)


func _pet_follow(delta: float) -> void:
	if pet3d == null:
		return
	var want := hero3 + Vector3(1.0, 0, 0.8)
	_pet_pos = _pet_pos.lerp(want, clampf(delta * 5.0, 0.0, 1.0))
	if _pet_pos.distance_to(hero3) > 7.0:    # 너무 멀어지면 바로 옆으로
		_pet_pos = want
	var hop := absf(sin(_t * 6.0)) * 0.18
	pet3d.position = _pet_pos + Vector3(0, hop, 0)
	var d := hero3 - _pet_pos
	if d.length() > 0.05:
		pet3d.rotation.y = lerp_angle(pet3d.rotation.y, atan2(d.x, d.z), clampf(delta * 8.0, 0.0, 1.0))
	var flap := sin(_t * 22.0) * 0.5
	for w in pet3d.get_meta("wings", []):
		if is_instance_valid(w):
			(w as Node3D).rotation.z = flap * (1.0 if (w as Node3D).position.x >= 0.0 else -1.0)


func set_hero_star(n: int) -> void:
	hero_star = n
	_add_star_aura()


func _add_star_aura() -> void:
	if prince3d == null or hero_star < 3:
		return
	var old := prince3d.get_node_or_null("StarAura")
	if old:
		old.free()
	var aura := Node3D.new()
	aura.name = "StarAura"
	prince3d.add_child(aura)
	var gold := Color(1.0, 0.8, 0.25)
	var orb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	orb.mesh = sph
	orb.position = Vector3(0, 1.0, 0)
	orb.scale = Vector3(1.15, 1.45, 1.15)
	orb.material_override = Kit.mat(Color(gold, 0.16), 1.2, 0.5, true, false)
	aura.add_child(orb)
	for k in 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.95 + k * 0.12
		tm.outer_radius = 1.03 + k * 0.12
		ring.mesh = tm
		ring.position = Vector3(0, 0.25 + k * 0.9, 0)
		ring.material_override = Kit.mat(gold.lightened(0.2), 1.8, 0.5, true, false)
		aura.add_child(ring)
		var tw := ring.create_tween().set_loops()
		tw.tween_property(ring, "position:y", 0.25 + (1 - k) * 0.9 + 0.5, 1.6 + k * 0.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(ring, "position:y", 0.25 + k * 0.9, 1.6 + k * 0.4).set_trans(Tween.TRANS_SINE)
	for k in 5:
		var star := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radial_segments = 4
		sm.rings = 2
		star.mesh = sm
		star.scale = Vector3.ONE * 0.09
		star.material_override = Kit.mat(Color(1, 0.95, 0.6), 2.2, 0.5, true, false)
		var ang := TAU * k / 5.0
		star.position = Vector3(cos(ang) * 0.8, 0.2, sin(ang) * 0.8)
		aura.add_child(star)
		var tw2 := star.create_tween().set_loops()
		tw2.tween_property(star, "position:y", 2.0, 1.4 + k * 0.15).from(0.2)


## 영웅 위치 표시: 스킬 이펙트가 겹쳐도 항상 위에 그려지는 발밑 고리와 머리 위 3D 화살표 (2026-12-13 오빠 "스킬때문에 영웅이안보인다")
var _hero_mark: Node3D
var _hero_arrow: Node3D


func _mark_mat(col: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.render_priority = 100
	return m


func _build_hero_mark() -> void:
	_hero_mark = Node3D.new()
	add_child(_hero_mark)
	# 발밑 고리: 하얀 테두리 + 노란 안쪽 고리 (납작한 3D 도넛)
	for spec in [[0.95, 0.035, Color(1, 1, 1), 0.6], [0.88, 0.045, Color(1.0, 0.85, 0.2), 0.55]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.outer_radius = spec[0]
		tm.inner_radius = spec[0] - spec[1] * 2.0
		tm.rings = 32
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = _mark_mat(spec[2], spec[3])
		# 고리는 캐릭터 뒤로: 몸이 고리를 가려서 캐릭터가 또렷하게 보여요 (2026-12-14 오빠 "케릭에 겹쳐보이자나")
		ring.material_override.no_depth_test = false
		ring.material_override.render_priority = 0
		ring.scale = Vector3(1, 0.25, 1)
		ring.position = Vector3(0, 0.08, 0)
		_hero_mark.add_child(ring)
	# 머리 위 화살표: 아래를 가리키는 노란 원뿔 + 하얀 테두리 (둥실둥실)
	_hero_arrow = Node3D.new()
	_hero_mark.add_child(_hero_arrow)
	for spec in [[0.15, Color(1, 1, 1), 0.95, 1.0], [0.115, Color(1.0, 0.8, 0.15), 1.0, 0.0]]:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = spec[0]
		cm.bottom_radius = 0.0
		cm.height = spec[0] * 1.9
		cm.radial_segments = 12
		cone.mesh = cm
		cone.material_override = _mark_mat(spec[1], spec[2])
		cone.material_override.render_priority = 101 + int(1.0 - spec[3])
		cone.position = Vector3(0, 0.0, 0)
		_hero_arrow.add_child(cone)


func _update_hero_mark() -> void:
	if _hero_mark == null:
		return
	_hero_mark.position = hero3
	var s: float = prince3d.scale.x / 0.62
	_hero_mark.scale = Vector3.ONE * s
	var pulse := 1.0 + 0.06 * sin(_t * 6.0)
	_hero_mark.get_child(0).scale = Vector3(pulse, 0.25, pulse)
	_hero_arrow.position = Vector3(0, 2.3 + 0.1 * sin(_t * 5.0), 0)


## 고른 캐릭터 모습으로 바꿔요
func _swap_hero(id: String) -> void:
	var old := prince3d
	prince3d = HeroModels.make(id)
	prince3d.set_meta("hero", id)
	prince3d.scale = Vector3.ONE * 0.62
	add_child(prince3d)
	prince3d.position = old.position
	old.queue_free()
	_add_star_aura()
	_hook_gag()


## 캐릭터 몸짓(대기·맞을 때·각성)의 말풍선과 소리를 화면에 보여 줘요
var _gag: Node3D
var _last_hero_w := Vector2.INF
var _hero_w := Vector2.ZERO
var _gag_sfx := {}


func _hook_gag() -> void:
	_gag = HeroModels.gag_of(prince3d)
	if _gag == null:
		return
	_gag.speak_3d = false
	_gag.said.connect(_on_gag_said)
	_gag.sfx.connect(_on_gag_sfx)
	_gag.stomp.connect(func() -> void: shake(0.02, 0.06))
	_gag.fog.connect(on_fart_fog)


func _comic_avoid() -> Rect2:
	var c := screen_of(_hero_w) - view_offset
	return Rect2(c - Vector2(62, 105), Vector2(124, 150))


func _on_gag_said(word: String, col: Color, big: bool) -> void:
	comic(screen_of(_hero_w) + Vector2(randf_range(-30, 30), -95.0 if big else -80.0), word, col, 0.75 if big else 0.45)


func _on_gag_sfx(n: String, pitch: float, db: float) -> void:
	# 같은 소리가 겹치지 않게, 배경에 묻히지 않을 만큼만 작게
	var now := Time.get_ticks_msec()
	if now - int(_gag_sfx.get(n, -100000)) < 150:
		return
	_gag_sfx[n] = now
	Sound.play(n, pitch, db - 2.0)


func gag_hurt() -> void:
	if _gag:
		_gag.hurt()


func gag_lose() -> void:
	if _gag:
		_gag.lose()


func gag_cheer() -> void:
	if _gag:
		_gag.cheer()


func gag_surprise() -> void:
	if _gag:
		_gag.surprise()


## 옷 상자가 떨어졌어요: 높은 등급일수록 요란하게 터지고 영웅이 깜짝 놀라요 (연출만, 얻는 것은 그대로)
func on_outfit_drop(pos: Vector2, grade: int) -> void:
	var cols := [Color(0.8, 0.8, 0.85), Color(0.45, 0.9, 0.5), Color(0.4, 0.65, 1.0), Color(0.78, 0.5, 1.0), Color(1.0, 0.8, 0.2)]
	var col: Color = cols[clampi(grade, 0, 4)]
	burst(to3(pos, 0.8), col, 14 + grade * 6, 1.3 + grade * 0.35)
	Sound.play("power", 1.0 + grade * 0.08, -3.0)
	if grade >= 3:
		comic(screen_of(pos) + Vector2(0, -40), "펑! 상자가 터졌다!" if grade == 4 else "뿅! 상자가 열려요", col.lightened(0.2), 0.8 if grade == 4 else 0.6)
		shake(0.02 + 0.01 * (grade - 3), 0.15)
		flash(col, 0.18 if grade == 4 else 0.1)
		if Gags.on():
			gag_surprise()
	if grade == 4:
		for i in 3:    # 황금 반짝이가 세 번에 나눠 터져요
			get_tree().create_timer(0.15 * (i + 1)).timeout.connect(func() -> void: burst(to3(pos, 1.2 + i * 0.4), Color(1.0, 0.9, 0.4), 10, 1.4))


func gag_awaken() -> void:
	if _gag:
		_gag.awaken()


## 방귀 똥 각성: 참았던 방귀가 펑! 화면이 초록 안개로 흔들려요
func on_fart_fog() -> void:
	flash(Color(0.45, 0.85, 0.25), 0.6)
	shake(0.3, 0.45)
	Sound.play("fart", 0.5, 0.0)
	for i in 14:
		var a := TAU * i / 14.0
		var sz := randf_range(0.5, 0.8)
		var pc := Color(0.5, 0.8, 0.28).lerp(Color(0.65, 0.7, 0.3), randf() * 0.4)
		var puff := Kit.sphere(self, 1.0, pc, hero3 + Vector3(cos(a), 0.4, sin(a)) * 0.8, Vector3.ONE * sz, 0.0, true)
		puff.material_override = _fx_mat(pc, 0.4)
		_fx.append({"node": puff, "life": 1.2, "max": 1.2, "kind": "fog", "dir": Vector3(cos(a), 0.15, sin(a)), "s": sz})
	comic(screen_of(_hero_w) + Vector2(0, -110), "푸와아앙!!", Color(0.7, 1.0, 0.4), 1.0)


## 적들이 코를 쥐고 도망가요
# ------------------------------------------------------------------ 코믹 부적 연출 (2026-12-06)
## 3D 모양으로 보여 줘요 (글자 대신): 휴지 롤, 황금 후광, 비데 물줄기, 향기 보호막
var _charm_bubble: Node3D = null
var _charm_halo: Node3D = null


## 만든 연출 덩어리를 secs 동안 커지며 흐려지다 지워요
func _charm_vanish(node: Node3D, secs: float, grow := 1.0) -> void:
	var tw := node.create_tween().set_parallel(true)
	if grow != 1.0:
		tw.tween_property(node, "scale", node.scale * grow, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(node):
			_fade_deep(node, v), 0.0, 1.0, secs)
	tw.chain().tween_callback(node.queue_free)


func _fade_deep(node: Node, t: float) -> void:
	if node is GeometryInstance3D:
		Kit.fade(node, t)
	for c in node.get_children():
		_fade_deep(c, t)


func _charm_ring(pos: Vector3, col: Color, r: float, secs: float, thick := 0.3) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.0 - thick
	tm.outer_radius = 1.0
	ring.mesh = tm
	ring.material_override = _fx_mat(col, 3.0)
	ring.position = pos
	ring.scale = Vector3(0.2, 0.2, 0.2)
	add_child(ring)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(r, minf(r * 0.4, 1.2), r), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(Kit.fade_t.bind(ring), 0.0, 1.0, secs)
	tw.chain().tween_callback(ring.queue_free)


## 휴지 한 칸: 휴지 롤이 폭 솟으며 하얀 휴지가 둘레로 펼쳐지고 적이 밀려나요
func on_charm_tissue(radius: float) -> void:
	var roll := Node3D.new()
	roll.position = hero3 + Vector3(0, 0.9, 0)
	add_child(roll)
	var paper := Color(0.97, 0.97, 1.0)
	Kit.cylinder(roll, 0.55, 0.55, 0.7, paper, Vector3.ZERO, 0.6)
	Kit.cylinder(roll, 0.2, 0.2, 0.74, Color(0.82, 0.68, 0.5), Vector3.ZERO, 0.1)    # 속 종이심
	Kit.cylinder(roll, 0.575, 0.575, 0.06, Color(0.9, 0.9, 0.95), Vector3(0, 0.2, 0), 0.4)    # 휴지 결
	var tw := roll.create_tween().set_parallel(true)
	tw.tween_property(roll, "position:y", hero3.y + 2.4, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(roll, "rotation:y", TAU * 1.5, 0.9)
	tw.chain().tween_callback(roll.queue_free)
	for i in 14:    # 펼쳐지는 휴지 띠
		var a := TAU * i / 14.0 + randf() * 0.2
		var strip := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.02, 1.1)
		strip.mesh = bm
		strip.material_override = _fx_mat(paper, 1.2)
		strip.position = hero3 + Vector3(0, 0.5, 0)
		strip.rotation.y = a
		add_child(strip)
		var tgt := hero3 + Vector3(cos(a), 0, sin(a)).rotated(Vector3.UP, 0.0) * radius * K * randf_range(0.6, 1.0) + Vector3(0, 0.3, 0)
		strip.rotation.y = atan2(cos(a), sin(a)) + 0.0
		var st := strip.create_tween().set_parallel(true)
		st.tween_property(strip, "position", tgt, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		st.tween_property(strip, "rotation:z", randf_range(-3.0, 3.0), 0.6)
		st.tween_method(Kit.fade_t.bind(strip), 0.0, 1.0, 0.9).set_delay(0.3)
		st.chain().tween_callback(strip.queue_free)
	_charm_ring(hero3 + Vector3(0, 0.15, 0), Color(1, 1, 1), radius * K, 0.55)
	burst(hero3 + Vector3(0, 0.7, 0), Color(1, 1, 1), 26, 1.7)
	flash(Color(1, 1, 1), 0.45)
	shake(0.3, 0.35)


## 쾌변 신호: 거대한 황금 후광이 하늘로 솟으며 퍼져요. 켜져 있는 동안은 머리 위 황금 고리가 돌아요
func on_charm_signal() -> void:
	var gold := Color(1.0, 0.85, 0.3)
	var pillar := Node3D.new()
	pillar.position = hero3
	add_child(pillar)
	var col := Kit.cylinder(pillar, 0.35, 0.7, 7.0, gold, Vector3(0, 3.5, 0), 2.5, false)
	col.material_override = _fx_mat(gold, 2.5)
	Kit.light(pillar, Vector3(0, 1.5, 0), gold, 4.0, 9.0)
	_charm_vanish(pillar, 0.9, 1.3)
	for k in 3:
		_charm_ring(hero3 + Vector3(0, 0.1 + k * 0.4, 0), gold.lightened(k * 0.15), 5.0 - k * 1.2, 0.7 + k * 0.15, 0.12)
	burst(hero3 + Vector3(0, 1.0, 0), gold, 40, 2.2)
	flash(Color(1, 0.9, 0.4), 0.55)
	shake(0.4, 0.5)


## 비데 물줄기: 앞으로 쭉 뻗는 푸른 물줄기와 튀는 물방울
func on_charm_bidet(dir: Vector2, length: float) -> void:
	var d := Vector3(dir.x, 0, dir.y).normalized()
	var blue := Color(0.4, 0.78, 1.0)
	var jet := Node3D.new()
	jet.position = hero3 + Vector3(0, 0.7, 0) + d * 0.5
	jet.rotation.y = atan2(d.x, d.z)
	add_child(jet)
	var len3 := length * K
	var body := MeshInstance3D.new()    # 길쭉한 물기둥 (끝으로 갈수록 굵게)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 0.2
	cm.height = len3
	body.mesh = cm
	body.material_override = _fx_mat(blue, 1.6)
	body.rotation.x = PI / 2.0
	body.position = Vector3(0, 0, len3 / 2.0)
	jet.add_child(body)
	var core := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 0.35
	cm2.bottom_radius = 0.1
	cm2.height = len3
	core.mesh = cm2
	core.material_override = _fx_mat(Color(0.9, 0.97, 1.0), 2.5)
	core.rotation.x = PI / 2.0
	core.position = body.position
	jet.add_child(core)
	jet.scale = Vector3(0.3, 0.3, 0.1)
	var tw := jet.create_tween()
	tw.tween_property(jet, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(jet):
			_fade_deep(jet, v), 0.0, 1.0, 0.35)
	tw.tween_callback(jet.queue_free)
	for i in 10:    # 튀는 물방울
		var drop := Kit.sphere(self, 0.16, Color(0.8, 0.95, 1.0), hero3 + Vector3(0, 0.7, 0) + d * 0.6, Vector3.ONE, 1.5, false)
		drop.material_override = _fx_mat(Color(0.8, 0.95, 1.0), 2.0)
		var to := hero3 + d * len3 * randf_range(0.5, 1.05) + d.cross(Vector3.UP) * randf_range(-1.0, 1.0) + Vector3(0, randf_range(0.2, 1.4), 0)
		var dt := drop.create_tween().set_parallel(true)
		dt.tween_property(drop, "position", to, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(i * 0.02)
		dt.tween_method(Kit.fade_t.bind(drop), 0.0, 1.0, 0.3).set_delay(0.25 + i * 0.02)
		dt.chain().tween_callback(drop.queue_free)
	burst(hero3 + d * len3 * 0.85 + Vector3(0, 0.5, 0), blue, 14, 1.3)


## 보호막이 막아 줬어요: 투명한 방울이 톡 터져요
func on_charm_pop() -> void:
	var mint := Color(0.55, 1.0, 0.8)
	_charm_ring(hero3 + Vector3(0, 0.6, 0), mint, 2.6, 0.4, 0.2)
	burst(hero3 + Vector3(0, 0.8, 0), mint, 20, 1.4)
	shake(0.15, 0.2)


## 방향제 보호막(향기 방울)과 쾌변 후광(머리 위 황금 고리)을 따라다니게 해요. sync()에서 매 프레임 불러요
func _charm_follow(rules) -> void:
	if rules.charm_shield:
		if _charm_bubble == null or not is_instance_valid(_charm_bubble):
			_charm_bubble = Node3D.new()
			add_child(_charm_bubble)
			var mint := Color(0.6, 1.0, 0.8)
			var sh := Kit.sphere(_charm_bubble, 0.95, mint, Vector3(0, 0.55, 0), Vector3.ONE, 0.8, false)
			var bm := StandardMaterial3D.new()    # 속이 비치는 향기 방울
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.albedo_color = Color(mint.r, mint.g, mint.b, 0.26)
			bm.emission_enabled = true
			bm.emission = mint
			bm.emission_energy_multiplier = 0.5
			bm.cull_mode = BaseMaterial3D.CULL_DISABLED
			sh.material_override = bm
			for i in 5:    # 방울 속 반짝이 (향기)
				var a := TAU * i / 5.0
				var sp := Kit.sphere(_charm_bubble, 0.1, Color(1, 1, 1), Vector3(cos(a) * 0.6, 0.4 + (i % 2) * 0.4, sin(a) * 0.6), Vector3.ONE, 2.0, false)
				sp.material_override = _fx_mat(Color(1, 1, 1), 2.5)
		_charm_bubble.position = hero3
		_charm_bubble.rotation.y += 0.03
		var pulse := 1.0 + sin(_t * 4.0) * 0.04
		_charm_bubble.scale = Vector3.ONE * pulse
	elif _charm_bubble != null:
		if is_instance_valid(_charm_bubble):
			_charm_bubble.queue_free()
		_charm_bubble = null
	if rules.charm_buff > 0.0:
		if _charm_halo == null or not is_instance_valid(_charm_halo):
			_charm_halo = Node3D.new()
			add_child(_charm_halo)
			var gold := Color(1.0, 0.85, 0.3)
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.62
			tm.outer_radius = 0.82
			ring.mesh = tm
			ring.material_override = _fx_mat(gold, 3.0)
			_charm_halo.add_child(ring)
			Kit.light(_charm_halo, Vector3(0, -0.4, 0), gold, 2.0, 5.0)
		_charm_halo.position = hero3 + Vector3(0, 2.0, 0)
		_charm_halo.rotation.y += 0.05
		_charm_halo.rotation.x = sin(_t * 3.0) * 0.12
		_charm_halo.scale = Vector3.ONE * (1.0 if rules.charm_buff > 2.0 else 0.6 + 0.4 * (0.5 + 0.5 * sin(_t * 24.0)))    # 끝나기 전 깜빡
	elif _charm_halo != null:
		if is_instance_valid(_charm_halo):
			_charm_halo.queue_free()
		_charm_halo = null


func on_flee(rules) -> void:
	var n := 0
	for e in rules.enemies:
		if n >= 4:
			break
		if e.boss or (e.pos - rules.hero).length() > 500.0:
			continue
		comic(screen_of(e.pos) + Vector2(0, -40), ["코 막아!", "으악 냄새!", "도망가!", "웩!"][n % 4], Color(0.75, 1.0, 0.5), 0.45)
		n += 1


func sync(rules, delta: float) -> void:
	_t += delta
	if PowerSaver.low_fx() and _fx.size() > 50:    # 효과 줄이기: 오래된 효과부터 치워서 적이 많을 때도 가벼워요
		for _i in _fx.size() - 50:
			var old_fx: Dictionary = _fx.pop_front()
			if is_instance_valid(old_fx.get("node")):
				(old_fx.node as Node).queue_free()
			if is_instance_valid(old_fx.get("streak")):
				(old_fx.streak as Node).queue_free()
	_evo_spot = maxf(_evo_spot - delta, 0.0)
	if prince3d.get_meta("hero", "prince") != rules.hero_id:
		_swap_hero(rules.hero_id)
	if _hero_id != rules.hero_id:
		set_hero_fx(rules.hero_id)
	HeroModels.apply_gear(prince3d, {"armor": int(rules.passives.get("armor", 0)), "cape": int(rules.passives.get("cape", 0)),
		"crown": int(rules.passives.get("crown", 0)) if rules.hero_id == "prince" else 0, "thorns": int(rules.weapons.get("thorns", 0)), "equip": rules.equip_ids})
	hero3 = to3(rules.hero)
	prince3d.position = hero3
	_update_hero_mark()
	_pet_follow(delta)
	_charm_follow(rules)
	_hero_w = rules.hero
	if _gag == null:
		_hook_gag()
	if _gag:
		_gag.moving = _last_hero_w != Vector2.INF and rules.hero.distance_to(_last_hero_w) > 20.0 * delta
	_last_hero_w = rules.hero
	var f: Vector2 = rules.facing
	if f.length() > 0.01:
		_face3 = Vector3(f.x, 0, f.y).normalized()
	_yaw = lerp_angle(_yaw, atan2(f.x, f.y), 1.0 - exp(-delta * 14.0))
	_step_cast(delta)
	prince3d.rotation = Vector3(0, _yaw, 0)
	prince3d.position += _cast_dir * _cast_p.z
	if prince3d.has_method("set_act"):
		prince3d.set_act("")
	if _act != "":
		_act_t += delta
		var au := _act_t / _act_dur
		if au >= 1.0:
			_act = ""
		else:
			var pz := _act_curve(_act, au)
			prince3d.position += _act_dir * (float(pz.f) * (_act_reach if _act_reach > 0.0 else 0.7)) + Vector3(0, float(pz.y), 0)
			if _act == "giant":    # 가던 쪽이 아니라 들이받는 쪽을 봐요
				prince3d.rotation.y = lerp_angle(_yaw, atan2(_act_dir.x, _act_dir.z), clampf(minf(au / 0.12, (1.0 - au) / 0.25), 0.0, 1.0))
			prince3d.rotation.x = float(pz.pitch)
			prince3d.rotation.z = float(pz.roll)
			prince3d.rotation.y += float(pz.yaw)
			if prince3d.has_method("set_act"):
				prince3d.set_act(_act, au)
	if _swing_left > 0.0:
		_swing_left -= delta
		if _swing_left <= 0.0:
			prince3d.pose = Prince3D.Pose.IDLE
	# 방귀 로켓을 타는 동안(invuln 유지)에는 깜빡이지 않아요 (2026-11-29 사용자: "미사일 먹으면 캐릭터가 사라짐")
	prince3d.blink = 0.0 if rules.rocket > 0.0 or _act == "giant" else rules.invuln
	if rules.hero_id == "ddonggun":
		prince3d.endure = rules.endure
	prince3d.god = rules.god_left > 0.0
	_god_on = rules.god_left > 0.0
	_god_fx_cd = maxf(_god_fx_cd - delta, 0.0)
	# 꼬마 똥 각성: 왕똥으로 크게 변신 / 돌 똥 각성: 조금 커져요
	var god_big := 1.0
	if rules.god_left > 0.0:
		god_big = 2.0 if rules.hero_id == "kid" else (1.35 if rules.hero_id == "rock" else 1.0)
	_size = lerpf(_size, 0.62 * god_big, 1.0 - exp(-delta * 6.0))
	# 몸이 옆으로 커 보이지 않게 가로는 조금만, 위아래로 늘었다 눌려요 (2026-12-04 주인님)
	prince3d.scale = Vector3(_size * (1.0 - _cast_p.y * 0.25), _size * (1.0 + _cast_p.y), _size * (1.0 - _cast_p.y * 0.25))
	if absf(_cast_p.x) > 0.001:    # 바라보는 쪽이 아니라 스킬이 나가는 쪽으로 기울어요
		prince3d.basis = Basis(Vector3(_cast_dir.z, 0, -_cast_dir.x), _cast_p.x) * prince3d.basis
	if rules.hp <= 0.0:
		prince3d.pose = Prince3D.Pose.HURT
	storm_stage = rules.storm_stage
	_place_camera()
	_sync_enemies(rules)
	_aim_cleanup()
	_sync_eshots(rules)
	# 구슬
	var gm: MultiMesh = _gems.multimesh
	var gn := mini(rules.gems.size(), gm.instance_count)
	for i in gn:
		var g: Dictionary = rules.gems[i]
		var big: bool = g.value >= 5
		var r := 0.26 if big else 0.18
		_put(gm, i, Basis(Vector3.UP, _t * 3.0 + i) * Basis.from_scale(Vector3(r, r * 1.6, r)), to3(g.pos, 0.2 + sin(_t * 4.0 + i) * 0.04), Color(0.85, 0.55, 1.0) if big else Color(0.4, 1.0, 0.6))
	gm.visible_instance_count = gn
	# 사슬 철퇴
	var balls: Array = rules.chain_balls()
	for i in _balls.size():
		_balls[i].visible = i < balls.size()
		if i < balls.size():
			_balls[i].position = to3(balls[i], 0.5)
			_balls[i].rotation.y = _t * 6.0
	# 똥파리
	for i in _flies.size():
		_flies[i].visible = i < rules.flies.size()
		if i < rules.flies.size():
			_flies[i].position = to3(rules.flies[i].pos, 0.7 + sin(_t * 20.0 + i) * 0.05)
			if _hero_id == "ddongyeon":
				(_flies[i].get_child(-1).get_child(0) as Node3D).rotate_object_local(Vector3.BACK, delta * 5.0)    # 별 얼굴이 보인 채로 빙글
	# 부메랑과 얼음 조각
	var sm: MultiMesh = _shots.multimesh
	var sn := mini(rules.shots.size(), sm.instance_count)
	var rkm: MultiMesh = _rocks.multimesh
	var rk := 0
	var look_n := {}
	# 날아가는 스킬 뒤로 빛나는 꼬리 (스킬처럼 보이게, 2026-11-29 사용자)
	_shot_trail += delta
	var tail_now := _shot_trail > (0.045 if _god_on else 0.07)
	var esm: MultiMesh = _evo_shell.multimesh
	var en := 0
	if tail_now:
		_shot_trail = 0.0
	var stm: MultiMesh = _streaks.multimesh
	var stn := 0
	var fired := Vector2.ZERO
	for i in sn:
		if tail_now and _god_on and _fx.size() < 80:    # 각성: 꼬리에 영웅 조각이 흩날려요
			_god_bit(to3(rules.shots[i].pos, 0.55) + Vector3(randf_range(-0.2, 0.2), 0.1, randf_range(-0.2, 0.2)))
		var sh: Dictionary = rules.shots[i]
		if _god_on and not sh.has("god_seen"):
			sh["god_seen"] = true
			_god_muzzle(sh.vel)
		var look: String = sh.get("look", "")
		if not sh.has("view_age"):
			sh["view_age"] = 0.0
			fired += (sh.vel as Vector2).normalized()
		sh["view_age"] = float(sh.view_age) + delta
		# 손에서 톡 튀어나오듯 0.12초 동안 커져요 (갑자기 제 크기로 나타나지 않게)
		var born := clampf(float(sh.view_age) / 0.12, 0.0, 1.0)
		born = 0.35 + 0.65 * (1.0 - (1.0 - born) * (1.0 - born))
		var r: float = sh.r * K * born
		if sh.kind != "boomerang" and sh.kind != "boulder" and look != "tornado" and look != "balloon" and stn < stm.instance_count:
			var sv: Vector2 = sh.vel
			var speed := sv.length() * K
			if speed > 0.5:
				var tc: Color = sh.get("color", Color(0.75, 0.97, 1.0))
				if sh.get("evo", false):    # 진화: 꼬리에 금빛이 섞여요
					tc = tc.lerp(Color(1.0, 0.8, 0.25), 0.45)
				if _god_on:
					tc = tc.lerp(_god_color(), 0.65)
				var wide: float = (LOOK_SIZE[look] * 0.62 if LOOK_SIZE.has(look) else maxf(r * 1.7, 0.3)) * born
				var tail_len := minf(speed * float(sh.view_age), clampf(speed * 0.17, 0.5, 1.7))    # 날아온 거리만큼만 길어져요
				_put(stm, stn, Basis(Vector3.UP, atan2(sv.x, sv.y)) * Basis.from_scale(Vector3(wide, wide, tail_len)), to3(sh.pos, 0.5 + wide * 0.35), Color(tc.lightened(0.25), 0.8))
				stn += 1
		if sh.get("evo", false) and en < esm.instance_count and sh.kind != "boomerang":
			# 진화한 스킬: 둘레에 금빛 가시 날개가 빙글빙글 (진화 전과 실루엣이 달라요, 2026-12-15 오빠)
			var es: float = (LOOK_SIZE[look] if LOOK_SIZE.has(look) else maxf(r * 2.2, 0.4)) * 1.25
			var eb := Basis(Vector3.UP, _t * 9.0 + i) * Basis(Vector3.RIGHT, 0.3)
			_put(esm, en, eb * Basis.from_scale(Vector3.ONE * es), to3(sh.pos, 0.55 + es * 0.25), Color.WHITE)
			en += 1
		if look == "" and (sh.kind == "snow" or sh.kind == "marble"):    # 구르는 눈덩이와 무늬 있는 유리구슬 (2026-12-29)
			if sh.kind == "marble" and not sh.has("marble_i"):
				sh["marble_i"] = randi() % 4
			look = "snow" if sh.kind == "snow" else "marble%d" % sh.marble_i
			var bm: MultiMesh = _looks[look].multimesh
			var bi: int = look_n.get(look, 0)
			_put(sm, i, Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0), Color.BLACK)
			if bi < bm.instance_count:
				var bd := maxf(r * (1.2 if sh.kind == "snow" else 1.3), 0.2)
				var bh := absf(sin(_t * 9.0 + i)) * 0.6 if sh.kind == "marble" else 0.0
				var bv: Vector2 = sh.vel
				_put(bm, bi, Basis(Vector3(bv.y, 0, -bv.x).normalized(), _t * 9.0 + i) * Basis.from_scale(Vector3.ONE * bd * 2.0), to3(sh.pos, bd + 0.05 + bh), Color.WHITE)
				look_n[look] = bi + 1
			continue
		if look != "" and _looks.has(look):
			_put(sm, i, Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0), Color.BLACK)
			var lmm: MultiMesh = _looks[look].multimesh
			var ln: int = look_n.get(look, 0)
			if ln < lmm.instance_count:
				var lv: Vector2 = sh.vel
				var lyaw := atan2(lv.x, lv.y)
				var ls: float = LOOK_SIZE[look] * clampf(float(sh.r) / 13.0, 0.85, 1.5) * born
				var lb := Basis(Vector3.UP, lyaw)
				match look:
					"pebble":
						lb = lb * Basis(Vector3.RIGHT, _t * 8.0 + i)    # 빙글빙글 굴러가요
					"candy":
						lb = Basis(Vector3.UP, sin(_t * 5.0 + i) * 0.5) * lb * Basis(Vector3.RIGHT, 0.35)    # 카드 그림처럼 사탕 모양 그대로, 살랑살랑
					"flake", "shard", "star":
						lb = Basis(Vector3.UP, _t * 7.0 + i) * Basis(Vector3.RIGHT, 0.35)    # 납작하게 누워 빙글빙글
					"saberwave":
						lb = lb * Basis(Vector3.RIGHT, -0.5)    # 칼날이 살짝 서서 날아가요
					"bean":
						lb = lb * Basis(Vector3.FORWARD, _t * 10.0 + i)
					"plane":
						lb = lb * Basis(Vector3.FORWARD, sin(_t * 6.0 + i) * 0.35)    # 살랑살랑 흔들리며 날아요
					"tornado":
						lb = Basis(Vector3.UP, _t * 12.0 + i)    # 빙글빙글 도는 회오리
					"balloon":
						lb = Basis(Vector3.UP, sin(_t * 3.0 + i) * 0.6) * Basis(Vector3.FORWARD, sin(_t * 4.0 + i) * 0.15)    # 둥실둥실 흔들
					"poopshot":
						lb = lb * Basis(Vector3.RIGHT, _t * 10.0 + i)    # 데굴데굴
					"barbell":
						lb = lb * Basis(Vector3.RIGHT, _t * 9.0 + i)    # 묵직하게 빙글빙글
				_put(lmm, ln, lb * Basis.from_scale(Vector3.ONE * ls), to3(sh.pos, 0.55 + ls * 0.3), Color.WHITE if look in BAKED_LOOKS else sh.get("color", Color.WHITE))
				look_n[look] = ln + 1
			continue
		if sh.kind == "boomerang" or (sh.kind == "boulder" and rk < rkm.instance_count):
			_put(sm, i, Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0), Color.BLACK)
			if sh.kind == "boulder":
				var br := r * 1.15
				var rv: Vector2 = sh.vel
				_put(rkm, rk, Basis(Vector3(rv.y, 0, -rv.x).normalized(), _t * 6.0 + i) * Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3(br * 2.1, br * 1.8, br * 2.0)), to3(sh.pos, br * 0.9), Color.WHITE)
				rk += 1
			continue
		else:
			var v: Vector2 = sh.vel
			var yaw := atan2(v.x, v.y)
			var scol: Color = sh.get("color", Color(0.75, 0.97, 1.0))
			match String(sh.kind):
				"marble", "snow", "boulder":    # 동그란 것: 구르며 통통
					var rr := maxf(r * (1.3 if sh.kind == "marble" else 1.15), 0.2)    # 캐릭터를 가리지 않게 작게 (2026-11-29 사용자: "스킬 크기가 너무 커")
					var hop := absf(sin(_t * 9.0 + i)) * 0.6 if sh.kind == "marble" else 0.0    # 구슬은 통통 튀어요
					_put(sm, i, Basis(Vector3.RIGHT, _t * 10.0) * Basis.from_scale(Vector3.ONE * rr * 2.0), to3(sh.pos, rr + 0.05 + hop), scol)
				"twist":    # 방귀 회오리: 길쭉하게 빙글빙글
					var tw := r * 1.1
					_put(sm, i, Basis(Vector3.UP, _t * 14.0) * Basis.from_scale(Vector3(tw * 1.0, tw * 2.0, tw * 1.0)), to3(sh.pos, tw * 1.0), scol)
				"plunger":    # 뚫어뻥: 납작하고 넓은 빨간 고무컵이 앞으로
					_put(sm, i, Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 1.2) * Basis.from_scale(Vector3(r * 1.5, r * 0.7, r * 1.5)), to3(sh.pos, 0.6), scol)
				"pebble", "drop":
					_put(sm, i, Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(r * 0.8, r * 0.8, r * 1.3)), to3(sh.pos, 0.5), scol)
				_:
					_put(sm, i, Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(r * 0.6, r * 0.6, r * 1.9)), to3(sh.pos, 0.5), scol)
	sm.visible_instance_count = sn
	rkm.visible_instance_count = rk
	stm.visible_instance_count = stn
	if fired != Vector2.ZERO:
		_cast(Vector3(fired.x, 0, fired.y), 0.15, 0.07, 0.1)
	esm.visible_instance_count = en
	for look in _looks:
		_looks[look].multimesh.visible_instance_count = look_n.get(look, 0)
	# 빛무리(둥근 하얀 구체)는 모두 없앴어요 (2026-11-29 사용자: "스킬에 동그란 하얀 거 없애 달라니깐")
	_halos.multimesh.visible_instance_count = 0
	# 부메랑: 빙글빙글 도는 ㄱ자 똥 부메랑 + 꼬리 바람
	var bmm: MultiMesh = _boomers.multimesh
	var bn := 0
	_trail_acc += delta
	var trail := _trail_acc > 0.04
	if trail:
		_trail_acc = 0.0
	for sh in rules.shots:
		if sh.kind != "boomerang" or bn >= bmm.instance_count:
			continue
		var br: float = sh.r * K * 1.7
		var evo: bool = rules.evolved.has("boomerang")
		var bp := to3(sh.pos, 0.55)
		var bcol := Color(0.95, 0.62, 0.1) if evo else Color(0.62, 0.36, 0.13)
		match _hero_id:
			"kid":
				bcol = Color(0.98, 0.95, 0.85)    # 종이
			"runny":
				bcol = Color(1, 1, 1)             # 휴지
			"icy":
				bcol = Color(0.75, 0.95, 1.0)     # 눈꽃
		_put(bmm, bn, Basis(Vector3.UP, _t * 22.0 + bn) * Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3.ONE * br), bp, bcol)
		bn += 1
		if trail and _fx.size() < 120:
			var puff := MeshInstance3D.new()
			puff.mesh = SphereMesh.new()
			puff.material_override = Kit.mat(Color(1, 0.95, 0.7, 0.5) if evo else Color(1, 1, 1, 0.4), 0.0, 0.5, true, false)
			puff.position = bp
			puff.scale = Vector3.ONE * br * 0.35
			add_child(puff)
			_fx.append({"node": puff, "life": 0.25, "max": 0.25, "kind": "puff", "s": br * 0.35})
	bmm.visible_instance_count = bn
	# 바닥 스킬: 웅덩이·바나나 껍질·미끌길·지뢰·빙판을 진짜 모양으로 (2026-11-29 사용자: "바나나 껍질도 모양 제대로")
	while _puddles.size() < rules.puddles.size():
		var holder := Node3D.new()
		add_child(holder)
		_puddles.append(holder)
	for i in _puddles.size():
		_puddles[i].visible = i < rules.puddles.size()
		if i < rules.puddles.size():
			var pd: Dictionary = rules.puddles[i]
			var pcol: Color = pd.get("color", PUDDLE_COL.get(_hero_id, Color(0.35, 0.45, 0.12, 0.7)))
			var style := "puddle"
			if pd.has("gravity"):
				style = "gravity"
			elif pd.has("mine"):
				style = "mine"
			elif pd.get("trip", false):
				style = "banana" if pcol.g > 0.8 else "slide"
			elif pd.has("freeze"):
				style = "ice"
			var key := style + str(pcol)
			if _puddles[i].get_meta("key", "") != key:
				_puddles[i].set_meta("key", key)
				for c in _puddles[i].get_children():
					c.queue_free()
				_build_floor_skill(_puddles[i], style, pcol)
			var pr: float = pd.r * K
			_puddles[i].position = to3(pd.pos, 0.02)
			match style:
				"banana":
					_puddles[i].scale = Vector3.ONE * 0.95
					var arm := float(pd.get("arm", 0.0))
					if arm > 0.0 and pd.has("from"):    # 휙 던져서 포물선으로 날아가요
						var k := 1.0 - arm / 0.4
						var w: Vector2 = (pd.from as Vector2).lerp(pd.pos, k)
						_puddles[i].position = to3(w, 0.02 + sin(k * PI) * 1.6)
						_puddles[i].rotation.y = k * TAU * 2.0
					else:
						_puddles[i].rotation.y = 0.0
				"mine":
					_puddles[i].scale = Vector3.ONE * 0.8 * (1.0 + absf(sin(_t * 6.0 + i)) * 0.08)
				"gravity":
					_puddles[i].scale = Vector3(pr, pr, pr) * 0.6    # 작은 블랙홀: 가운데는 구, 바닥엔 빙글 도는 고리
					_puddles[i].rotation.y = _t * 3.0
				_:
					_puddles[i].scale = Vector3(pr, 1.0, pr) * (1.0 + sin(_t * 3.0 + i) * 0.03)
	# 방귀 구름
	var cr: float = rules.cloud_radius() * K
	_cloud.visible = false    # 반투명 둥근 공은 빼고 둘레 구름 뭉치만 (2026-11-29 사용자: "죄다 동그래")
	_cloud_ring.visible = cr > 0.0
	for i in _cloud_puffs.size():
		_cloud_puffs[i].visible = cr > 0.0
	if cr > 0.0:
		_cloud.position = hero3 + Vector3(0, 0.2, 0)
		_cloud.scale = Vector3(cr, cr * 0.35, cr) * (1.0 + sin(_t * 4.0) * 0.05)
		_cloud_ring.position = hero3 + Vector3(0, 0.06, 0)
		_cloud_ring.scale = Vector3(cr, 0.6, cr)
		for i in _cloud_puffs.size():
			var top := i >= CLOUD_RING
			var j := i - CLOUD_RING if top else i
			var cnt := CLOUD_TOP if top else CLOUD_RING
			var a := _t * (0.35 if top else 0.25) * (-1.0 if top else 1.0) + j * TAU / cnt
			var rr := cr * ((0.55 if top else 0.92) + sin(_t * 1.6 + i) * 0.04)
			var ps := cr * (0.2 if top else (0.22 if j % 2 == 0 else 0.16)) * (1.0 + sin(_t * 2.2 + i * 1.7) * 0.1)
			var y := (0.55 if top else 0.25) + sin(_t * 1.8 + i) * 0.06
			_cloud_puffs[i].position = hero3 + Vector3(cos(a) * rr, y, sin(a) * rr)
			_cloud_puffs[i].scale = Vector3(ps, ps * 0.75, ps)
	_sync_items(rules)
	# 똥폭탄 (날아가는 중)
	while _bombs.size() < rules.bombs.size():
		var b := Node3D.new()
		match _hero_id:
			"kid":    # 물풍선
				Kit.sphere(b, 0.2, Color(0.35, 0.7, 1.0), Vector3.ZERO, Vector3(1, 1.15, 1), 0.3)
				Kit.sphere(b, 0.05, Color(0.35, 0.7, 1.0), Vector3(0, 0.24, 0))
			"gassy":  # 방귀 풍선
				Kit.sphere(b, 0.22, Color(0.55, 0.85, 0.3), Vector3.ZERO, Vector3.ONE, 0.3)
				Kit.sphere(b, 0.06, Color(0.4, 0.6, 0.2), Vector3(0, 0.24, 0))
			"rock":   # 바위
				Kit.sphere(b, 0.24, Color(0.55, 0.52, 0.5), Vector3.ZERO, Vector3(1.1, 0.85, 1))
			_:
				Kit.sphere(b, 0.16, POOP)
				Kit.sphere(b, 0.05, Color(1, 0.6, 0.1), Vector3(0, 0.18, 0), Vector3.ONE, 2.0, false)
		add_child(b)
		_bombs.append(b)
	for i in _bombs.size():
		_bombs[i].visible = i < rules.bombs.size()
		if i < rules.bombs.size():
			var bb: Dictionary = rules.bombs[i]
			var k := 1.0 - clampf(bb.t / 0.5, 0.0, 1.0)
			var from: Vector2 = bb.from
			var w: Vector2 = from.lerp(bb.pos, k)
			_bombs[i].position = to3(w, 0.3 + sin(k * PI) * 1.6)
	_step_fx(delta)
	_step_dying(delta)


## 고른 똥에 맞춰 무기 생김새를 바꿔요 (survivor.gd가 판을 시작할 때 불러요)
func set_hero_fx(id: String) -> void:
	_hero_id = id
	_hero_fx = HERO_FX.get(id, {})
	# 방귀 구름: 설사 똥은 누런 안개, 얼음 똥은 찬 안개
	var cc := {"runny": Color(0.72, 0.6, 0.3), "icy": Color(0.75, 0.9, 1.0)}
	if cc.has(id):
		var c: Color = cc[id]
		_cloud.material_override = Kit.mat(Color(c.r, c.g, c.b, 0.16), 0.2, 0.5, true, false)
		for p in _cloud_puffs:
			(p as MeshInstance3D).material_override = Kit.mat(c.darkened(0.05), 0.0)
			Kit.fade(p, 0.12)
	# 똥연의 별 위성: 파리 대신 작은 별
	if id == "ddongyeon":
		for f in _flies:
			for c in f.get_children():
				c.queue_free()
			var sm := _cute_star(Color(1, 0.88, 0.35), Vector3.ZERO)
			sm.get_parent().remove_child(sm)
			f.add_child(sm)
			f.scale = Vector3.ONE * 0.55
	# 똥파리: 설사 파리는 누렇게, 냄새 파리는 초록, 친구 파리는 분홍 볼
	var fc := {"runny": Color(0.55, 0.4, 0.12), "gassy": Color(0.3, 0.6, 0.2), "kid": Color(0.9, 0.45, 0.6)}
	if fc.has(id):
		for f in _flies:
			var body := f.get_child(0) as MeshInstance3D
			if body:
				body.material_override = Kit.mat(fc[id])
	# 돌 철퇴
	if id == "rock":
		for b in _balls:
			for ch in b.get_children():
				if ch is MeshInstance3D:
					(ch as MeshInstance3D).material_override = Kit.mat(Color(0.55, 0.52, 0.5))


## ---------------------------------------------------------------- 룬 (2026-11-30)
const Runes := preload("res://scenes/survivor/runes.gd")


## 룬: 등급 빛깔의 동글동글 보석 젤리에 똘망한 눈. 전설은 금빛 왕관 가시가 둘러요.
static func make_rune(n: Node3D, rid: String) -> Node3D:
	# 2026-12-02 주인님 "뭔지 모르네": 똥 젤리 얼굴 대신 얼굴 없는 반짝 수정 + 도는 고리 + 하늘 빛줄기로 한눈에 룬
	var c: Color = Runes.color_of(rid)
	var g := Runes.grade_of(rid)
	Kit.spike(n, 0.3, 0.55, c.lightened(0.2), Vector3(0, 0.95, 0), Vector3.UP)
	Kit.spike(n, 0.3, 0.55, c.darkened(0.1), Vector3(0, 0.95, 0), Vector3.DOWN)
	Kit.sphere(n, 0.07, Color(1, 1, 1), Vector3(-0.1, 1.1, 0.2), Vector3.ONE, 1.0, false)    # 반짝
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.5
	tm.outer_radius = 0.58
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(1, 1, 1)
	ring.material_override = rm
	ring.position = Vector3(0, 0.95, 0)
	ring.rotation.x = 0.35
	n.add_child(ring)
	if g == Runes.LEGEND:
		for k in 5:
			var a := TAU * k / 5.0
			Kit.spike(n, 0.06, 0.2, Color(1, 0.9, 0.35), Vector3(cos(a) * 0.4, 1.5, sin(a) * 0.4), Vector3.UP, false)
	var beam := Kit.cylinder(n, 0.12, 0.2, 5.0, c, Vector3(0, 2.6, 0), 1.0, false)    # 멀리서도 보이는 빛줄기
	Kit.fade(beam, 0.7)
	var glow := Kit.sphere(n, 0.6 + g * 0.08, c, Vector3(0, 0.02, 0), Vector3(1, 0.08, 1), 0.8, false)
	Kit.fade(glow, 0.4)
	_item_label(n, (("지옥 " if Runes.is_hell(rid) else "어려움 ") if Runes.is_hard(rid) else "") + "%s 룬" % Runes.grade_name(rid), c.lightened(0.35), 2.0)
	return n


## 떨어진 아이템 위에 이름표가 떠요 (뭔지 몰라서 버그로 오해하던 것 방지)
static func _item_label(n: Node3D, text: String, col: Color, y: float) -> void:
	var l := Label3D.new()
	l.text = I18n.t(text)
	l.font_size = 40
	l.outline_size = 14
	l.modulate = col
	l.outline_modulate = Color(0.08, 0.04, 0.05)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.011
	l.position = Vector3(0, y, 0)
	n.add_child(l)


## 룬을 주웠을 때: 빛 기둥 (전설은 크고 오래, 황금빛)
func on_rune_pillar(pos: Vector2, col: Color, legend: bool) -> void:
	var p := to3(pos)
	var h := 9.0 if legend else 4.0
	var w := 0.75 if legend else 0.4
	var col_node := Kit.cylinder(self, w * 0.7, w, h, col, p + Vector3(0, h * 0.5, 0), 1.0, false)
	Kit.fade(col_node, 0.55)
	_fx.append({"node": col_node, "life": 1.6 if legend else 0.6, "max": 1.6 if legend else 0.6, "kind": "bolt"})
	burst(p + Vector3(0, 0.6, 0), col, 24 if legend else 10, 1.6 if legend else 1.0)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 1.0
	ring.mesh = tm
	ring.material_override = _fx_mat(Color(col.r, col.g, col.b, 0.8), 2.0)
	ring.position = p + Vector3(0, 0.1, 0)
	add_child(ring)
	_fx.append({"node": ring, "life": 0.5, "max": 0.5, "kind": "ring_at", "r": (260.0 if legend else 140.0) * K})
	if legend:
		Kit.light(col_node, Vector3.ZERO, col, 3.0, 8.0)


## 연쇄 룬: 적과 적 사이로 노란 번개가 찌릿
func on_zap(points: Array) -> void:
	if _fx.size() > 120:
		return
	var col := Color(1, 0.95, 0.45)
	for i in range(points.size() - 1):
		var a := to3(points[i], 0.6)
		var b := to3(points[i + 1], 0.6)
		var mid := (a + b) * 0.5 + Vector3(randf_range(-0.25, 0.25), randf_range(0.1, 0.4), randf_range(-0.25, 0.25))
		for seg in [[a, mid], [mid, b]]:
			var c := Kit.cylinder(self, 0.06, 0.06, 1.0, col, Vector3.ZERO, 3.0, false)
			Kit.stretch_between(c, seg[0], seg[1])
			_fx.append({"node": c, "life": 0.22, "max": 0.22, "kind": "bolt"})
		burst(b, col, 3, 0.6)


## 메아리 룬: 맞은 곳에 작은 고리가 한 번 더
func on_echo(pos: Vector2) -> void:
	if _fx.size() > 110:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.7
	tm.outer_radius = 1.0
	ring.mesh = tm
	ring.material_override = _fx_mat(Color(0.75, 0.6, 1.0, 0.8), 1.6)
	ring.position = to3(pos, 0.3)
	add_child(ring)
	_fx.append({"node": ring, "life": 0.3, "max": 0.3, "kind": "ring_at", "r": 70.0 * K})


## 자석 룬: 둘레에서 가운데로 모이는 보라 고리
func on_pull(pos: Vector2) -> void:
	if _fx.size() > 110:
		return
	burst(to3(pos, 0.5), Color(0.8, 0.45, 1.0), 6, 0.8)
