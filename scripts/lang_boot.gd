extends Node
## 앱을 켤 때 말(한국어/영어/일본어)과 번역표를 준비해요. 자동 불러오기 "LangBoot".
## 영어는 한국어보다 글이 길어서, 크기가 정해진 단추·라벨(custom_minimum_size 또는 clip_text 라벨)은
## 글씨를 알맞게 줄여서 상자 안에 넣어 줘요 (영어일 때만).

const I18n := preload("res://scripts/i18n.gd")
const MIN_SCALE := 0.5    # 원래 글씨의 절반까지만 줄여요


func _init() -> void:
	I18n.setup()


func _ready() -> void:
	# 설정 창에서 말을 바꿔도(앱을 다시 켜지 않아도) 맞춰 주도록 늘 연결해 두고, 안에서 한국어면 건너뛰어요.
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if not I18n.is_foreign():
		return
	# 일본어는 띄어쓰기가 없어서, 낱말 단위 줄바꿈 라벨이 안 접혀요. 글자 단위로도 접히게 해요.
	if I18n.is_ja() and (n is Label or n is RichTextLabel):
		_wrap_fix.call_deferred(n)
	if n is Button or (n is Label and (n as Label).clip_text):
		if not n.minimum_size_changed.is_connected(_fit.bind(n)):
			n.minimum_size_changed.connect(_fit.bind(n))
		_fit.call_deferred(n)


func _avail(n: Control) -> float:
	if n is Button:
		var pad := 40.0
		return n.custom_minimum_size.x - pad if n.custom_minimum_size.x > 0.0 else -1.0
	# clip_text 라벨: 정해 둔 크기
	return n.size.x - 8.0 if n.size.x > 0.0 else -1.0


func _fit(n: Control) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var avail := _avail(n)
	if avail <= 0.0:
		return
	if n is Label and (n as Label).label_settings != null:
		return
	var txt := String(n.get("text"))
	if txt.is_empty() or not I18n.has_hangul(txt):
		return
	var shown := I18n.t(txt)
	if not n.has_meta("fs0"):
		n.set_meta("fs0", n.get_theme_font_size("font_size"))
	var fs0 := int(n.get_meta("fs0"))
	var font := n.get_theme_font("font")
	if font == null:
		return
	var w := 0.0
	for line in shown.split("\n"):
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0).x)
	var fs := fs0
	if w > avail:
		fs = maxi(int(floor(fs0 * avail / w)), int(fs0 * MIN_SCALE))
	if fs != n.get_theme_font_size("font_size"):
		n.add_theme_font_size_override("font_size", fs)


func _wrap_fix(n: Control) -> void:
	if is_instance_valid(n) and int(n.get("autowrap_mode")) == TextServer.AUTOWRAP_WORD:
		n.set("autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
