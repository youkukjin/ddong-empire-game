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


## 매니페스트에 넣을 줄. Play 게임즈는 APP_ID 를 글자(문자열) 리소스로 읽어야 해서
## 숫자를 그대로 쓰지 않고 @string 리소스를 가리켜요 (리소스 파일은 res_values_xml() 내용).
const RES_NAME := "ddong_pgs_app_id"


static func manifest_meta() -> String:
	return "<meta-data android:name=\"com.google.android.gms.games.APP_ID\" android:value=\"@string/%s\"/>" % RES_NAME


## 그래들 빌드 폴더(android/build/res/values/)에 넣을 리소스 파일 내용
static func res_values_xml(id: String = PROJECT_ID) -> String:
	return "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n    <string name=\"%s\" translatable=\"false\">%s</string>\n</resources>\n" % [RES_NAME, id]


## 세계 순위표 (구글 Play 게임즈 순위표, 서바이버 무대마다 하나, 무대 순서대로 10개).
## Play Console > Play 게임즈 서비스 > 순위표에서 만든 뒤 각 순위표의 ID(CgkI... 로 시작)를 여기에 붙여 넣어요.
## 비어 있는 칸의 무대는 세계 순위를 안 보여 주고 점수도 안 올려요. 만드는 법: docs/play-games-setup.md
## 어려움 난이도 순위표 ID 10개 (무대 순서). 아직 안 만들었으면 비워 둬요 → 어려움 기록은 이 기기에만 남고 구글엔 안 올라가요.
## 만드는 법: docs/hard-leaderboard-setup.md
const BOARD_IDS_HARD := ["", "", "", "", "", "", "", "", "", ""]
const BOARD_IDS := ["CgkIv97L-aUREAIQAw", "CgkIv97L-aUREAIQBA", "CgkIv97L-aUREAIQBQ", "CgkIv97L-aUREAIQBg", "CgkIv97L-aUREAIQBw", "CgkIv97L-aUREAIQCA", "CgkIv97L-aUREAIQCQ", "CgkIv97L-aUREAIQCg", "CgkIv97L-aUREAIQCw", "CgkIv97L-aUREAIQAg"]
