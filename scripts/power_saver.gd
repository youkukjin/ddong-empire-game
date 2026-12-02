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
