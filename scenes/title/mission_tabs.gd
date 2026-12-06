extends RefCounted
## 미션 창 맨 위 탭 (2026-12-06 주인님 "미션은 따로 빼줘, UI가 조잡해"):
## 처음 화면의 '미션' 단추로 들어와서 '매일 미션 / 칭호 미션' 탭으로 오가요.
const Cute := preload("res://scripts/art/cute.gd")
const Daily := preload("res://scripts/daily_missions.gd")
const Remote := preload("res://scripts/remote_config.gd")
const DAILY_SCENE := "res://scenes/title/daily_ui.tscn"
const TITLES_SCENE := "res://scenes/title/titles_ui.tscn"
const TITLE_SCENE := "res://scenes/title/title_screen.tscn"


## 받을 보상이 있으면 처음 화면 '미션' 단추에 빨간 점
static func has_news() -> bool:
	if Daily.on():
		for m in Daily.todays():
			if Daily.done(m) and not Daily.claimed(m):
				return true
	return false


static func add(host: Control, active: String) -> void:
	var tabs := [["daily", "매일 미션", DAILY_SCENE, Remote.on("daily")], ["titles", "칭호 미션", TITLES_SCENE, Remote.on("titles")]]
	var x := 30.0
	for t in tabs:
		if not t[3] and t[0] != active:
			continue
		var on: bool = t[0] == active
		var b := Cute.button(String(t[1]), Vector2(320, 76), 34, Color(1, 0.62, 0.3) if on else Color(0.75, 0.68, 0.62))
		b.name = "Tab_" + String(t[0])
		b.position = Vector2(x, 16)
		b.size = Vector2(320, 76)
		if on:
			b.disabled = false
		else:
			var path: String = t[2]
			b.pressed.connect(func() -> void: host.get_tree().change_scene_to_file(path))
		host.add_child(b)
		x += 340.0
