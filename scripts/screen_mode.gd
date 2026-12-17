extends RefCounted
## 화면 방향 (2026-11-28 사용자 요청: 게임 전체를 세로로).
## 기본은 세로 720x1280이에요. 아직 세로로 바꾸지 않은 장은 들어갈 때 가로 1280x720으로 돌려요.

const PcSupport := preload("res://scripts/pc_support.gd")
const PORTRAIT := Vector2i(720, 1280)
const LANDSCAPE := Vector2i(1280, 720)


static func portrait(tree: SceneTree) -> void:
	_apply(tree, PORTRAIT, DisplayServer.SCREEN_PORTRAIT)


static func landscape(tree: SceneTree) -> void:
	_apply(tree, LANDSCAPE, DisplayServer.SCREEN_SENSOR_LANDSCAPE)


## 세로로 든 폰에서 가로로 만든 장을 통째로 보여줘요 (위아래는 검은 띠).
## 2026-11-28 사용자: "스토리 모드 세로인데 잘 안 보여" → 잘라서 따라가는 대신 판 전체를 화면 너비에 맞춰요.
static func fit_landscape(tree: SceneTree) -> void:
	var root := tree.root
	if root.content_scale_size == LANDSCAPE:
		return
	root.content_scale_size = LANDSCAPE
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP    # 옛 가로 장은 판 전체를 그대로 (검은 띠)
	if OS.has_feature("mobile"):
		# 세로로 들면 판 전체가 보이고, 폰을 옆으로 돌리면 화면 가득 커져요
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR)


static func is_portrait(tree: SceneTree) -> bool:
	return tree.root.content_scale_size.y > tree.root.content_scale_size.x


static func _apply(tree: SceneTree, size: Vector2i, orientation: int) -> void:
	var root := tree.root
	PcSupport.install(tree)
	# 세로 화면은 긴 폰·태블릿에서 남는 곳까지 화면 전체를 써요 (2026-12-01)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if size.y > size.x and not PcSupport.wide_window(tree) else Window.CONTENT_SCALE_ASPECT_KEEP
	if root.content_scale_size == size:
		return
	root.content_scale_size = size
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(orientation)
	elif not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		# PC 창도 돌려요 (가로 960x540 ↔ 세로 405x720 비율)
		var win := DisplayServer.window_get_size()
		if (win.x > win.y) != (size.x > size.y):
			DisplayServer.window_set_size(Vector2i(win.y, win.x))


# ------------------------------------------------------------------ 긴 폰·태블릿 꽉 채우기
## 2026-12-01 주인님: "핸드폰 화면에 꽉 안 차네?" → 위아래 검은 띠 대신 화면 전체를 써요.
## 세로 화면은 늘어나는 방식(expand)이라 긴 폰이면 720 x 1560처럼 세로가 더 길어지고,
## 태블릿이면 960 x 1280처럼 가로가 더 넓어져요. 720x1280에 맞춰 놓은 그림은 가운데로 옮기고,
## 바탕·어둡게 덮는 판은 화면 끝까지 늘려요.

## 지금 실제로 보이는 화면 크기 (캔버스 단위)
static func view_size(tree: SceneTree) -> Vector2:
	return tree.root.get_visible_rect().size


## 720x1280(또는 가로 1280x720)보다 더 생긴 공간
static func extra(tree: SceneTree) -> Vector2:
	var base := Vector2(tree.root.content_scale_size)
	return (view_size(tree) - base).max(Vector2.ZERO)


## 노치(카메라 구멍)·아래 제스처 막대가 가리는 높이 (캔버스 단위). x = 위, y = 아래
static func safe_insets(tree: SceneTree) -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if screen.y <= 0.0 or safe.size.y <= 0.0:
		return Vector2.ZERO
	var k := view_size(tree).y / screen.y
	return Vector2(maxf(safe.position.y, 0.0), maxf(screen.y - safe.end.y, 0.0)) * k


## 720x1280에 맞춰 만든 화면을 가운데로 옮겨요. node는 화면 전체를 덮는 Control 또는 CanvasLayer.
## 바로 아래 자식 중
##  - 화면 전체로 붙은 것(바탕, 어둡게 판): 그대로 화면 끝까지, 그 안의 자식도 같은 규칙으로
##  - 왼쪽 위 기준으로 자리를 정한 것: 남는 공간의 반만큼 옮겨서 가운데로
## 나중에 붙는 팝업도 같은 규칙을 따라요.
static func fit(node: Node) -> void:
	if node.has_meta("_fit_watch"):
		return
	var off := extra(node.get_tree()) * 0.5
	if off == Vector2.ZERO:
		return
	node.set_meta("_fit_watch", true)
	for c in node.get_children():
		_fit_child(c, off)
	node.child_entered_tree.connect(func(c: Node) -> void:
		if c.get_parent() == node:
			_fit_child_later.call_deferred(c, off))


static func _fit_child_later(c: Node, off: Vector2) -> void:
	if is_instance_valid(c) and c.is_inside_tree():
		_fit_child(c, off)


static func _fit_child(c: Node, off: Vector2) -> void:
	if not (c is Control) or c.has_meta("_fit_done"):
		return
	var ctl := c as Control
	ctl.set_meta("_fit_done", true)
	if ctl.anchor_left == 0.0 and ctl.anchor_top == 0.0 and ctl.anchor_right == 1.0 and ctl.anchor_bottom == 1.0:
		if not (ctl is Container):
			fit(ctl)    # 화면 전체 판: 그 안에 놓인 것들을 가운데로
		return
	if ctl.anchor_left != 0.0 or ctl.anchor_top != 0.0 or ctl.anchor_right != 0.0 or ctl.anchor_bottom != 0.0:
		return    # 이미 화면 가장자리·가운데에 붙어 있어요
	if ctl.position == Vector2.ZERO and ctl.size.is_equal_approx(Vector2(ctl.get_tree().root.content_scale_size)):
		# 720x1280 크기로 직접 맞춘 바탕·어둡게 판 → 화면 전체로
		ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
		ctl.offset_left = 0
		ctl.offset_top = 0
		ctl.offset_right = 0
		ctl.offset_bottom = 0
		if not (ctl is Container):
			fit(ctl)
		return
	ctl.position += off


## 게임 중 화면(HUD)용: 위쪽 반에 있는 것은 위 끝에, 아래쪽 반에 있는 것은 아래 끝에 붙여요.
## 노치와 제스처 막대도 피해요. 지금 붙어 있는 자식만 옮겨요.
static func pin_edges(node: Node) -> void:
	var tree := node.get_tree()
	var ex := extra(tree)
	var safe := safe_insets(tree)
	if OS.has_feature("mobile"):
		safe.y = maxf(safe.y, 56.0)    # 3버튼 막대가 안 알려져도 아래 버튼(정보 접기)이 시스템 버튼에 안 겹치게
	var half := float(tree.root.content_scale_size.y) * 0.5
	for c in node.get_children():
		if not (c is Control) or c.has_meta("_fit_done"):
			continue
		var ctl := c as Control
		if ctl.anchor_left != 0.0 or ctl.anchor_top != 0.0 or ctl.anchor_right != 0.0 or ctl.anchor_bottom != 0.0:
			continue
		ctl.set_meta("_fit_done", true)
		var cy := ctl.position.y + ctl.size.y * 0.5
		if cy < half:
			ctl.position += Vector2(ex.x * 0.5, safe.x)
		else:
			ctl.position += Vector2(ex.x * 0.5, ex.y - safe.y)
