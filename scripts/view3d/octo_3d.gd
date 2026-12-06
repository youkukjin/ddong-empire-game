extends Node3D
## 먹물 똥문어 3D 모습 (혼자 하는 레이드 두 번째 보스, 제안).
## 전투 화면(view3d_survivor)과 레이드 창이 같은 모델을 쓰도록 여기 한 곳에서 만들어요.
## 보라색 둥근 머리 + 꿈틀대는 다리 8개 + 둘레를 도는 먹물 방울 (먹물 방울 = 공격 때 떨어지는 빨간 동그라미와 짝).
## 무섭지 않게 눈은 크고 동그랗게, 머리 위에 작은 똥 모자.

const Kit := preload("res://scripts/view3d/kit3d.gd")
const SKIN := Color(0.58, 0.36, 0.78)
const SKIN_LIGHT := Color(0.72, 0.52, 0.9)
const INK_DROP := Color(0.16, 0.1, 0.24)

var _t := 0.0
var _info := {}


## n 아래에 Body 를 만들어요. 돌려주는 것: {"body", "legs", "drops", "head"}
static func build(n: Node3D) -> Dictionary:
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	var head := Kit.sphere(body, 0.95, SKIN, Vector3(0, 1.55, 0), Vector3(1.0, 1.1, 1.0))
	Kit.sphere(body, 0.4, SKIN_LIGHT, Vector3(-0.35, 2.05, 0.4), Vector3(1, 0.7, 1), 0.2, false)    # 반짝 하이라이트
	Kit.eye(body, Vector3(-0.38, 1.6, 0.8), 0.26)
	Kit.eye(body, Vector3(0.38, 1.6, 0.8), 0.26)
	Kit.blush(body, Vector3(-0.68, 1.3, 0.72), 0.14)
	Kit.blush(body, Vector3(0.68, 1.3, 0.72), 0.14)
	Kit.sphere(body, 0.12, Color(0.35, 0.12, 0.2), Vector3(0, 1.28, 0.9), Vector3(1.6, 0.8, 0.8))    # 작은 입
	# 머리 위 똥 모자
	var poop := Color(0.55, 0.36, 0.2)
	Kit.sphere(body, 0.34, poop, Vector3(0, 2.62, 0), Vector3(1, 0.55, 1))
	Kit.sphere(body, 0.24, poop, Vector3(0, 2.86, 0), Vector3(1, 0.6, 1))
	Kit.sphere(body, 0.14, poop, Vector3(0, 3.04, 0), Vector3(1, 0.7, 1))
	# 다리 8개: 가운데에서 바깥으로 둥글게 뻗는 구슬 세 개 (끝으로 갈수록 가늘게)
	var legs: Array = []
	for i in 8:
		var a := TAU * i / 8.0
		var pivot := Node3D.new()
		pivot.rotation.y = a
		pivot.position = Vector3(0, 0.55, 0)
		body.add_child(pivot)
		Kit.sphere(pivot, 0.3, SKIN, Vector3(0.55, 0.0, 0), Vector3(1.2, 0.9, 1))
		Kit.sphere(pivot, 0.24, SKIN, Vector3(1.0, -0.12, 0), Vector3(1.2, 0.9, 1))
		var tip := Kit.sphere(pivot, 0.17, SKIN_LIGHT, Vector3(1.4, -0.2, 0), Vector3(1.2, 0.9, 1))
		tip.set_meta("base", 1.4)
		pivot.set_meta("a", a)
		legs.append(pivot)
	# 둘레를 도는 먹물 방울 (공격 예고의 먹물 동그라미와 같은 색 느낌)
	var drops: Array = []
	for i in 6:
		var a2 := TAU * i / 6.0
		var d := Kit.sphere(body, 0.14 if i % 2 == 0 else 0.1, INK_DROP, Vector3(cos(a2) * 1.5, 1.2, sin(a2) * 1.5), Vector3.ONE, 0.3)
		d.set_meta("a", a2)
		drops.append(d)
	return {"body": body, "legs": legs, "drops": drops, "head": head}


## 다리가 꿈틀, 먹물 방울이 빙글, 머리가 콩콩. flash = 맞았을 때 하얗게 번쩍은 생략(몸 크기만 살짝)
static func sway(info: Dictionary, t: float, hit := false, warning := false) -> void:
	var legs: Array = info.legs
	for i in legs.size():
		var p: Node3D = legs[i]
		p.rotation.y = float(p.get_meta("a")) + sin(t * 2.4 + i) * 0.12
		p.rotation.z = sin(t * 3.0 + i * 0.8) * (0.28 if warning else 0.14)
	for d in info.drops:
		var md: MeshInstance3D = d
		var ba: float = float(md.get_meta("a")) + t * (1.4 if warning else 0.7)
		md.position = Vector3(cos(ba) * 1.5, 1.2 + sin(t * 2.0 + ba * 2.0) * 0.18, sin(ba) * 1.5)
	var h: Node3D = info.head
	h.scale = Vector3(1.0, 1.1, 1.0) * (1.05 if hit else 1.0 + sin(t * 3.0) * 0.025)


func _ready() -> void:
	_info = build(self)


func _process(delta: float) -> void:
	_t += delta
	if not _info.is_empty():
		sway(_info, _t)
