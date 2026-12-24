extends RefCounted
## 중립적 나이 확인 (2026-12-24 구글 가족 정책: 어린이와 더 큰 연령이 함께 쓰는 앱).
## 태어난 해만 물어요 (정답을 암시하지 않아요). 13세 이상으로 확인된 이용자만 구글 Play 게임즈 로그인·클라우드 저장을 써요.
## 13세 미만이거나 답하지 않으면 기기 저장만 써요. 나이는 기기에만 저장하고 어디로도 보내지 않아요.

const ADULT_AGE := 13


static func group() -> String:    # "adult" | "child" | "" (아직 안 물음)
	return String(preload("res://scripts/save_data.gd").get_value("age_group", "", "profile"))


static func answered() -> bool:
	return group() != ""


static func adult() -> bool:
	return group() == "adult"


## 태어난 해 → 나이 → 저장. 0 이하면 답하지 않음(어린이 취급)
static func answer(birth_year: int) -> void:
	var yr := int(Time.get_date_dict_from_system().year)
	var kid := birth_year <= 0 or yr - birth_year < ADULT_AGE
	preload("res://scripts/save_data.gd").set_value("age_group", "child" if kid else "adult", "profile")
