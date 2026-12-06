extends SceneTree
## 쿠폰 창을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/coupon_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const Coupon := preload("res://scripts/coupon.gd")

var out := "user://coupon_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://coupon_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	change_scene_to_file("res://scenes/title/title_screen.tscn")
	await _frames(40)
	await _save("1-처음화면-쿠폰단추")
	var title = current_scene
	var ui = title.get_node("Btn_쿠폰") if title.has_node("Btn_쿠폰") else title.find_child("Btn_쿠폰", true, false)
	ui.emit_signal("pressed")
	await _frames(10)
	await _save("2-입력창")
	var h := Coupon.hash_of("ABCDEFGHJKLM")
	var win = title.get_node("Coupon")
	win.find_child("CodeEdit", true, false).text = "abcd-efgh-jklm"
	# 인터넷 없이 확인: 목록을 직접 넣어 맞춰 봐요
	var r := Coupon.redeem("ABCD-EFGH-JKLM", [{"id": "s", "h": h, "coins": 3000, "rune_grade": 1, "rune_n": 1, "exp": "", "off": false}])
	win.find_child("Msg", true, false).text = "%s\n똥전 3,000개, 룬 %s" % [r.msg, r.runes[0]]
	await _frames(5)
	await _save("3-받았어요")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
