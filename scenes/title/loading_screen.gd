extends Control
## 로딩 화면 (2026-12-01 주인님 업데이트 목록 3번 "로딩화면").
## 게임을 켜면 스플래시 다음에 이 화면이 먼저 나와요. 그동안 뒤에서 처음 화면을 불러 두고,
## 다 되면 하얗게 살짝 번쩍이며 처음 화면으로 넘어가요.
##
## 그림: 맑은 낮 똥 제국 마을, 앞에는 검을 든 똥 왕자, 하늘에는 날개를 펄럭이는 똥 드래곤.
## 아래에는 똥 막대(왕관 쓴 똥이 막대 끝을 따라 통통 뛰어요)와 짧은 도움말 카드.
## 3D 그림은 처음 화면과 같은 재료라서, 여기서 그림 준비(셰이더)가 미리 끝나 처음 화면이 덜 끊겨요.

const Cute := preload("res://scripts/art/cute.gd")
const ScreenMode := preload("res://scripts/screen_mode.gd")
const StageView := preload("res://scripts/view3d/stage_view.gd")
const TitleLogo := preload("res://scripts/art/title_logo.gd")
const Remote := preload("res://scripts/remote_config.gd")
const PowerSaver := preload("res://scripts/power_saver.gd")
const Gags := preload("res://scripts/gags.gd")
const Village := preload("res://scripts/view3d/village_scene.gd")

const NEXT_SCENE := "res://scenes/title/title_screen.tscn"
const MIN_TIME := 2.6       # 불러오기가 빨라도 이만큼은 보여 줘요 (도움말 한 줄은 읽을 수 있게)
const TIP_TIME := 2.8       # 도움말이 바뀌는 간격

## 짧은 도움말 (게임에 실제로 있는 것만)
const TIPS := [
	"손가락으로 화면을 끌면\n똥 왕자가 그쪽으로 걸어요",
	"공격은 내 똥이 알아서 해요\n피하는 데만 집중해요",
	"똥 구슬을 모으면 레벨 업!\n카드 3장 중 하나를 골라요",
	"파란 자석 똥을 먹으면\n똥 구슬이 몽땅 날아와요",
	"게이지가 꽉 차면 각성!\n5초 동안 아주 세져요",
	"매일 똥통을 열면\n똥전이 쏟아져요",
	"대장간에서 똥전으로\n왕자를 더 세게 만들어요",
	"룬을 끼우면\n스킬이 더 세져요",
	"레벨업 카드가 마음에 안 들면\n다시 뽑을 수 있어요",
]

const BAR_POS := Vector2(80, 1110)
const BAR_SIZE := Vector2(560, 60)

var _t := 0.0
var _shown := 0.0           # 막대에 보이는 정도 0~1
var _loaded := false
var _leaving := false
var _packed: PackedScene = null
var _tip_i := 0
var _tip_t := 0.0

var _scene := {}
var _bar: Control
var _runner: Control
var _percent: Label
var _status: Label
var _tip_label: Label
var _tip_card: Control


func _ready() -> void:
	# 원격 설정(업데이트 안내 번호 포함)은 로딩 화면이 보이는 동안 미리 받아요. 처음 화면이 결과를 이어받아요.
	PowerSaver.apply()    # 폰이 뜨거워지지 않게 초당 그림 수 제한 (2026-12-02)
	Remote.fetch(get_tree())
	ScreenMode.portrait(get_tree())
	if StageView.can_show():
		_build_3d()
	else:
		Cute.paper(self)
	_build_ui()
	ScreenMode.fit(self)
	_tip_i = randi() % TIPS.size()
	_show_tip(false)
	ResourceLoader.load_threaded_request(NEXT_SCENE)


# ------------------------------------------------------------------ 3D 그림

## 맑은 낮 똥 제국 마을 (처음 화면과 같은 장면, scripts/view3d/village_scene.gd)
func _build_3d() -> void:
	_scene = Village.build(self)


# ------------------------------------------------------------------ 글과 막대

