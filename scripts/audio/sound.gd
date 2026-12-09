extends Node
## 소리 (제안): 효과음과 장마다 배경음이에요.
## 소리 파일 없이 코드로 직접 만들어요 (사인파·네모파·톱니파·잡음을 섞어요).
## 박력 있는 그림에 맞게 쾅! 하는 타격음, 드래곤 울음, 북소리 배경음을 넣었어요.
##
## 쓰는 법: const Sound := preload("res://scripts/audio/sound.gd")
##   Sound.play("boom")         효과음
##   Sound.play("boom", 0.8)    낮은 소리 (pitch)
## 배경음은 지금 화면(장)을 보고 알아서 바꿔요. 버튼 소리도 알아서 나요.
## 화면이 없는 자동 확인(headless)에서는 소리를 내지 않아요.

const RATE := 22050          # 효과음
const SFX_DB := -3.0
const MUSIC_DB := -12.0    # 오케스트라 곡은 꽉 차서 조금 작게
const VOICES := 10
const Save := preload("res://scripts/save_data.gd")

static var _inst: Node = null
static var _sfx_cache := {}
static var _music_cache := {}

var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _music_kind := ""
var _last_scene: Node = null
var _pending: Array = []
var _rng := RandomNumberGenerator.new()


# ------------------------------------------------------------------ 밖에서 부르는 곳

static func enabled() -> bool:
	return DisplayServer.get_name() != "headless"


## 소리 담당을 한 번 만들어요 (화면이 바뀌어도 계속 있어요).
static func ensure() -> Node:
	if _inst != null and is_instance_valid(_inst):
		return _inst
	if not enabled():
		return null
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	_inst = (load("res://scripts/audio/sound.gd") as GDScript).new()
	_inst.name = "Sound"
	tree.root.add_child.call_deferred(_inst)
	return _inst


## 소리 크기 설정 (0~1). 버스(Music, SFX)는 default_bus_layout.tres에 미리 있어요
## (웹에서는 실행 중에 새로 만든 버스로 보낸 소리가 안 나서, 미리 만들어 둬요). 처음 화면의 '소리 설정'에서 바꿔요 (2026-11-29 사용자 요청)
static func music_volume() -> float:
	return float(Save.get_value("music", 0.8, "sound"))


static func sfx_volume() -> float:
	return float(Save.get_value("sfx", 0.8, "sound"))


static func set_volumes(music: float, sfx: float) -> void:
	Save.set_value("music", clampf(music, 0.0, 1.0), "sound")
	Save.set_value("sfx", clampf(sfx, 0.0, 1.0), "sound")
	apply_volumes()


static func _bus(bus_name: String) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	return i


static func apply_volumes() -> void:
	for pair in [["Music", music_volume()], ["SFX", sfx_volume()]]:
		var i := _bus(pair[0])
		var v: float = pair[1]
		AudioServer.set_bus_mute(i, v <= 0.01)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.01)))


static func play(sfx_name: String, pitch := 1.0, db := 0.0) -> void:
	var n := ensure()
	if n:
		n._play(sfx_name, pitch, db)


## 결과 창 소리: 배경음을 잠깐 줄이고 짧은 곡을 들려줘요.
static func jingle(win: bool) -> void:
	var n := ensure()
	if n:
		n._duck(2.4)
		n._play("win" if win else "fail", 1.0, 0.0)


## 한 방 연출(impact)의 의성어를 보고 어울리는 소리를 골라요.
static func for_impact(text: String, power: float) -> void:
	var snd := "boom"
	var pitch := clampf(1.25 - 0.22 * power, 0.65, 1.25)
	if _has(text, ["으윽", "아야", "으악", "앗"]):
		snd = "hurt"
		pitch = 1.0
	elif _has(text, ["번쩍"]):
		snd = "flash"
		pitch = 1.0
	elif _has(text, ["뚝딱"]):
		snd = "build"
		pitch = 1.0
	elif _has(text, ["짠"]):
		snd = "coin"
		pitch = 0.9
	elif _has(text, ["불끈"]):
		snd = "power"
		pitch = 1.1
	elif _has(text, ["탁", "챙", "퍽", "슉"]):
		snd = "hit"
		pitch = randf_range(0.9, 1.15) / maxf(power, 0.6)
	elif text == "" and power < 1.0:
		snd = "hit"
	play(snd, pitch, clampf((power - 1.0) * 3.0, -4.0, 4.0))


