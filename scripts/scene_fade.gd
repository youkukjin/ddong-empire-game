extends CanvasLayer
## 화면이 바뀔 때 부드럽게 나타나요 (자동 불러오기 "SceneFade"). 새 장면이 root 에 붙으면 크림색이 0.25초 걷혀요.
## 입력은 막지 않아요(mouse_filter IGNORE). 2026-12-11 주인님 "부드러운 움직임".

const FADE_SECS := 0.25
var _rect: ColorRect
var _tw: Tween


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(1.0, 0.96, 0.88, 0.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	get_tree().root.child_entered_tree.connect(_on_root_child)


func _on_root_child(n: Node) -> void:
	if n == self or n.get_parent() != get_tree().root or not (n is CanvasItem or n is Node2D or n is Control):
		return
	if DisplayServer.get_name() == "headless":
		return
	if _tw:
		_tw.kill()
	_rect.color.a = 1.0
	_tw = create_tween()
	_tw.tween_property(_rect, "color:a", 0.0, FADE_SECS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
