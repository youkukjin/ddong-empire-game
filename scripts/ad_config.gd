extends RefCounted
## 광고 설정은 여기 한곳에만 있어요.
##
## 2026-11-30 주인님: "일단 똥제국은 테스트광고만 나가게 하자"
## -> 지금은 구글 공식 "시험용" 광고만 나와요 (돈이 들어오지 않는 연습 광고예요).
##
## 진짜 광고로 바꿀 때 (애드몹 계정과 앱을 만든 뒤):
##   1) PROD_APP_ID 에 애드몹 앱 ID (ca-app-pub-...~...) 를 넣어요.
##   2) PROD_REWARDED 에 보상형 광고 단위 ID (ca-app-pub-.../...) 를 넣어요.
##   3) USE_TEST_ADS 를 false 로 바꿔요.
## 오빠 폰에서 진짜 광고를 직접 누르면 안 돼요(계정 정지 위험). 개발·시험 땐 switches.test_ads 를 켜요.
## 진짜 ID를 넣기 전에는 USE_TEST_ADS 가 false 여도 시험용 ID를 써요 (실수 막기).

const Remote := preload("res://scripts/remote_config.gd")

const USE_TEST_ADS := false

## 플러그인과 함께 넣는 구글 모바일 광고 SDK 버전
const ADMOB_SDK_VERSION := "25.5.0"

## 구글 공식 시험용 ID (https://developers.google.com/admob/android/test-ads)
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"

## 진짜 애드몹 ID (2026-12-15 오빠가 만든 앱·보상형 광고 단위 4개)
const PROD_APP_ID := "ca-app-pub-7483366124661064~1858675758"
const PROD_REWARDED := {
	"revive": "ca-app-pub-7483366124661064/4273261111",        # 이어하기
	"double_coins": "ca-app-pub-7483366124661064/1943124594",  # 결과창 똥전 2배
	"reroll": "ca-app-pub-7483366124661064/9630042928",        # 레벨업 카드 다시 뽑기
	"raid": "ca-app-pub-7483366124661064/6568765313",          # 레이드 (rewarded_extra_try 공통)
	"tower": "ca-app-pub-7483366124661064/6568765313",         # 무한의 탑 (공통)
	"stamina": "ca-app-pub-7483366124661064/6568765313",       # 스태미나 충전 (공통)
	"pet": "ca-app-pub-7483366124661064/6568765313",           # 펫 뽑기 (공통)
}


static func use_test() -> bool:
	return USE_TEST_ADS or PROD_APP_ID == ""


static func app_id() -> String:
	return TEST_APP_ID if use_test() else PROD_APP_ID


## 원격 설정 switches.test_ads 를 켜면 앱을 다시 만들지 않고도 시험용 광고로 되돌려요.
static func rewarded_unit(place: String) -> String:
	if use_test() or Remote.on("test_ads"):
		return TEST_REWARDED
	var id: String = PROD_REWARDED.get(place, "")
	return id if id != "" else TEST_REWARDED
