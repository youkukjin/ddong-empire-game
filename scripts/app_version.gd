extends RefCounted
## 이 앱의 버전 번호 (구글 플레이 versionCode).
## export_presets.cfg 의 version/code 와 꼭 같아야 해요. 빌드 스크립트가 만들 때 자동으로 맞춰요.
## 원격 설정의 latest_version_code 가 이 숫자보다 크면 "새 업데이트가 있다"고 봐요.

const VERSION_CODE := 142
## 사람이 읽는 버전 이름 (export_presets.cfg 의 version/name, 처음 화면 구석에 보여요)
const VERSION_NAME := "0.25.24"
const PACKAGE := "com.ddongempire.game"
const STORE_APP := "market://details?id=" + PACKAGE
const STORE_WEB := "https://play.google.com/store/apps/details?id=" + PACKAGE
