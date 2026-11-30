extends SceneTree
## 캐릭터 몸짓(대기·맞을 때·각성)과 잘 보이게 바꾼 스킬을 찍어 보는 도우미예요 (창 모드).
## xvfb-run godot --path . -s tests/gag_shots.gd -- <저장할 폴더>

const Save := preload("res://scripts/save_data.gd")
const HeroModels := preload("res://scenes/survivor/hero_models.gd")

var out := "user://gag_shots"
const SKILLS := {"kid": ["rope", "candy"], "runny": ["flush", "geyser"], "gassy": ["bombard", "gasball"],
	"icy": ["icicle", "frost"], "rock": ["meteor", "quake", "spikes"], "prince": ["sword"]}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://gag_save.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()


func _main() -> void:
	change_scene_to_file("res://scenes/survivor/hero_select.tscn")
	for i in 4:
		await create_timer(1.1).timeout
		await _save("select-%d" % i)
	for id in ["kid", "runny", "gassy", "icy", "rock", "prince"]:
		await _hero(id)
	DirAccess.remove_absolute(Save.path)
	quit(0)


func _hero(id: String) -> void:
	change_scene_to_file("res://scenes/survivor/survivor.tscn")
	await _frames(5)
	var sv = current_scene
	sv.skip_intro()
	sv.rules.set_hero(id)
	sv.rules.hp = 9999.0
	sv.rules.max_hp = 9999.0
	await _frames(3)
	var gag = HeroModels.gag_of(sv.view3d.prince3d)
	# 가만히 서서 하는 몸짓 (중간쯤에서 찍어요)
	gag._next = 0.0
	await create_timer(gag.IDLE_LEN[id] * 0.42).timeout
	await _save("%s-1-idle-a" % id)
	await create_timer(gag.IDLE_LEN[id] * 0.3).timeout
	await _save("%s-2-idle-b" % id)
	await create_timer(1.0).timeout
	# 맞을 때
	sv.rules.invuln = 0.0
	sv._on_event({"type": "hurt", "dmg": 3.0, "pos": sv.rules.hero})
	await create_timer(0.2).timeout
	await _save("%s-3-hurt" % id)
	await create_timer(1.0).timeout
	# 스킬
	for i in 40:
		sv.rules.spawn_enemy("warrior", sv.rules.hero + Vector2.from_angle(i * 0.7) * (160.0 + (i % 6) * 50.0))
	sv.rules.weapons = {}
	for w in SKILLS[id]:
		sv.rules.weapons[w] = 4
	sv.rules._cd.clear()
	await create_timer(0.2).timeout
	await _save("%s-4-skill-a" % id)
	await create_timer(0.17).timeout
	await _save("%s-5-skill-b" % id)
	# 각성 (레벨업 카드가 떠 있으면 먼저 골라요)
	while not sv.rules.choices.is_empty():
		sv.choose_card(0)
	for e in sv.rules.enemies:
		e.pos = sv.rules.hero + (e.pos - sv.rules.hero).normalized() * 330.0
		e.hp = 99999.0
		e.speed = 0.0
	sv.rules.gems.clear()
	sv.rules.weapons = {}
	await _frames(2)
	sv.rules.god_gauge = 1.0
	sv._on_awaken()
	await create_timer(0.35).timeout
	await _save("%s-6-awaken-a" % id)
	await create_timer(0.7).timeout
	await _save("%s-7-awaken-b" % id)


func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("saved ", n)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
