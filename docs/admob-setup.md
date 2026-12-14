# 보상형 광고(애드몹) 안내

## 지금 상태 (2026-11-30)
- 주인님 결정: "일단 똥제국은 테스트광고만 나가게 하자"
- 2026-12-15부터 **진짜 광고 ID**가 들어가 있어요. 오빠 폰에서 진짜 광고를 직접 누르면 안 돼요. 시험할 땐 원격 설정 `switches.test_ads`를 true로 켜면 시험용 광고가 나와요.
- 광고는 보상형 하나만: 쓰러졌을 때 "광고 보고 이어하기", 끝났을 때 "광고 보고 똥전 2배 받기".
- 끝까지 봐야만 선물을 줘요. 중간에 닫거나 광고가 없으면 선물 없이 돌아가요.

| 설정 | 값 | 어디서 |
|---|---|---|
| 맞춤 광고 | 끔 (모든 요청에 npa=1) | `android-plugin/ddong-admob/.../DdongAdMob.java` |
| 광고 ID 권한 | 뺌 (AD_ID, 샌드박스 권한 3개) | `android-plugin/ddong-admob/src/main/AndroidManifest.xml` |
| 광고 내용 등급 | PG까지 | `DdongAdMob.java` |
| 앱 ID / 광고 단위 ID | 진짜 ID (시험은 test_ads 스위치) | `scripts/ad_config.gd` |
| 광고 SDK | play-services-ads 25.5.0 | `scripts/ad_config.gd` |

## 진짜 광고로 바꿀 때 주인님이 할 일
1. https://admob.google.com 에서 애드몹 계정을 만들어요 (구글 플레이 개발자 계정과 같은 구글 계정 추천). 결제 정보와 세금 정보는 애드몹 화면에서 직접 넣어요. 저장소에는 넣지 않아요.
2. 애드몹에서 "앱 추가" → 안드로이드 → 구글 플레이에 올린 "똥제국의 위기"(com.ddongempire.game)를 골라요.
3. 그 앱에 **보상형** 광고 단위를 만들어요. "이어하기", "똥전 더 받기" 두 개를 만들면 따로 수익을 볼 수 있어요 (하나만 만들어도 돼요).
4. 앱 ID(`ca-app-pub-...~...`)와 광고 단위 ID(`ca-app-pub-.../...`)를 Claude에게 알려 주면 `scripts/ad_config.gd`에 넣고 `USE_TEST_ADS`를 끄는 PR을 만들어요.
5. 애드몹 "개인정보 보호 및 메시지"에서 유럽(EEA·영국)·스위스용 동의 메시지를 켜요. 유럽에서 광고를 보여 주려면 구글이 요구해요. 켜면 게임에 동의 창(UMP)을 붙이는 작업이 하나 더 필요해요.
6. 진짜 광고 단위를 만든 뒤에도 **내 폰에서 진짜 광고를 일부러 누르지 않아요.** 계정이 정지될 수 있어요. 시험할 때는 시험용 광고나 애드몹 "테스트 기기"를 써요.
7. app-ads.txt: 애드몹이 알려 주는 한 줄을 구글 플레이 "개발자 웹사이트"에 올려요 (웹사이트가 없으면 나중에 해도 광고는 나와요).

## 구글 플레이 콘솔에서 고칠 것
- **광고 포함**: "예" (이미 "예"로 해 두었으면 그대로).
- **광고 ID**(앱 콘텐츠 → 광고 ID): "광고 ID를 사용하지 않음". 앱에서 권한을 뺐어요.
- **타겟층**: 13세 이상 그대로. 가족 프로그램(어린이 대상)으로 바꾸면 광고 설정을 다시 해야 해요.
- **데이터 보안**(애드몹 SDK 기준, 구글 안내 https://developers.google.com/admob/android/privacy/play-data-disclosure 를 꼭 한 번 더 확인해요):

| 데이터 종류 | 수집 | 공유 | 목적 |
|---|---|---|---|
| 위치 → 대략적인 위치 (IP 주소) | 예 | 예 | 광고, 분석, 사기 방지·보안 |
| 앱 활동 → 앱 상호작용 (광고 본 기록·누른 기록) | 예 | 예 | 광고, 분석 |
| 앱 정보 및 성능 → 비정상 종료 기록, 진단 | 예 | 예 | 분석, 사기 방지·보안 |
| 기기 또는 기타 ID (앱 세트 ID) | 예 | 예 | 광고, 분석, 사기 방지·보안 |

  - 전송 중 암호화: 예 / 이용자가 삭제 요청: 아니요(개발자가 받지 않음) / 수집은 필수(광고를 보려면 필요) — 단, 광고는 이용자가 직접 누를 때만 나와요.
  - 이 판단은 구글 안내를 바탕으로 정리한 것이라, 출시 전에 Play 콘솔 도움말을 한 번 더 확인해요.

## 만들기
```
# 폰 시험용 APK (시험 열쇠, 버전코드 100 미만)
GODOT=... KS=ddong-test.p12 KS_USER=ddong KS_PASS=... tools/build_android.sh apk out.apk 37 0.37-ads
# 플레이 AAB (업로드 열쇠, export_presets.cfg 버전)
GODOT=... UPLOAD_KS=ddong-upload.p12 UPLOAD_KS_PASS=... tools/build_play_aab.sh out.aab
```
- 그래들 빌드라서 Android SDK(platforms 36, build-tools 36.1.0, NDK 29.0.14206865)가 필요해요.
- 광고 플러그인을 고치면 `android-plugin/ddong-admob`에서 `gradle assembleRelease` 후 AAR을 `addons/ddong_admob/bin/`에 복사해요.
- 확인: `godot --headless --path . -s tests/ads_test.gd` (가짜 광고로 끝까지 봄/닫음/광고 없음)
