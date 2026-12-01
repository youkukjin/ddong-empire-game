#!/usr/bin/env bash
# 자동 업데이트 플러그인(android-plugin/ddong-update)을 AAR 로 만들어 addons/ddong_update/bin/ 에 넣어요.
# 필요한 것: JDK 17 이상, 그래들 8.x, Android SDK (platforms;android-36)
#   ANDROID_HOME 또는 android-plugin/ddong-update/local.properties 의 sdk.dir 이 SDK 를 가리켜야 해요.
# 쓰는 법: GRADLE=/path/gradle tools/build_update_plugin.sh
set -euo pipefail
PROJ=$(cd "$(dirname "$0")/.." && pwd)
GRADLE=${GRADLE:-gradle}
cd "$PROJ/android-plugin/ddong-update"
"$GRADLE" -q assembleRelease --no-daemon
mkdir -p "$PROJ/addons/ddong_update/bin"
cp build/outputs/aar/ddong-update-release.aar "$PROJ/addons/ddong_update/bin/"
echo "만들었어요: addons/ddong_update/bin/ddong-update-release.aar"
