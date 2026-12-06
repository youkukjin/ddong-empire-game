#!/usr/bin/env bash
# 안드로이드 APK(폰 시험용)나 AAB(구글 플레이용)를 그래들 빌드로 만들어요 (Godot 4.7).
# 보상형 광고 플러그인(addons/ddong_admob)이 애드몹 SDK를 넣으려면 그래들 빌드가 꼭 필요해요.
#
# 필요한 것: Godot 4.7 + 4.7 내보내기 템플릿, JDK 17 이상, Android SDK
#   (platforms;android-36, build-tools;36.1.0, ndk;29.0.14206865 - 템플릿 config.gradle 과 같게)
#   편집기 설정의 Android SDK 경로가 그 SDK를 가리켜야 해요.
#
# 쓰는 법:
#   GODOT=/path/Godot_v4.7 KS=/path/열쇠.p12 KS_USER=별칭 KS_PASS=비밀번호 \
#   tools/build_android.sh apk|aab 출력파일 [versionCode] [versionName]
#
#   versionCode/versionName 을 주면 이번 빌드에만 써요 (export_presets.cfg 는 그대로 남아요).
#   GRADLE_DIST_URL 을 주면 그래들 래퍼가 그 주소에서 그래들을 받아요 (services.gradle.org 가 막힌 곳용).
set -euo pipefail
KIND=${1:?apk 또는 aab}
OUT=$(realpath -m "${2:?출력 경로}")
VCODE=${3:-}
VNAME=${4:-}
: "${GODOT:?GODOT 경로}" "${KS:?서명 열쇠}" "${KS_USER:?열쇠 별칭}" "${KS_PASS:?열쇠 비밀번호}"
PROJ=$(cd "$(dirname "$0")/.." && pwd)
VER=4.7.stable
TPL_DIR="${GODOT_TEMPLATES:-$HOME/.local/share/godot/export_templates/$VER}"
PRESET="$PROJ/export_presets.cfg"
HS="$PROJ/scenes/survivor/hero_select.gd"
AV="$PROJ/scripts/app_version.gd"
BAK=$(mktemp -d)
cp "$PRESET" "$BAK/preset"; cp "$HS" "$BAK/hs"; cp "$AV" "$BAK/av"
trap 'cp "$BAK/preset" "$PRESET"; cp "$BAK/hs" "$HS"; cp "$BAK/av" "$AV"; rm -rf "$BAK"' EXIT

# 1) 그래들 빌드 템플릿 (android/ 는 저장소에 넣지 않아요)
if [ "$(cat "$PROJ/android/.build_version" 2>/dev/null)" != "$VER" ]; then
  rm -rf "$PROJ/android"
  mkdir -p "$PROJ/android/build"
  unzip -qo "$TPL_DIR/android_source.zip" -d "$PROJ/android/build"
  printf %s "$VER" > "$PROJ/android/.build_version"
  touch "$PROJ/android/build/.gdignore"
fi
if [ -n "${GRADLE_DIST_URL:-}" ]; then
  sed -i "s#^distributionUrl=.*#distributionUrl=${GRADLE_DIST_URL//:/\\:}#" "$PROJ/android/build/gradle/wrapper/gradle-wrapper.properties"
fi

# 2) 이번 빌드에만 쓰는 설정
if [ "$KIND" = aab ]; then
  sed -i 's/^gradle_build\/export_format=.*/gradle_build\/export_format=1/' "$PRESET"
  # 플레이용에는 시험용 비밀 버튼(똥전 가득)을 꺼요
  sed -i 's/^const CHEAT_COINS := true/const CHEAT_COINS := false/' "$HS"
else
  sed -i 's/^gradle_build\/export_format=.*/gradle_build\/export_format=0/' "$PRESET"
fi
[ -n "$VCODE" ] && sed -i "s/^version\/code=.*/version\/code=$VCODE/" "$PRESET"
[ -n "$VNAME" ] && sed -i "s/^version\/name=.*/version\/name=\"$VNAME\"/" "$PRESET"
# 앱 안의 버전 번호(업데이트 확인용)를 이번 빌드의 versionCode 와 같게
CODE=$(sed -n 's/^version\/code=//p' "$PRESET" | head -1)
sed -i "s/^const VERSION_CODE := .*/const VERSION_CODE := $CODE/" "$AV"
NAME=$(sed -n 's/^version\/name="\(.*\)"/\1/p' "$PRESET" | head -1)
sed -i "s/^const VERSION_NAME := .*/const VERSION_NAME := \"$NAME\"/" "$AV"

# 3) 내보내기 (열쇠는 환경 변수로만 넘겨요: 저장소에 남지 않아요)
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KS"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$KS_USER"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$KS_PASS"
"$GODOT" --headless --path "$PROJ" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$PROJ" --export-release "Android" "$OUT"
[ -s "$OUT" ] || { echo "만들지 못했어요" >&2; exit 1; }
echo "만들었어요: $OUT"
