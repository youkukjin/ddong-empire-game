extends Node3D
## 무한의 탑 3D 모습 (2026-12-13 주인님 "무한의 탑", 제안). 탑 창에서 보여 줘요.
## 층층이 좁아지는 돌탑 + 층마다 창문 + 맨 위 깃발. 구름 위로 끝없이 솟는 느낌이라 맨 위는 구름에 걸쳐요.
## 다른 3D 모델처럼 kit3d(툰 윤곽선) 도우미로만 만들어요.

const Kit := preload("res://scripts/view3d/kit3d.gd")
const STONE := Color(0.82, 0.74, 0.66)
const STONE_DARK := Color(0.62, 0.54, 0.5)
const ROOF := Color(0.86, 0.3, 0.32)
const GOLD := Color(1.0, 0.82, 0.25)

var _t := 0.0
var _flag: Node3D = null


## floors: 탑 층 수(그림 위 줄 수). 최고 층이 높을수록 탑이 높아 보여요(최대 8줄).
static func build(n: Node3D, tiers := 5) -> Node3D:
	var root := Node3D.new()
	root.name = "Tower"
	n.add_child(root)
	var y := 0.0
	Kit.cylinder(root, 1.9, 2.1, 0.35, Color(0.6, 0.78, 0.4), Vector3(0, 0.17, 0))    # 풀밭 받침
	y = 0.35
	for i in tiers:
		var r := 1.25 - float(i) * 0.1
		var h := 0.8
		var col := STONE if i % 2 == 0 else STONE.darkened(0.08)
		Kit.cylinder(root, r * 0.95, r, h, col, Vector3(0, y + h * 0.5, 0))
		Kit.torus(root, r * 0.95, r * 1.08, STONE_DARK, Vector3(0, y + h, 0))    # 층 테두리
		for k in 3:    # 창문 세 개
			var a := float(k) * TAU / 3.0 + float(i) * 0.7
			var w := Kit.box(root, Vector3(0.18, 0.3, 0.08), Color(0.35, 0.6, 0.85), Vector3(sin(a) * r * 0.97, y + h * 0.55, cos(a) * r * 0.97), 0.15)
			w.rotation.y = a
		y += h
	var top_r := 1.25 - float(tiers) * 0.1
	for k in 8:    # 맨 위 성가퀴
		var a := float(k) * TAU / 8.0
		Kit.box(root, Vector3(0.28, 0.3, 0.28), STONE, Vector3(sin(a) * top_r, y + 0.15, cos(a) * top_r))
	Kit.cylinder(root, 0.0, top_r * 0.85, 0.9, ROOF, Vector3(0, y + 0.75, 0))    # 빨간 뾰족 지붕
	Kit.cylinder(root, 0.03, 0.03, 0.9, STONE_DARK, Vector3(0, y + 1.65, 0))      # 깃대
	var flag := Kit.box(root, Vector3(0.5, 0.3, 0.04), GOLD, Vector3(0.26, y + 1.95, 0), 0.25)
	flag.name = "Flag"
	Kit.sphere(root, 0.07, GOLD, Vector3(0, y + 2.12, 0), Vector3.ONE, 0.4)
	Kit.box(root, Vector3(0.45, 0.65, 0.12), Color(0.45, 0.28, 0.16), Vector3(0, 0.68, 1.22))    # 문
	return root


func _ready() -> void:
	var t := build(self, 5)
	_flag = t.get_node("Flag")


func _process(delta: float) -> void:
	_t += delta
	rotation.y += delta * 0.35
	if _flag != null:
		_flag.rotation.y = sin(_t * 3.0) * 0.35
