extends RefCounted
## 광고는 모두 여기서만 불러요 (2026-11-28 사용자: 구글 플레이 출시 후 광고 수익).
## 보상형 광고만 써요: 끝까지 보면 선물을 받아요 (이어하기, 똥전 더 받기).
## 맞춤 광고는 끄고, 광고 ID도 쓰지 않아요 (android-plugin/ddong-admob).
## 광고 ID와 시험용/진짜 광고 전환은 scripts/ad_config.gd 에 있어요.
##
##   Ads.show_rewarded(parent, "revive", func(ok: bool): ...)
##   ok 는 광고를 끝까지 봤을 때만 true 예요.
##
## 안드로이드 폰에서는 애드몹 광고(DdongAdMob 플러그인)를 보여 주고,
## 컴퓨터나 웹처럼 플러그인이 없는 곳에서는 연습용 화면(5초 세기)을 보여 줘요.

const Cute := preload("res://scripts/art/cute.gd")
const AdConfig := preload("res://scripts/ad_config.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Stats := preload("res://scripts/stats.gd")
const Operator := preload("res://scripts/operator_mode.gd")
const PRACTICE_SECONDS := 5
const SINGLETON := "DdongAdMob"
## 광고를 이만큼 기다려도 안 오면 그만둬요 (초)
const LOAD_TIMEOUT := 12.0

## 광고 자리 이름 (애드몹 광고 단위와 짝지어요)
const PLACES := {"revive": "이어하기", "double_coins": "똥전 2배", "reroll": "카드 다시 뽑기", "raid": "레이드 도전", "stamina": "스테미나 충전", "tower": "무한의 탑 도전", "pet": "펫 뽑기"}

## 시험할 때 가짜 플러그인을 끼워 넣는 자리 (tests/ads_test.gd)
static var plugin_override: Object = null
static var _initialized_for: Object = null


static func plugin() -> Object:
	if plugin_override != null:
		return plugin_override
	if Engine.has_singleton(SINGLETON):
		return Engine.get_singleton(SINGLETON)
	return null


## 원격 설정에서 광고를 끄면(switches.ads = false) 광고 버튼이 나오지 않아요
static func available() -> bool:
	return Remote.on("ads")


## 진짜 광고를 쓰는지 (폰에서 플러그인이 있을 때)
static func is_real() -> bool:
	return plugin() != null


## 광고 SDK를 켜고 첫 광고를 미리 불러와요. 판을 시작할 때 불러 두면 기다리지 않아요.
static func warm_up(place: String = "revive") -> void:
	if Operator.is_on():
		return
	var p := plugin()
	if p == null:
		return
	if _initialized_for != p:
		_initialized_for = p
		p.initialize()
	if not p.is_rewarded_loaded():
		p.load_rewarded(AdConfig.rewarded_unit(place))


## 보상형 광고를 보여주고, 끝까지 보면 done.call(true), 닫거나 실패하면 done.call(false)
static func show_rewarded(parent: Node, place: String, done: Callable) -> void:
	if Operator.is_on():    # 운영자 기기: 광고 없이 바로 보상 (SDK도 안 켜요)
		Stats.count("op_ad_" + place)
		done.call(true)
		return
	var p := plugin()
	if p == null:
		_practice(parent, place, done)
		return
	warm_up(place)
	var s := _AdShow.new(p, parent, place, done)
	s.start()


## 광고 한 번 보여 주기 (시작부터 닫힐 때까지)
class _AdShow extends RefCounted:
	var p: Object
	var place: String
	var done: Callable
	var layer: CanvasLayer
	var label: Label
	var earned := false
	var finished := false
	var showing := false

	func _init(plugin_obj: Object, parent: Node, place_name: String, cb: Callable) -> void:
		p = plugin_obj
		place = place_name
		done = cb
		layer = CanvasLayer.new()
		layer.layer = 50
		layer.name = "AdWait"
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		layer.set_meta("ad_show", self)    # 끝날 때까지 이 객체를 붙잡아 둬요
		parent.add_child(layer)
		var bg := ColorRect.new()
		bg.color = Color(0.1, 0.08, 0.12, 0.85)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_STOP
		layer.add_child(bg)
		label = Label.new()
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Cute.style_label(label, 40, Color(1, 0.95, 0.85), Cute.COCOA, 10)
		label.text = "광고를 불러오고 있어요..."
		bg.add_child(label)

	func start() -> void:
		_link(true)
		if p.is_rewarded_loaded():
			_show()
		else:
			p.load_rewarded(AdConfig.rewarded_unit(place))
			var t := layer.get_tree().create_timer(LOAD_TIMEOUT, true, false, true)
			t.timeout.connect(func() -> void:
				if not showing and not finished:
					_fail())

	func _link(on: bool) -> void:
		var pairs := {
			"rewarded_loaded": _on_loaded,
			"rewarded_failed_to_load": _on_failed,
			"rewarded_failed_to_show": _on_failed,
			"rewarded_earned": _on_earned,
			"rewarded_closed": _on_closed,
		}
		for sig in pairs:
			if not p.has_signal(sig):
				continue
			var c: Callable = pairs[sig]
			if on and not p.is_connected(sig, c):
				p.connect(sig, c, CONNECT_DEFERRED)
			elif not on and p.is_connected(sig, c):
				p.disconnect(sig, c)

	func _show() -> void:
		if showing or finished:
			return
		showing = true
		p.show_rewarded()

	func _on_loaded() -> void:
		if not showing and not finished:
			_show()

	func _on_failed(_code: int = 0, _msg: String = "") -> void:
		if not finished:
			_fail()

	func _on_earned(_type: String = "", _amount: int = 0) -> void:
		earned = true

	func _on_closed() -> void:
		_end(earned)

	func _fail() -> void:
		if finished:
			return
		if is_instance_valid(label):
			label.text = "지금은 광고가 없어요.\n조금 뒤에 다시 해 봐요!"
		if is_instance_valid(layer) and layer.is_inside_tree():
			await layer.get_tree().create_timer(1.6, true, false, true).timeout
		_end(false)

	func _end(ok: bool) -> void:
		if finished:
			return
		finished = true
		if ok:
			Stats.count("ad_" + place)    # 익명 통계: 끝까지 본 광고만 세요
		_link(false)
		# 다음 광고를 미리 불러 둬요
		if not p.is_rewarded_loaded():
			p.load_rewarded(AdConfig.rewarded_unit(place))
		var keep := layer
		done.call(ok)
		if is_instance_valid(keep):
			keep.queue_free()


static func _practice(parent: Node, place: String, done: Callable) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.name = "AdPractice"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.08, 0.12, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(bg)
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(l, 44, Color(1, 0.95, 0.85), Cute.COCOA, 10)
	bg.add_child(l)
	var left := PRACTICE_SECONDS
	var tree := parent.get_tree()
	while left > 0 and is_instance_valid(layer):
		l.text = "광고 자리\n(%s)\n\n%d" % [PLACES.get(place, place), left]
		await tree.create_timer(1.0, true, false, true).timeout
		left -= 1
	if is_instance_valid(layer):
		layer.queue_free()
	done.call(true)
