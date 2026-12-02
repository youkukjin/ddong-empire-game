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
## 진짜 ID를 넣기 전에는 USE_TEST_ADS 가 false 여도 시험용 ID를 써요 (실수 막기).

const USE_TEST_ADS := true

## 플러그인과 함께 넣는 구글 모바일 광고 SDK 버전
const ADMOB_SDK_VERSION := "25.5.0"

## 구글 공식 시험용 ID (https://developers.google.com/admob/android/test-ads)
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"

## TODO(주인님): 진짜 애드몹 ID를 여기에 넣어요. 지금은 비워 둬요.
const PROD_APP_ID := ""
const PROD_REWARDED := {
	"revive": "",         # 이어하기
	"double_coins": "",   # 똥전 더 받기
	"reroll": "",         # 레벨업 카드 다시 뽑기
	"raid": "",           # 혼자 하는 레이드 2·3번째 도전
}


static func use_test() -> bool:
	return USE_TEST_ADS or PROD_APP_ID == ""


static func app_id() -> String:
	return TEST_APP_ID if use_test() else PROD_APP_ID


static func rewarded_unit(place: String) -> String:
	if use_test():
		return TEST_REWARDED
	var id: String = PROD_REWARDED.get(place, "")
	return id if id != "" else TEST_REWARDED
