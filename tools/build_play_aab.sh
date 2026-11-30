#!/usr/bin/env bash
# 구글 플레이에 올릴 AAB를 만들어요. (2026-11-30부터 보상형 광고 때문에 그래들 빌드를 써요)
#
#   GODOT=/path/Godot_v4.7 UPLOAD_KS=/path/ddong-upload.p12 UPLOAD_KS_PASS=비밀번호 \
#   tools/build_play_aab.sh 출력.aab
#
# 버전 번호는 export_presets.cfg 의 version/code, version/name 을 써요.
# 플레이에 올릴 때마다 version/code 를 1씩 올려요 (플레이용은 100부터).
set -euo pipefail
OUT=${1:?출력 AAB 경로를 주세요}
: "${UPLOAD_KS:?업로드 열쇠}" "${UPLOAD_KS_PASS:?열쇠 비밀번호}"
KS="$UPLOAD_KS" KS_USER="${UPLOAD_KS_ALIAS:-upload}" KS_PASS="$UPLOAD_KS_PASS" \
  "$(dirname "$0")/build_android.sh" aab "$OUT"