## 떠오르는 글씨를 보고 어울리는 소리를 골라요. 숫자(피해량) 같은 건 조용해요.
static func for_text(text: String, font_size: int) -> void:
	if text.begins_with("-") or text.is_valid_int():
		return
	if _has(text, ["팅"]):
		play("clang")
	elif _has(text, ["놓쳤", "빗나", "막다른", "힘을 더", "먼저"]):
		play("miss")
	elif _has(text, ["좋아요", "잡았다", "반짝", "피했", "아슬아슬", "맞는 길", "성공", "+", "막았", "고쳤", "우리 집", "이쪽", "중간 저장", "비밀"]):
		play("coin", 1.0 + randf_range(-0.03, 0.06))
	elif _has(text, ["나타났", "화가 났", "날아올라", "나와라"]):
		play("roar", 0.95)
	elif font_size >= 44:
		play("power", 1.0)


static func _has(text: String, words: Array) -> bool:
	for w in words:
		if text.contains(w):
			return true
	return false


# ------------------------------------------------------------------ 소리 담당 노드

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply_volumes()
	_rng.randomize()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = SFX_DB
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	_music.bus = "Music"
	add_child(_music)
	get_tree().node_added.connect(_on_node_added)
	for b in get_tree().root.find_children("*", "BaseButton", true, false):
		_on_node_added(b)
	for p in _pending:
		_play(p[0], p[1], p[2])
	_pending.clear()


func _process(_delta: float) -> void:
	var cur := get_tree().current_scene
	if cur != _last_scene:
		_last_scene = cur
		if cur:
			_set_music(music_for_scene(cur.scene_file_path))


## 화면(장)마다 배경음 종류예요.
static var survivor_music := "happy"     # 서바이버 무대마다 다른 곡 (survivor.gd가 정해요)


## 이야기 장마다 곡: 1 드래곤 등장(보스) 2 준비(행진) 3 구멍(동굴) 4 성벽(화산) 5 무사·대마왕 6 재도전(드래곤) 7 각성(제단) 8 평화
const CHAPTER_MUSIC := ["title", "boss", "happy", "icecave", "volcano", "demon", "dragon", "altar", "peace"]


static func music_for_scene(path: String) -> String:
	if path.contains("survivor/survivor"):
		return survivor_music
	if path.contains("title/title_screen") or path.contains("title/loading"):
		return "dragon"    # 제국의 위기답게 처음 화면은 위협적인 드래곤 곡
	if path.contains("survivor/"):
		return "title"
	if path.contains("story/"):
		# 이야기책도 장마다 그 장의 곡 (놀이가 들어가서 신나게)
		var ch := int(load("res://scripts/chapters.gd").story_chapter)
		return CHAPTER_MUSIC[clampi(ch, 0, 8)]
	for i in range(8, 0, -1):
		if path.contains("chapter%d/" % i):
			return CHAPTER_MUSIC[i]
	return "title"


## 서바이버에서 보스가 나오면 보스 곡, 물리치면 무대 곡으로 (survivor.gd가 매 순간 불러요)
static func survivor_theme(kind: String) -> void:
	survivor_music = kind
	var n := ensure()
	if n and n._last_scene and String(n._last_scene.scene_file_path).contains("survivor/survivor"):
		n._set_music(kind)


## 각성! 짧고 장엄한 팡파르 (배경음 음량을 따르고, 그동안 배경음은 작게)
static func awaken_fanfare() -> void:
	var n := ensure()
	if n:
		n._play_fanfare()


