extends RefCounted
## 클라우드 저장(구글 Play 게임즈 서비스 "저장된 게임") 설정이에요.
## PROJECT_ID 는 Play Console > Play 게임즈 서비스 > 구성 화면 위쪽의 숫자예요 (비밀 아님).
## 비어 있으면 클라우드 저장이 꺼지고, 안드로이드 빌드에도 아무것도 들어가지 않아요.
## 콘솔에서 할 일: docs/play-games-setup.md

const PROJECT_ID := "594302660415"
const PGS_SDK_VERSION := "22.1.0"
## 클라우드 저장 슬롯 이름 (바꾸면 예전 클라우드 저장을 못 찾아요)
const SLOT := "ddong_save"


static func enabled() -> bool:
	return valid_id(PROJECT_ID)


static func valid_id(id: String) -> bool:
	return id.length() >= 6 and id.is_valid_int()


## 매니페스트에 넣을 줄. 숫자만 쓰면 안드로이드가 정수로 읽어 Play 게임즈가 못 찾아서,
## 첫 글자를 \u003X 꼴로 적어 글자(문자열)로 읽히게 해요.
static func manifest_meta(id: String = PROJECT_ID) -> String:
	return "<meta-data android:name=\"com.google.android.gms.games.APP_ID\" android:value=\"\\u003%s\"/>" % id
