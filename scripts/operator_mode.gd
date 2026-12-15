extends RefCounted
## 운영자 모드 (2026-12-15 오빠: "내 폰은 운영자로 해서 광고 안 보게").
## 운영자 코드를 쿠폰 창에 넣으면 이 기기만 광고 없이 보상이 바로 지급돼요.
## 광고 SDK는 아예 켜지 않아요(실수로 진짜 광고를 눌러 계정이 위험해지는 걸 막아요).
## 코드는 저장소에 글자 그대로 넣지 않고 해시(SHA-256)만 넣어요. 다시 넣으면 꺼져요.
## 운영자 기기의 광고 보상은 통계에 'op_ad_장소'로 따로 세요.

const Save := preload("res://scripts/save_data.gd")

const SALT := "ddong-op-v1:"
const CODE_HASH := "5b0acaa3af343837145a2a83a709358fc7a91a0fed921e4c796d24cef560fde4"


static func hash_of(code: String) -> String:
	return (SALT + code).sha256_text()


## 코드가 맞으면 true (정규화한 12글자 코드를 받아요)
static func matches(code: String) -> bool:
	return code.length() == 12 and hash_of(code) == CODE_HASH


static func is_on() -> bool:
	return bool(Save.get_value("op", false, "operator"))


static func set_on(v: bool) -> void:
	Save.set_value("op", v, "operator")


## 코드가 운영자 코드면 켜고/끄고 알림 글을 돌려줘요. 아니면 빈 글.
static func try_code(code: String) -> String:
	if not matches(code):
		return ""
	set_on(not is_on())
	return "운영자 모드 켜짐\n이 폰은 광고 없이 보상을 바로 받아요" if is_on() else "운영자 모드 꺼짐"