var _fanfare: AudioStreamPlayer


func _play_fanfare() -> void:
	var path := "res://assets/music/awaken.ogg"
	if not ResourceLoader.exists(path):
		return
	if _fanfare == null:
		_fanfare = AudioStreamPlayer.new()
		_fanfare.bus = "Music"
		add_child(_fanfare)
	var s: AudioStreamOggVorbis = load(path)
	s.loop = false
	_fanfare.stream = s
	_fanfare.volume_db = MUSIC_DB + 2.0
	_fanfare.play()
	_duck(3.2)


func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("snd"):
		n.set_meta("snd", true)
		(n as BaseButton).pressed.connect(func() -> void: _play("click", 1.0, -2.0))


var _vip: AudioStreamPlayer


func _play(sfx_name: String, pitch: float, db: float) -> void:
	if not is_inside_tree():
		_pending.append([sfx_name, pitch, db])
		return
	var s := sfx_stream(sfx_name)
	if s == null:
		return
	var p: AudioStreamPlayer = null
	# 방귀·레벨업 같은 중요한 소리는 적이 많아 소리가 꽉 차도 묻히지 않게 따로 내요
	if sfx_name in ["fart", "levelup", "power", "boss"]:
		if _vip == null:
			_vip = AudioStreamPlayer.new()
			_vip.bus = "SFX"
			add_child(_vip)
		p = _vip
	for q in _players:
		if p != null:
			break
		if not q.playing:
			p = q
			break
	if p == null:
		p = _players[_rng.randi() % _players.size()]
	p.stream = s
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.volume_db = SFX_DB + db
	p.play()


## 똥 폭풍 때 배경음을 살짝 빠르고 높게 (곡은 그대로, 같은 노래가 긴장된 느낌으로)
static func storm_music(on: bool) -> void:
	var n := ensure()
	if n:
		n._set_storm_pitch(on)


func _set_storm_pitch(on: bool) -> void:
	if _music == null:
		return
	var tw := create_tween()
	tw.tween_property(_music, "pitch_scale", 1.06 if on else 1.0, 1.5)    # 오케스트라라 너무 높이면 어색해서 살짝만


func _set_music(kind: String) -> void:
	if kind == _music_kind:
		return
	_music_kind = kind
	var s := music_stream(kind)
	var tw := create_tween()
	if _music.playing:
		tw.tween_property(_music, "volume_db", -40.0, 0.4)
	tw.tween_callback(func() -> void:
		_music.stream = s
		_music.volume_db = MUSIC_DB - 18.0
		if s:
			_music.play()
		else:
			_music.stop())
	tw.tween_property(_music, "volume_db", MUSIC_DB, 0.6)    # 곡이 바뀔 때 부드럽게 커져요


func _duck(sec: float) -> void:
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", MUSIC_DB - 12.0, 0.15)
	tw.tween_interval(sec)
	tw.tween_property(_music, "volume_db", MUSIC_DB, 0.8)


# ------------------------------------------------------------------ 효과음 만들기

const SFX_NAMES := ["click", "page", "hit", "boom", "hurt", "coin", "miss", "power", "flash", "build",
	"swing", "jump", "duck", "warn", "fire", "roar", "clang", "win", "fail", "laser", "fart",
	"gurgle", "chorus", "toot", "crunch", "sneeze"]


static func sfx_stream(sfx_name: String) -> AudioStreamWAV:
	if _sfx_cache.has(sfx_name):
		return _sfx_cache[sfx_name]
	var b := _build_sfx(sfx_name)
	if b.is_empty():
		return null
	var s := to_wav(b, RATE, false)
	_sfx_cache[sfx_name] = s
	return s


