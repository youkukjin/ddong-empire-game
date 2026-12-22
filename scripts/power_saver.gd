extends RefCounted
## 프레임 제한과 절전 모드 (2026-12-02 주인님: "핸드폰 발열이 심하네?").
## 안드로이드는 따로 정하지 않으면 화면이 도는 만큼(갤럭시 S24는 최대 120번) 그림을 그려서 폰이 뜨거워져요.
##  - 보통: 초당 fps_normal 번(기본 60). 눈으로는 거의 같고 그리는 일은 절반이에요.
##  - 절전 모드: 초당 fps_saver 번(기본 30). 폰이 훨씬 덜 뜨거워지고 움직임은 조금 덜 부드러워요.
## 게임 규칙은 시간(delta)으로 움직여서 프레임이 줄어도 속도·난이도는 그대로예요.
## 설정 창에서 켜고 끄고, 처음 값은 원격 설정 switches.power_save_default 로 조절해요.

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")


## 절전 모드를 켰는지. 주인님이 한 번도 안 골랐으면 원격 설정의 기본값을 따라요.
static func saver_on() -> bool:
	var v := int(Save.get_value("power_save", -1, "display"))    # -1 = 아직 안 골랐어요
	if v < 0:
		return Remote.on("power_save_default")
	return v == 1


static func set_saver(on: bool) -> void:
	Save.set_value("power_save", 1 if on else 0, "display")
	apply()


static func target_fps() -> int:
	return int(Remote.num("fps_saver" if saver_on() else "fps_normal"))


## 앱을 켤 때, 원격 설정을 받았을 때, 설정을 바꿀 때 불러요.
static func apply() -> void:
	Engine.max_fps = target_fps()
	# 3D 가장자리 계단을 매끈하게 (2026-12-22). 절전 모드나 효과 줄이기를 켜면 꺼서 폰이 덜 뜨거워요
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		tree.root.msaa_3d = Viewport.MSAA_DISABLED if saver_on() or low_fx() else Viewport.MSAA_2X


## ---- 스틱 감도·데드존·효과 줄이기 (2026-12-14 플레이 점검 의견) ----
## 기본값은 예전 느낌 그대로예요 (감도 1.0, 데드존 8픽셀, 효과 줄이기 꺼짐).
static func stick_sens() -> float:
	return clampf(float(Save.get_value("stick_sens", 1.0, "display")), 0.6, 1.6)


static func set_stick_sens(v: float) -> void:
	Save.set_value("stick_sens", clampf(v, 0.6, 1.6), "display")


static func stick_dead() -> float:
	return clampf(float(Save.get_value("stick_dead", 8.0, "display")), 0.0, 30.0)


static func set_stick_dead(v: float) -> void:
	Save.set_value("stick_dead", clampf(v, 0.0, 30.0), "display")


static func low_fx() -> bool:
	return int(Save.get_value("low_fx", 0, "display")) == 1


static func set_low_fx(on: bool) -> void:
	Save.set_value("low_fx", 1 if on else 0, "display")
	apply()
