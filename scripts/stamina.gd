extends RefCounted
## 스테미나 (2026-12-06 아드님 제안): 서바이버 한 판(일반·어려움)을 시작할 때 쓰고, 시간이 지나면 차요.
## 레이드·스토리 모드는 쓰지 않아요 (레이드는 따로 하루 횟수가 있어요).
## 저장: [stamina] amount(남은 개수), t(마지막으로 맞춘 시각, 초), ad_date·ad_n(오늘 광고 충전).
## 저장이 없으면 가득 찬 상태예요. 서버 시각 없이 기기 시계를 쓰되, 시계를 뒤로 돌리면 시간이 안 흐른 걸로 쳐요.
## 값(최대·회복 시간·비용·광고 충전)은 원격 설정 stamina_*, 끄는 스위치는 switches.stamina 예요.

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const Ads := preload("res://scripts/ads.gd")
const Cute := preload("res://scripts/art/cute.gd")
const Badge := preload("res://scripts/stamina_badge.gd")

## 시험에서 시각을 바꿔 끼우는 자리 (0이면 진짜 시각)
static var now_override := 0


static func enabled() -> bool:
	return Remote.on("stamina")


static func now() -> int:
	return now_override if now_override > 0 else int(Time.get_unix_time_from_system())


static func max_amount() -> int:
	return int(Remote.num("stamina_max"))


static func regen_sec() -> int:
	return maxi(int(Remote.num("stamina_regen_sec")), 1)


static func cost() -> int:
	return int(Remote.num("stamina_cost_hell" if Save.survivor_hell() else ("stamina_cost_hard" if Save.survivor_hard() else "stamina_cost")))


## 지금 가진 스테미나 (시간이 흐른 만큼 찬 값, 최대를 넘지 않아요)
static func current() -> int:
	return _state()[0]


## 다음 1이 찰 때까지 남은 초 (가득 찼으면 0)
static func seconds_to_next() -> int:
	var st := _state()
	if st[0] >= max_amount():
		return 0
	return maxi(regen_sec() - st[1], 1)


## [지금 개수, 마지막 회복 뒤 흐른 초(나머지)]
static func _state() -> Array:
	var mx := max_amount()
	var amount := int(Save.get_value("amount", mx, "stamina"))
	var t := int(Save.get_value("t", 0, "stamina"))
	var n := now()
	if amount >= mx:
		return [mx, 0]
	if t <= 0 or n < t:
		return [amount, 0]    # 시계를 뒤로 돌렸으면 시간이 안 흐른 걸로
	var el := n - t
	var gain := el / regen_sec()
	if amount + gain >= mx:
		return [mx, 0]
	return [amount + gain, el - gain * regen_sec()]


static func _write(amount: int, rem: int) -> void:
	var cfg := Save._load()
	cfg.set_value("stamina", "amount", amount)
	cfg.set_value("stamina", "t", now() - rem)
	Save._store(cfg)


static func can_start() -> bool:
	return not enabled() or current() >= cost()


## 한 판 비용을 쓰고 true. 모자라면 false (안 써요). 꺼져 있으면 늘 true.
static func spend() -> bool:
	if not enabled():
		return true
	var st := _state()
	var c := cost()
	if st[0] < c:
		return false
	_write(st[0] - c, st[1])
	return true


static func add(n: int) -> void:
	var st := _state()
	_write(mini(st[0] + n, max_amount()), st[1])


static func ad_left_today() -> int:
	var used := 0
	if String(Save.get_value("ad_date", "", "stamina")) == Time.get_date_string_from_system():
		used = int(Save.get_value("ad_n", 0, "stamina"))
	return maxi(int(Remote.num("stamina_ad_daily")) - used, 0)


static func ad_available() -> bool:
	return Ads.available() and int(Remote.num("stamina_ad_gain")) > 0 and ad_left_today() > 0


static func _ad_used() -> void:
	var cfg := Save._load()
	var today := Time.get_date_string_from_system()
	var used := int(cfg.get_value("stamina", "ad_n", 0)) if String(cfg.get_value("stamina", "ad_date", "")) == today else 0
	cfg.set_value("stamina", "ad_date", today)
	cfg.set_value("stamina", "ad_n", used + 1)
	Save._store(cfg)


## 서바이버 시작 단추가 불러요: 충분하면 비용을 쓰고 then 을 불러요. 모자라면 안내 창을 띄워요.
static func gate(host: Node, then: Callable) -> void:
	if spend():
		then.call()
		return
	_open_short(host, then)


static func _open_short(host: Node, then: Callable) -> void:
	var dim := ColorRect.new()
	dim.name = "StaminaShort"
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.name = "StaminaLayer"
	layer.add_child(dim)
	host.add_child(layer)
	var box := Panel.new()
	box.size = Vector2(600, 520)
	box.position = Vector2(60, 380)
	box.add_theme_stylebox_override("panel", Cute.panel_style())
	dim.add_child(box)
	var icon := Badge.Bolt.new()
	icon.position = Vector2(266, 28)
	icon.size = Vector2(68, 82)
	box.add_child(icon)
	var title := Label.new()
	title.text = "스테미나가 부족해요"
	title.position = Vector2(0, 114)
	title.size = Vector2(600, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Cute.style_label(title, Cute.fs(40), Cute.COCOA)
	box.add_child(title)
	var info := Label.new()
	info.name = "Info"
	info.position = Vector2(20, 178)
	info.size = Vector2(560, 110)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cute.style_label(info, Cute.fs(28), Cute.COCOA)
	box.add_child(info)
	var ad := Cute.button("광고 보고 +%d 충전" % int(Remote.num("stamina_ad_gain")), Vector2(520, 84), 32, Color(1, 0.72, 0.25))
	ad.name = "Btn_광고충전"
	ad.position = Vector2(40, 300)
	box.add_child(ad)
	var wait := Cute.button("기다릴게요", Vector2(520, 84), 32, Cute.CARAMEL)
	wait.name = "Btn_기다리기"
	wait.position = Vector2(40, 400)
	box.add_child(wait)
	wait.pressed.connect(func() -> void: layer.queue_free())
	var refresh := func() -> void:
		if not is_instance_valid(info):
			return
		var left := ad_left_today()
		info.text = "한 판에 %d 필요해요 (지금 %d/%d)\n다음 +1까지 %s" % [cost(), current(), max_amount(), Badge.mmss(seconds_to_next())]
		ad.visible = ad_available()
		ad.text = "광고 보고 +%d 충전 (오늘 %d번 남음)" % [int(Remote.num("stamina_ad_gain")), left]
		if current() >= cost():    # 기다리는 사이 다 찼으면 바로 시작해요
			if spend():
				layer.queue_free()
				then.call()
	ad.pressed.connect(func() -> void:
		Ads.show_rewarded(host, "stamina", func(ok: bool) -> void:
			if ok:
				_ad_used()
				add(int(Remote.num("stamina_ad_gain")))
			refresh.call()))
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(refresh)
	layer.add_child(timer)
	refresh.call()