static func _build_sfx(n: String) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	var r := RandomNumberGenerator.new()
	r.seed = hash(n)
	match n:
		"click":
			b = _buf(0.08, RATE)
			_tone(b, RATE, 0.0, 0.07, 900, 620, 1, 0.35, 0.002, 40)
		"page":
			b = _buf(0.2, RATE)
			_noise(b, RATE, r, 0.0, 0.2, 0.3, 0.25, 12, 0.04)
		"hit":
			b = _buf(0.22, RATE)
			_noise(b, RATE, r, 0.0, 0.12, 0.9, 0.5, 28, 0.0)
			_tone(b, RATE, 0.0, 0.18, 260, 90, 0, 0.9, 0.001, 18)
			_tone(b, RATE, 0.0, 0.05, 1400, 700, 1, 0.25, 0.0, 60)
		"boom":
			b = _buf(0.8, RATE)
			_tone(b, RATE, 0.0, 0.75, 140, 32, 0, 1.2, 0.002, 4.5)
			_noise(b, RATE, r, 0.0, 0.7, 1.0, 0.12, 6, 0.0)
			_noise(b, RATE, r, 0.0, 0.08, 0.7, 0.8, 40, 0.0)
		"hurt":
			b = _buf(0.35, RATE)
			_tone(b, RATE, 0.0, 0.3, 480, 140, 1, 0.45, 0.003, 7)
			_noise(b, RATE, r, 0.0, 0.1, 0.5, 0.4, 25, 0.0)
		"coin":
			b = _buf(0.32, RATE)
			_tone(b, RATE, 0.0, 0.08, 988, 988, 1, 0.22, 0.002, 10)
			_tone(b, RATE, 0.07, 0.25, 1319, 1319, 1, 0.24, 0.002, 9)
			_tone(b, RATE, 0.07, 0.25, 2638, 2638, 0, 0.12, 0.002, 12)
		"miss":
			b = _buf(0.3, RATE)
			_tone(b, RATE, 0.0, 0.28, 220, 150, 2, 0.32, 0.005, 6)
		"power":
			b = _buf(0.55, RATE)
			_tone(b, RATE, 0.0, 0.5, 180, 820, 2, 0.35, 0.01, 2.5)
			_tone(b, RATE, 0.0, 0.5, 360, 1640, 1, 0.12, 0.01, 3)
			_noise(b, RATE, r, 0.3, 0.25, 0.3, 0.6, 8, 0.0)
		"laser":
			# 보라광선: 작고 부드러운 "슈웅" (사인 두 개가 내려가며 살짝 반짝)
			b = _buf(0.32, RATE)
			_tone(b, RATE, 0.0, 0.3, 1400, 520, 0, 0.22, 0.004, 9)
			_tone(b, RATE, 0.0, 0.25, 2100, 780, 0, 0.07, 0.004, 12)
			_noise(b, RATE, r, 0.0, 0.18, 0.05, 0.95, 18, 0.0)
		"flash":
			b = _buf(1.2, RATE)
			_noise(b, RATE, r, 0.0, 1.0, 0.8, 0.9, 3.5, 0.0)
			for k in 4:
				var f: float = [523.25, 659.25, 783.99, 1046.5][k]
				_tone(b, RATE, k * 0.06, 1.0, f, f * 1.01, 2, 0.16, 0.01, 2.2)
			_tone(b, RATE, 0.0, 0.9, 110, 40, 0, 0.9, 0.003, 3)
		"build":
			b = _buf(0.3, RATE)
			for k in 2:
				_tone(b, RATE, k * 0.13, 0.12, 420 - k * 60, 300 - k * 60, 3, 0.6, 0.001, 30)
				_noise(b, RATE, r, k * 0.13, 0.04, 0.4, 0.5, 60, 0.0)
		"swing":
			b = _buf(0.22, RATE)
			_noise(b, RATE, r, 0.0, 0.2, 0.55, 0.35, 0, 0.09)
		"jump":
			b = _buf(0.2, RATE)
			_tone(b, RATE, 0.0, 0.18, 280, 760, 1, 0.22, 0.003, 8)
		"duck":
			b = _buf(0.18, RATE)
			_tone(b, RATE, 0.0, 0.16, 520, 220, 1, 0.2, 0.003, 8)
		"warn":
			b = _buf(0.4, RATE)
			for k in 2:
				_tone(b, RATE, k * 0.17, 0.12, 1050, 1050, 1, 0.2, 0.003, 6)
		"fire":
			b = _buf(0.9, RATE)
			_noise(b, RATE, r, 0.0, 0.85, 0.8, 0.18, 2.5, 0.15)
			for k in 14:
				_noise(b, RATE, r, r.randf() * 0.8, 0.02, 0.5, 0.9, 80, 0.0)
		"roar":
			b = _buf(1.3, RATE)
			_roar(b, RATE, r)
		"clang":
			b = _buf(0.5, RATE)
			for f in [1180.0, 1730.0, 2510.0]:
				_tone(b, RATE, 0.0, 0.45, f, f * 0.99, 0, 0.18, 0.001, 7)
			_noise(b, RATE, r, 0.0, 0.03, 0.5, 0.9, 80, 0.0)
		"win":
			b = _buf(1.8, RATE)
			var notes := [60, 64, 67, 72, 67, 72, 76]
			var at := [0.0, 0.11, 0.22, 0.33, 0.5, 0.6, 0.75]
			for k in notes.size():
				var f := midi_hz(notes[k])
				var dur := 0.95 if k == notes.size() - 1 else 0.16
				_tone(b, RATE, at[k], dur, f, f, 1, 0.22, 0.004, 3.0 if k == notes.size() - 1 else 8)
				_tone(b, RATE, at[k], dur, f * 2.0, f * 2.0, 0, 0.08, 0.004, 4)
			for f in [midi_hz(48), midi_hz(55), midi_hz(64)]:
				_tone(b, RATE, 0.75, 1.0, f, f, 2, 0.1, 0.01, 2.2)
			_kick(b, RATE, 0.0, 0.9)
			_kick(b, RATE, 0.75, 1.0)
			_noise(b, RATE, r, 0.75, 0.9, 0.35, 0.85, 3.5, 0.0)
		"fart":
			# 뿌우웅~ (낮은 톱니가 떨리며 내려가요. 개그용)
			b = _buf(0.5, RATE)
			var ph := 0.0
			for i in int(0.45 * RATE):
				var t := float(i) / RATE
				var f := 95.0 - t * 60.0 + sin(t * 70.0) * 18.0
				ph += f / RATE
				var env := minf(t * 40.0, 1.0) * maxf(1.0 - t / 0.45, 0.0)
				b[i] += ((ph - floorf(ph)) * 2.0 - 1.0) * 0.5 * env
			_noise(b, RATE, r, 0.0, 0.42, 0.18, 0.15, 4, 0.0)
		# ---- 캐릭터 코믹 연출 소리 (2026-11-29)
		"gurgle":
			# 꼬르륵~ (배에서 뽀글뽀글 거품이 오르내려요)
			b = _buf(0.7, RATE)
			for k in 7:
				var f0 := 160.0 + (k % 3) * 70.0 + r.randf() * 40.0
				_tone(b, RATE, k * 0.085, 0.09, f0, f0 * 1.8, 0, 0.32, 0.004, 25)
			_noise(b, RATE, r, 0.0, 0.65, 0.12, 0.08, 3, 0.0)
		"chorus":
			# 아~ (똥의 신 후광: 부드러운 합창 화음이 천천히 커졌다 작아져요)
			b = _buf(1.4, RATE)
			for f in [392.0, 523.25, 659.25, 783.99]:
				_tone(b, RATE, 0.0, 1.35, f, f * 1.003, 3, 0.11, 0.3, 1.6)
				_tone(b, RATE, 0.02, 1.3, f * 1.006, f * 1.006, 0, 0.06, 0.35, 1.8)
			_noise(b, RATE, r, 0.0, 1.2, 0.04, 0.3, 0, 0.6)
		"toot":
			# 뿌웅~ 위엄 없는 나팔 소리
			b = _buf(0.45, RATE)
			var tp := 0.0
			for i in int(0.42 * RATE):
				var t := float(i) / RATE
				var f := 250.0 - t * 90.0 + sin(t * 45.0) * 14.0
				tp += f / RATE
				var env := minf(t * 30.0, 1.0) * maxf(1.0 - t / 0.42, 0.0)
				b[i] += (0.6 if tp - floorf(tp) < 0.4 else -0.6) * 0.45 * env
		"crunch":
			# 사각사각 (빙수 얼음 가는 소리)
			b = _buf(0.4, RATE)
			for k in 5:
				_noise(b, RATE, r, k * 0.07, 0.05, 0.45, 0.95, 50, 0.0)
		"sneeze":
			# 에... 취! (숨 들이쉬고 확!)
			b = _buf(0.55, RATE)
			_noise(b, RATE, r, 0.0, 0.28, 0.25, 0.2, 0, 0.7)
			_tone(b, RATE, 0.0, 0.25, 330, 420, 3, 0.12, 0.05, 4)
			_noise(b, RATE, r, 0.3, 0.2, 0.75, 0.95, 18, 0.0)
		"fail":
			b = _buf(1.4, RATE)
			var fn := [67, 63, 60, 55]
			for k in fn.size():
				var f := midi_hz(fn[k])
				_tone(b, RATE, k * 0.24, 0.5 if k == 3 else 0.24, f, f * (0.94 if k == 3 else 1.0), 2, 0.22, 0.005, 3.0 if k == 3 else 6)
	return b


