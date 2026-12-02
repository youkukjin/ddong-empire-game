extends Node3D
## 돌연변이 똥드래곤 3D 모습 (혼자 하는 레이드 보스, 제안).
## 전투 화면(view3d_survivor)과 레이드 창이 같은 모델을 쓰도록 여기 한 곳에서 만들어요.
## 초록 몸 + 보라·연두 거품, 기괴하지만 귀엽게 (무섭거나 이상한 모양은 넣지 않아요).

const Kit := preload("res://scripts/view3d/kit3d.gd")
const Dragon3D := preload("res://scripts/view3d/dragon_3d.gd")

var _t := 0.0
var _info := {}


## n 아래에 Body 를 만들어요. 돌려주는 것: {"body", "dragon", "bubbles"}
static func build(n: Node3D) -> Dictionary:
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	var d := Dragon3D.new()
	d.tint = Color(0.42, 0.74, 0.28)
	d.head_target = Vector3(1.4, 2.6, 0)
	d.rotation.y = -PI / 2.0
	d.scale = Vector3.ONE * 0.8
	d.position = Vector3(0, 0, -0.4)
	body.add_child(d)
	var bubbles: Array = []
	for i in 9:
		var a := TAU * i / 9.0
		var big := i % 3 == 0
		var col := Color(0.62, 0.32, 0.9) if i % 2 == 0 else Color(0.55, 0.95, 0.4)
		var b := Kit.sphere(body, 0.2 if big else 0.13, col, Vector3(cos(a) * 0.95, 1.1 + (i % 4) * 0.28, sin(a) * 0.7), Vector3.ONE, 0.5)
		b.material_override = Kit.mat(col, 0.7)
		b.set_meta("a", a)
		b.set_meta("y", 1.1 + (i % 4) * 0.28)
		bubbles.append(b)
	return {"body": body, "dragon": d, "bubbles": bubbles}


## 거품이 몸 둘레를 돌며 둥둥 떠요
static func sway(bubbles: Array, t: float) -> void:
	for b in bubbles:
		var mb: MeshInstance3D = b
		var ba: float = mb.get_meta("a") + t * 0.6
		mb.position = Vector3(cos(ba) * 0.95, float(mb.get_meta("y")) + sin(t * 2.0 + ba * 3.0) * 0.12, sin(ba) * 0.7)


func _ready() -> void:
	_info = build(self)


func _process(delta: float) -> void:
	_t += delta
	if _info.is_empty():
		return
	sway(_info.bubbles, _t)
	var dg = _info.dragon
	dg.wings_up = sin(_t * 0.7) > 0.3
	dg.mouth_open = 0.35 + sin(_t * 2.5) * 0.25
	dg.angry = 0.15
	(_info.body as Node3D).position.y = absf(sin(_t * 2.0)) * 0.05
