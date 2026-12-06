extends SceneTree
## 순위표(한 화면 합치기)·닉네임 막기 캡처 도우미 (창 모드).
## xvfb-run godot --path . --resolution 720x1280 -s tests/ranking_shots.gd -- <저장할 폴더>
const Save := preload("res://scripts/save_data.gd")
const Leaderboard := preload("res://scripts/leaderboard.gd")
const CloudSaveScript := preload("res://scripts/cloud_save.gd")

class FakePgs extends Object:
	signal signed_in(ok: bool)
	signal cloud_loaded(data: String, found: bool)
	signal cloud_saved
	signal cloud_failed(op: String, message: String)
	signal board_loaded(id: String, json: String)
	signal board_failed(id: String, message: String)
	signal score_submitted(id: String, ok: bool, message: String)
	func check_signed_in() -> void: pass
	func submit_score(_i, _s, _t) -> void: pass
	func load_board(_i, _n) -> void: pass

var out := "user://shots"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://rs.cfg"
	DirAccess.remove_absolute(Save.path)
	_main.call_deferred()

func _shot(name: String) -> void:
	for i in 6: await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name)

func _main() -> void:
	var fake := FakePgs.new()
	CloudSaveScript.plugin_override = fake
	Leaderboard.ids_override = ["B0", "B1", "B2", "B3", "B4", "B5", "B6", "B7", "B8", "B9"]
	change_scene_to_file("res://scenes/title/ranking.tscn")
	for i in 5: await process_frame
	var tops := []
	var heroes := ["prince", "kid", "prince", "kid", "prince", "kid", "prince"]
	for i in 7:
		tops.append({"rank": i + 1, "name": ["가나다", "방귀대장", "똥왕", "내이름", "쪼꼬미", "뿡뿡", "하늘"][i], "score": (300 - i * 20) * 1000, "tag": heroes[i] + "." + ["KR", "JP", "US"][i % 3]})
	fake.board_loaded.emit("B0", JSON.stringify({"top": tops, "me": {"rank": 4, "name": "내이름", "score": 240000, "tag": "prince.KR"}}))
	await _shot("1-세계순위-내줄강조.png")
	fake.board_failed.emit("B0", "net")
	await _shot("2-못불러옴-내기기기록.png")
	Save.add_survivor_rank({"time": 120.5, "level": 5, "kills": 1, "cleared": false, "hero": "prince", "country": "KR", "stage": 0, "name": "똥 용사"})
	CloudSaveScript.plugin_override = null
	Leaderboard.ids_override = []
	change_scene_to_file("res://scenes/title/ranking.tscn")
	await _shot("3-구글연동없음-내기기기록.png")
	change_scene_to_file("res://scenes/title/profile.tscn")
	for i in 5: await process_frame
	current_scene.name_edit.text = "시1발"
	current_scene._save()
	await _shot("4-닉네임-막힘.png")
	quit()