static func _roar(b: PackedFloat32Array, rate: int, r: RandomNumberGenerator) -> void:
	var n := b.size()
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / rate
		var env := minf(t / 0.12, 1.0) * exp(-maxf(t - 0.35, 0.0) * 2.6)
		var f := 95.0 + 25.0 * sin(t * 3.0) + 9.0 * sin(t * 37.0)
		ph += f / rate
		var saw := fmod(ph, 1.0) * 2.0 - 1.0
		lp += 0.25 * (r.randf_range(-1.0, 1.0) - lp)
		var x := saw * 0.7 + lp * 0.9
		b[i] += clampf(x * 1.8, -1.0, 1.0) * env * 0.8


# ------------------------------------------------------------------ 배경음 (웅장한 오케스트라)

## 2026-12-01 테스터 "배경음악을 더 웅장하게, 너무 평화로워" → 직접 작곡해 합성한 오케스트라 곡으로 바꿨어요.
## 곡은 tools/music/compose.py로 만들어 assets/music/*.ogg에 있어요 (끝과 처음이 이어져 끊김 없이 반복).
## 폰에서 곡을 그 자리에서 만들지 않으니 화면 바뀔 때 멈칫하지도 않아요.
const MUSIC := {
	"title": "처음 화면·메뉴: 영웅 팡파르",
	"happy": "서바이버 1 똥 마을: 씩씩한 행진곡",
	"forest": "서바이버 2 방귀 숲: 달리는 모험",
	"icecave": "서바이버 3 얼음 동굴: 반짝이는 합창",
	"volcano": "서바이버 4 똥 화산: 빠른 단조 모험",
	"lair": "서바이버 5 드래곤 본거지: 묵직한 금관",
	"nest": "서바이버 6 재도전 둥지: 가장 빠른 싸움",
	"altar": "서바이버 7 똥의 신 제단: 합창과 금관",
	"cloud": "서바이버 8 구름 왕국: 시원하게 나는 금관",
	"space": "서바이버 9 우주 똥별: 반짝이는 신비",
	"shadow": "서바이버 10 그림자 제국: 어둡고 빠른 싸움",
	"raid": "혼자 하는 레이드: 돌연변이 똥드래곤, 묵직한 금관",
	"boss": "중간 보스: 긴장감",
	"demon": "똥 대마왕: 쿵쿵 무겁게",
	"dragon": "똥 드래곤: 가장 웅장하게",
	"peace": "평화: 크고 따뜻한 찬가",
}


