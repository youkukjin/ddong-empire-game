extends RefCounted
## 옷 별 그림 (입체 느낌: 면을 밝고 어둡게 나눈 5각 별 + 반짝 하이라이트).
## 별 5개까지 노란 별, 그 뒤 보라 별, 그 뒤 무지개 별로 바뀌어요 (2026-12-15 오빠 "별 5개 이후에는 다른별로").

const Remote := preload("res://scripts/remote_config.gd")

## 약한 똥도 별을 쌓으면 따라잡도록: 영웅 비교표(docs/character-damage-range.md 3장 "보정 반영 합": 쪼꼬미 1,930 · 뿌웅이 2,002 · 꽁꽁이 3,196 · 왕자 3,599 · 쌩쌩이 3,655 ·
## 우직돌 3,890 · 똥연 4,180 · 똥건 5,340)에서 기준 3,600보다 낮은 영웅은 별 효과를 더 키워요. 별 15개 피해 합이 약 +60%라 쪼꼬미·뿌웅이는 x1.6이면 기준 근처 [제안]
const HERO_BOOST := {"kid": 1.6, "gassy": 1.6, "icy": 1.1}


## 영웅의 별 효과 배수 (원격 star_weak_scale: 1 = 표 그대로, 0 = 모두 같게)
static func hero_boost(hid: String) -> float:
	return 1.0 + (float(HERO_BOOST.get(hid, 1.0)) - 1.0) * Remote.num("star_weak_scale")


const TIER_COLORS := [Color(1.0, 0.8, 0.2), Color(0.66, 0.4, 0.95), Color(1.0, 0.5, 0.5)]
const RAINBOW := [Color(1.0, 0.35, 0.35), Color(1.0, 0.7, 0.2), Color(1.0, 0.95, 0.35), Color(0.4, 0.85, 0.45), Color(0.35, 0.65, 1.0)]


## 별 총 개수 -> [단계 0~2, 그 단계에서 채운 별 1~5]
static func tier_of(stars: int) -> Array:
	return [maxi(stars - 1, 0) / 5, (maxi(stars - 1, 0) % 5) + 1]


## 단계 이름 (노란/보라/무지개)
static func tier_name(tier: int) -> String:
	return ["노란 별", "보라 별", "무지개 별"][clampi(tier, 0, 2)]


static func draw(ci: CanvasItem, c: Vector2, r: float, tier: int) -> void:
	var tips: Array = []
	var inner: Array = []
	for i in 5:
		var a := -PI / 2.0 + TAU * float(i) / 5.0
		tips.append(c + Vector2(cos(a), sin(a)) * r)
		var b := a + TAU / 10.0
		inner.append(c + Vector2(cos(b), sin(b)) * r * 0.46)
	var base: Color = TIER_COLORS[clampi(tier, 0, 2)]
	ci.draw_circle(c + Vector2(0, r * 0.12), r * 0.95, Color(0, 0, 0, 0.15))    # 그림자
	for i in 5:    # 뾰족한 팔 하나를 왼쪽 밝은 면·오른쪽 어두운 면으로 나눠요
		var tip: Vector2 = tips[i]
		var il: Vector2 = inner[(i + 4) % 5]
		var ir: Vector2 = inner[i]
		var col: Color = base if tier < 2 else RAINBOW[i]
		ci.draw_colored_polygon(PackedVector2Array([c, il, tip]), col.lightened(0.28))
		ci.draw_colored_polygon(PackedVector2Array([c, tip, ir]), col.darkened(0.18))
		ci.draw_polyline(PackedVector2Array([il, tip, ir]), col.darkened(0.55), maxf(r * 0.1, 1.5))
	ci.draw_circle(c + Vector2(-r * 0.2, -r * 0.25), r * 0.14, Color(1, 1, 1, 0.8))    # 반짝
