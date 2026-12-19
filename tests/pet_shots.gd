extends SceneTree
## 펫 캡처 (2026-12-19). xvfb-run godot --path . --resolution 720x1280 -s tests/pet_shots.gd -- <폴더>
const Save := preload("res://scripts/save_data.gd")
const Pets := preload("res://scripts/pets.gd")
const I18n := preload("res://scripts/i18n.gd")
const PetModels := preload("res://scripts/view3d/pet_models.gd")
var out := "user://pet_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		I18n.set_lang(args[1])
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://pet_shot_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	Save.set_value("tester_gift_given", true, "gift")
	Save.set_value("coins", 5000, "survivor")
	for id in ["fly", "bee", "dragon", "phoenix", "phoenix", "phoenix"]:
		Pets.grant(id)
	Pets.toggle("phoenix")
	# 8마리 전부 한눈에
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(1, 0.97, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(bg)
	for i in Pets.LIST.size():
		var v := PetModels.make_view(String(Pets.LIST[i].id), Vector2(340, 300), true)
		v.position = Vector2(10 + (i % 2) * 350, 20 + (i / 2) * 310)
		holder.add_child(v)
	root.add_child(holder)
	await create_timer(1.2).timeout
	await _save("0-펫8종")
	holder.queue_free()
	change_scene_to_file("res://scenes/title/chapter_select.tscn")
	await create_timer(1.5).timeout
	await _save("1-무대고르기")
	current_scene.get_node("Btn_펫").pressed.emit()
	await create_timer(1.5).timeout
	await _save("2-펫창")
	var ui = current_scene.get_node("PetUI")
	ui.rng.seed = 3
	ui._pull_paid()
	await create_timer(1.5).timeout
	await _save("3-뽑기결과")
	ui._box.get_node("Result").queue_free()
	ui._show_odds()
	await create_timer(0.8).timeout
	await _save("4-확률")
	ui._box.get_node("Odds").queue_free()
	ui._equip("dragon")
	await create_timer(1.0).timeout
	await _save("5-바꾸기")
	Save.set_value("survivor_stage", 0, "survivor")
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	for i in 8:
		await process_frame
	current_scene.skip_intro()
	await create_timer(3.5).timeout
	await _save("6-전투")
	quit()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