static func music_stream(kind: String) -> AudioStream:
	if not MUSIC.has(kind):
		return null
	if _music_cache.has(kind):
		return _music_cache[kind]
	var path := "res://assets/music/%s.ogg" % kind
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStreamOggVorbis = load(path)
	s.loop = true
	_music_cache[kind] = s
	return s


static func _on(pattern: String, i: int) -> bool:
	return i < pattern.length() and pattern[i] == "x"


static func _note(scale: Array, degree: int) -> int:
	var oct := floori(degree / float(scale.size()))
	return scale[posmod(degree, scale.size())] + 12 * oct


static func midi_hz(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)


static func _kick(b: PackedFloat32Array, rate: int, t: float, vol: float) -> void:
	_tone(b, rate, t, 0.22, 150, 42, 0, vol, 0.001, 14)


static func _snare(b: PackedFloat32Array, rate: int, r: RandomNumberGenerator, t: float, vol: float) -> void:
	_noise(b, rate, r, t, 0.16, vol, 0.7, 20, 0.0)
	_tone(b, rate, t, 0.08, 220, 160, 3, vol * 0.6, 0.001, 30)


# ------------------------------------------------------------------ 소리 재료

static func _buf(sec: float, rate: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * rate) + 1)
	return b


## 음 하나를 더해요. wave: 0 사인, 1 네모, 2 톱니, 3 세모. decay: 클수록 빨리 작아져요.
static func _tone(b: PackedFloat32Array, rate: int, start: float, dur: float, f0: float, f1: float, wave: int, vol: float, attack: float, decay: float) -> void:
	var i0 := int(start * rate)
	var n := mini(int(dur * rate), b.size() - i0)
	if n <= 0:
		return
	var ph := 0.0
	var rel := mini(int(0.01 * rate), n)
	var att := maxf(attack * rate, 1.0)
	var k := exp(-decay / rate)
	var env := 1.0
	for i in n:
		var f := f0 + (f1 - f0) * (float(i) / n)
		ph += f / rate
		var x: float
		var p := ph - floorf(ph)
		match wave:
			0:
				x = sin(TAU * p)
			1:
				x = 0.7 if p < 0.5 else -0.7
			2:
				x = (p * 2.0 - 1.0) * 0.8
			_:
				x = 1.0 - 4.0 * absf(p - 0.5)
		var a := env * minf(i / att, 1.0)
		if i > n - rel:
			a *= float(n - i) / rel
		b[i0 + i] += x * a * vol
		env *= k


