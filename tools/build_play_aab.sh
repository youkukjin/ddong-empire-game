#!/usr/bin/env bash
# 구글 플레이에 올릴 AAB를 만들어요 (Godot 4.7, 그래들 없이).
#
# Godot는 그래들 빌드 없이는 AAB를 못 만들어서, 서명 안 한 릴리스 APK를 먼저 내보낸 뒤
# aapt2(프로토 형식 변환) + bundletool(build-bundle)로 AAB로 바꾸고 jarsigner로 업로드 열쇠 서명을 해요.
#
# 필요한 것: Godot 4.7 + 4.7 내보내기 템플릿, Java(keytool/jarsigner), bundletool-all.jar
#            (aapt2는 bundletool-all.jar 안에 들어 있어요)
# 편집기 설정의 Android SDK 경로에는 platform-tools/adb 와 build-tools/<버전>/apksigner 가 "있기만" 하면 돼요
# (서명 안 한 APK를 내보내서 실제로 쓰지는 않아요).
#
# 쓰는 법:
#   GODOT=/path/Godot_v4.7 BUNDLETOOL=/path/bundletool-all.jar \
#   UPLOAD_KS=/path/ddong-upload.p12 UPLOAD_KS_PASS=비밀번호 \
#   tools/build_play_aab.sh 출력.aab
#
# 버전 번호는 export_presets.cfg 의 version/code, version/name 을 써요.
# 플레이에 올릴 때마다 version/code 를 1씩 올려요 (플레이용은 100부터).
set -euo pipefail
OUT=${1:?출력 AAB 경로를 주세요}
OUT=$(realpath -m "$OUT")
: "${GODOT:?GODOT 경로}" "${BUNDLETOOL:?bundletool-all.jar 경로}" "${UPLOAD_KS:?업로드 열쇠}" "${UPLOAD_KS_PASS:?열쇠 비밀번호}"
ALIAS=${UPLOAD_KS_ALIAS:-upload}
PROJ=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"; [ -f "$WORK.preset" ] && mv "$WORK.preset" "$PROJ/export_presets.cfg"; [ -f "$WORK.hs" ] && mv "$WORK.hs" "$PROJ/scenes/survivor/hero_select.gd"; true' EXIT

# 1) 서명 안 한 릴리스 APK 내보내기
cp "$PROJ/export_presets.cfg" "$WORK.preset"
sed -i 's/^package\/signed=true/package\/signed=false/' "$PROJ/export_presets.cfg"
# 플레이용에는 시험용 비밀 버튼(똥전 가득)을 끄고 만들어요
HS="$PROJ/scenes/survivor/hero_select.gd"
if grep -q '^const CHEAT_COINS := true' "$HS"; then
  cp "$HS" "$WORK.hs" && sed -i 's/^const CHEAT_COINS := true/const CHEAT_COINS := false/' "$HS"
fi
"$GODOT" --headless --path "$PROJ" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$PROJ" --export-release "Android" "$WORK/app.apk"
mv "$WORK.preset" "$PROJ/export_presets.cfg"
[ -f "$WORK.hs" ] && mv "$WORK.hs" "$HS"

# Godot 4.7 비그래들 내보내기가 themed_icon.xml 을 빠뜨려서 템플릿에서 다시 넣어요
TPL="$HOME/.local/share/godot/export_templates/4.7.stable/android_release.apk"
if ! unzip -l "$WORK/app.apk" | grep -q 'mipmap-anydpi-v26/themed_icon.xml'; then
  (cd "$WORK" && unzip -q "$TPL" res/mipmap-anydpi-v26/themed_icon.xml && zip -q app.apk res/mipmap-anydpi-v26/themed_icon.xml)
fi

# 2) aapt2로 프로토 형식 변환
AAPT2_DIR="$WORK/aapt2"
mkdir -p "$AAPT2_DIR" && (cd "$AAPT2_DIR" && unzip -q "$BUNDLETOOL" linux/aapt2 && chmod +x linux/aapt2)
"$AAPT2_DIR/linux/aapt2" convert --output-format proto -o "$WORK/proto.apk" "$WORK/app.apk"

# 3) bundletool 모듈 모양으로 다시 담기
B="$WORK/base"
mkdir -p "$B/x" "$B/manifest" "$B/dex" "$B/root"
(cd "$B/x" && unzip -q "$WORK/proto.apk")
mv "$B/x/AndroidManifest.xml" "$B/manifest/"
mv "$B/x/resources.pb" "$B/"
mv "$B/x/res" "$B/x/lib" "$B/x/assets" "$B/"
mv "$B/x/"*.dex "$B/dex/"
rm -f "$B/x/META-INF/"*.SF "$B/x/META-INF/"*.RSA "$B/x/META-INF/MANIFEST.MF"
(cd "$B/x" && cp -r . "$B/root/")
rm -rf "$B/x"
(cd "$B" && zip -qr -D "$WORK/base.zip" .)
java -jar "$BUNDLETOOL" build-bundle --modules="$WORK/base.zip" --output="$WORK/app.aab" --overwrite

# 4) 업로드 열쇠로 서명
jarsigner -sigalg SHA256withRSA -digestalg SHA-256 -keystore "$UPLOAD_KS" -storepass "$UPLOAD_KS_PASS" "$WORK/app.aab" "$ALIAS"
java -jar "$BUNDLETOOL" validate --bundle="$WORK/app.aab" >/dev/null
cp "$WORK/app.aab" "$OUT"
echo "만들었어요: $OUT"
