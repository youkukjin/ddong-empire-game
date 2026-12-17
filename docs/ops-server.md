# 운영 서버 하나로 합치기 (2026-12-17)
순위표·쿠폰·통계·운영 화면을 **Apps Script 프로젝트 하나, 웹앱 주소 하나**로 합친 코드: `tools/ops-server/Code.gs` (옛 `tools/rank-server`·`coupon-server`·`stats-server`를 모듈로 감싼 것. 옛 폴더는 참고용으로 남김).

## 주소
- `?action=submit|top|reward` 순위표, `?action=redeem` 쿠폰, `?action=stats` 통계 → 게임이 부름.
- 주소 그대로 열면 운영 화면(통계·광고·도구), `?page=coupon` 쿠폰 운영 화면. 비밀번호는 `PASSWORD` 하나를 같이 써요.

## 붙이는 곳
**순위표 프로젝트**(시트에 붙은 것, 배포 ID `AKfycbzgum5Se…`)에 통째로 붙여 넣어요. 그러면 순위표 주소가 바뀌지 않아요.
- 맨 위 `PASSWORD`: `__PASSWORD__` → 비밀번호.
- `STATS_SHEET_ID`: 예전 통계 시트 주소의 `/d/` 와 `/edit` 사이 글자를 넣으면 예전 통계가 그대로 이어져요. 비우면 이 시트에 새로 모아요.
- 배포는 [배포 관리 → 연필 → **새 버전**].

## 알아둘 것
- 쿠폰 목록과 사용 기록은 옛 쿠폰 프로젝트의 스크립트 속성에 있어서 옮겨지지 않아요. 합친 뒤 쿠폰을 새로 만들어요.
- 합친 코드를 배포하고 순위표·통계가 되는 걸 확인한 뒤 `config/remote_config.json`의 `coupon_url`·`stats_url`을 순위표 주소(`rank_url`과 같은 값)로 바꿨어요(2026-12-17, 세 값이 모두 같아요).
