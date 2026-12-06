extends SceneTree
## PC 지원 확인: godot --headless --path . --script tests/pc_support_test.gd
const ScreenMode := preload("res://scripts/screen_mode.gd")

func _init() -> void:
	var fails := 0
	root.size = Vector2i(1920, 1080)
	ScreenMode.portrait(self)
	await process_frame
	await process_frame
	if not root.has_node("PcSupport"): fails += 1; print("FAIL 노드 없음")
	if root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_KEEP: fails += 1; print("FAIL 가로 창은 KEEP")
	root.size = Vector2i(720, 1560)
	await process_frame
	if root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_EXPAND: fails += 1; print("FAIL 세로 창은 EXPAND")
	print("PC 지원 시험: ", "통과" if fails == 0 else "실패 %d" % fails)
	quit(fails)
