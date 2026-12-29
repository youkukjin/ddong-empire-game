extends RefCounted
## 클라우드 저장(구글 Play 게임즈 서비스 "저장된 게임") 설정이에요.
## PROJECT_ID 는 Play Console > Play 게임즈 서비스 > 구성 화면 위쪽의 숫자예요 (비밀 아님).
## 비어 있으면 클라우드 저장이 꺼지고, 안드로이드 빌드에도 아무것도 들어가지 않아요.
## 콘솔에서 할 일: docs/play-games-setup.md

## 2026-12-24 구글 가족 정책: 타겟층을 9~12세(아동)만으로 신고하면서 Play 게임즈 SDK를 앱에서 뺐어요.
## 다시 켜려면 옛 값 "594302660415" 를 넣고(타겟층에 13세 이상이 들어갈 때만), 가족 정책을 다시 확인해요.
const PROJECT_ID := ""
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

## 순위표 시즌별 ID 묶음 (2026-12-06 주인님 "오픈할 때 순위표 초기화"). 순서 = 시즌 1, 2, ...
## 게시된 순위표는 점수를 못 지워서, 오픈 때 쓸 새 순위표 10개를 미리 만들어 시즌 2 칸에 넣고
## 원격 설정 leaderboard_season 을 2로 올리면 앱 업데이트 없이 갈아타요. 비어 있는 시즌은 건너뛰고 앞 시즌을 써요.
const BOARD_SETS := [BOARD_IDS, []]
## 어려움 순위표도 같은 시즌 번호로 (시즌 1 = BOARD_IDS_HARD)
const BOARD_SETS_HARD := [BOARD_IDS_HARD, []]


## 원격 설정 시즌에 맞는 ID 묶음 (그 시즌이 비어 있으면 ID가 있는 가장 가까운 앞 시즌)
static func ids_for_season(season: int, hard := false) -> Array:
	var sets: Array = BOARD_SETS_HARD if hard else BOARD_SETS
	for s in range(mini(season, sets.size()), 0, -1):
		if not _all_blank(sets[s - 1]):
			return sets[s - 1]
	return BOARD_IDS_HARD if hard else BOARD_IDS


static func _all_blank(ids: Array) -> bool:
	for id in ids:
		if String(id) != "":
			return false
	return true