## 잡음을 더해요. lp: 0~1 (작을수록 둔탁), hp_mix: 높은 소리만 남기는 정도. swell: 0보다 크면 가운데가 커지는 쉭- 소리.
static func _noise(b: PackedFloat32Array, rate: int, r: RandomNumberGenerator, start: float, dur: float, vol: float, lp: float, decay: float, swell: float) -> void:
	var i0 := int(start * rate)
	var n := mini(int(dur * rate), b.size() - i0)
	if n <= 0:
		return
	var y := 0.0
	var k := exp(-decay / rate)
	var env := 1.0
	var hp := lp > 0.9
	var prev := 0.0
	for i in n:
		var w := r.randf_range(-1.0, 1.0)
		y += lp * (w - y)
		var x := y
		if hp:
			x = w - prev
			prev = w
		var a := env
		if swell > 0.0:
			var t := float(i) / n
			a = sin(PI * t)
		b[i0 + i] += x * a * vol
		env *= k


static func to_wav(b: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(b.size() * 2)
	for i in b.size():
		var x := b[i]
		var ax := absf(x)
		if ax > 0.7:
			# 부드럽게 눌러서 찢어지는 소리 대신 묵직하게 (박력)
			x = signf(x) * (0.7 + 0.3 * tanh((ax - 0.7) / 0.3))
		bytes.encode_s16(i * 2, int(x * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = b.size()
	return s