func _build_ui() -> void:
	var logo := TitleLogo.new(0)
	logo.name = "Logo"
	logo.position = Vector2(0, 40)
	add_child(logo)

	# 도움말 카드
	var card := Panel.new()
	card.name = "TipCard"
	card.position = Vector2(70, 850)
	card.size = Vector2(580, 150)
	card.pivot_offset = card.size / 2.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", Cute.round_box(Color(1, 0.99, 0.95, 0.96), 30, Cute.COCOA, 5))
	add_child(card)
	_tip_card = card
	var tag := Label.new()
	tag.text = "꿀팁"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.position = Vector2(26, -26)
	tag.size = Vector2(120, 52)
	tag.add_theme_stylebox_override("normal", Cute.round_box(Cute.LEMON, 26, Cute.COCOA, 4))
	Cute.style_label(tag, 30, Cute.COCOA)
	card.add_child(tag)
	_tip_label = Label.new()
	_tip_label.position = Vector2(20, 22)
	_tip_label.size = Vector2(540, 120)
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(_tip_label, 34, Cute.COCOA)
	card.add_child(_tip_label)

	# 똥 막대
	_bar = LoadBar.new()
	_bar.name = "LoadBar"
	_bar.position = BAR_POS
	_bar.size = BAR_SIZE
	add_child(_bar)
	_percent = Label.new()
	_percent.size = BAR_SIZE
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Cute.style_label(_percent, 34, Color.WHITE, Cute.COCOA, 10)
	_bar.add_child(_percent)
	# 막대 끝을 따라 뛰는 왕관 똥
	_runner = TitleLogo.PoopMark.new()
	_runner.name = "Runner"
	_runner.size = Vector2(92, 88)
	_runner.pivot_offset = Vector2(46, 88)
	add_child(_runner)

	_status = Label.new()
	_status.name = "Status"
	_status.position = Vector2(0, 1184)
	_status.size = Vector2(720, 60)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(_status, 34, Color.WHITE, Cute.COCOA, 12)
	add_child(_status)


func _show_tip(anim := true) -> void:
	var pool: Array = TIPS
	if Gags.more() and _tip_i % 2 == 1:
		pool = Gags.FUNNY_TIPS    # 웃긴 도움말이 번갈아 나와요 (2026-12-11)
	_tip_label.text = String(pool[_tip_i % pool.size()])
	if anim:
		_tip_card.scale = Vector2(0.92, 0.92)
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_tip_card, "scale", Vector2.ONE, 0.3)


# ------------------------------------------------------------------ 움직임

func _process(delta: float) -> void:
	_t += delta
	# 불러오기 정도 (진짜 진행 + 최소 시간 중 느린 쪽)
	var real := 1.0
	if not _loaded:
		var prog := []
		var st := ResourceLoader.load_threaded_get_status(NEXT_SCENE, prog)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_packed = ResourceLoader.load_threaded_get(NEXT_SCENE)
			_loaded = true
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loaded = true    # 실패하면 그냥 파일로 넘어가요
		else:
			real = float(prog[0]) * 0.95 if prog.size() > 0 else 0.0
	var by_time := clampf(_t / MIN_TIME, 0.0, 1.0)
	var target := minf(real, by_time)
	# 살짝 출렁이며 따라가요 (멈칫멈칫 차오르는 느낌)
	_shown = move_toward(_shown, target, delta * (0.9 + 0.6 * absf(sin(_t * 5.0))))
	_bar.set("fill", _shown)
	_bar.queue_redraw()
	_percent.text = "%d%%" % int(round(_shown * 100.0))
	# 왕관 똥이 막대 끝에서 통통
	var hop := absf(sin(_t * 8.0))
	var tip_x := BAR_POS.x + 16.0 + (BAR_SIZE.x - 32.0) * _shown
	var off := _bar.position - BAR_POS    # 긴 화면에서 가운데로 옮겨진 만큼
	_runner.position = Vector2(tip_x - 46.0, BAR_POS.y - 78.0 - hop * 22.0) + off
	_runner.scale = Vector2(1.0 + (1.0 - hop) * 0.12, 1.0 - (1.0 - hop) * 0.12)
	_runner.rotation = sin(_t * 8.0) * 0.12
	# 상태 글
	if _shown >= 1.0:
		_status.text = "준비 완료!"
	else:
		_status.text = "똥 제국으로 가는 중" + ".".repeat(int(_t * 3.0) % 4)
	# 도움말 바꾸기
	_tip_t += delta
	if _tip_t >= TIP_TIME:
		_tip_t = 0.0
		_tip_i = (_tip_i + 1) % TIPS.size()
		_show_tip()
	# 3D 움직임
	Village.animate(_scene, _t, delta)
	if _loaded and _shown >= 1.0 and not _leaving:
		_leave()


