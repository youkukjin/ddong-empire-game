extends SceneTree
## 캐릭터 고르기 능력치 칸 캡처 (2026-12-11). xvfb-run godot --path . --resolution 720x1560 -s tests/hero_stats_shots.gd -- <폴더> [en]
const Save := preload("res://scripts/save_data.gd")
const HeroStats := preload("res://scenes/survivor/hero_stats.gd")
var out := "user://hero_stats_shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://hero_stats_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 5000, "survivor")
	preload("res://scripts/i18n.gd").set_lang("en" if args_en() else "ko")
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	for i in 30:
		await process_frame
	await _save("hero-select-top")
	var hl = current_scene.get_node("HeroList")
	hl.scroll_horizontal = 720 * 3; await create_timer(0.8).timeout
	for i in 5:
		await process_frame
	await _save("hero-select-mid")
	for h in ["kid", "prince", "rock"]:
		print(h, " ", HeroStats.of(h))
	DirAccess.remove_absolute(Save.path)
	quit(0)

func args_en() -> bool:
	return OS.get_cmdline_user_args().has("en")

func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)