## 다 되면: 왕관 똥이 크게 뛰고, 하얗게 번쩍이며 처음 화면으로 넘어가요
func _leave() -> void:
	_leaving = true
	var cover := ColorRect.new()
	cover.color = Color(1, 0.98, 0.92, 0)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 장면이 바뀌어도 남는 덮개 (화면 맨 위 층)
	var layer := CanvasLayer.new()
	layer.name = "LoadingFade"
	layer.layer = 100
	layer.add_child(cover)
	get_tree().root.add_child(layer)
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(cover, "color:a", 1.0, 0.3)
	tw.tween_callback(_go.bind(layer, cover))


func _go(layer: CanvasLayer, cover: ColorRect) -> void:
	if _packed:
		get_tree().change_scene_to_packed(_packed)
	else:
		get_tree().change_scene_to_file(NEXT_SCENE)
	# 새 화면 위에서 덮개가 천천히 사라져요
	var tw := layer.create_tween()
	tw.tween_interval(0.12)
	tw.tween_property(cover, "color:a", 0.0, 0.45)
	tw.tween_callback(layer.queue_free)


## 똥 막대: 크림 틀 + 초코 테두리 + 캐러멜 똥 채움 (줄무늬가 흘러가요)
class LoadBar extends Control:
	var fill := 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta

	func _draw() -> void:
		var r := size.y * 0.5
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color(1, 0.97, 0.9)
		frame.set_corner_radius_all(int(r))
		frame.set_border_width_all(6)
		frame.border_color = Color(0.36, 0.19, 0.08)
		frame.shadow_color = Color(0, 0, 0, 0.3)
		frame.shadow_size = 1
		frame.shadow_offset = Vector2(0, 6)
		draw_style_box(frame, Rect2(Vector2.ZERO, size))
		var inner := Rect2(Vector2(9, 9), size - Vector2(18, 18))
		var w := maxf(inner.size.y, inner.size.x * fill)
		if fill <= 0.001:
			return
		var body := StyleBoxFlat.new()
		body.bg_color = Color(0.68, 0.4, 0.17)
		body.set_corner_radius_all(int(inner.size.y * 0.5))
		draw_style_box(body, Rect2(inner.position, Vector2(w, inner.size.y)))
		# 흘러가는 줄무늬 (채운 곳 안쪽만)
		var step := 34.0
		var x := inner.position.x - step + fmod(_t * 60.0, step)
		var rr := inner.size.y * 0.5
		while x < inner.position.x + w:
			var a := Vector2(x, inner.end.y)
			var b := Vector2(x + 16.0, inner.position.y)
			var lo := inner.position.x + rr * 0.6
			var hi := inner.position.x + w - rr * 0.6
			if a.x > lo and b.x < hi:
				draw_line(a, b, Color(0.8, 0.52, 0.25), 9.0)
			x += step
		# 윤기
		var shine := StyleBoxFlat.new()
		shine.bg_color = Color(1, 0.9, 0.7, 0.45)
		shine.set_corner_radius_all(6)
		if w > rr * 2.0:
			draw_style_box(shine, Rect2(inner.position + Vector2(rr * 0.7, 6), Vector2(w - rr * 1.4, 7)))
