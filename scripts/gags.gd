extends RefCounted
## 개그 모음 (2026-12-06 주인님 "개그 요소 전부 다"): 대사와 칭호를 한곳에 모았어요.
## 원격 설정 switches.gags 를 끄면 개그 연출이 모두 사라져요 (기본 동작·대기 몸짓은 그대로).
## 대상 연령 초등 고학년: 만화풍 화장실 유머까지만. 글꼴에 없는 기호는 쓰지 않아요.
const Remote := preload("res://scripts/remote_config.gd")


static func on() -> bool:
	return Remote.on("gags")


## 영웅이 쓰러질 때 한마디 (영웅마다 쓰러지는 몸짓도 달라요: hero_models.gd Gag.lose)
const DEATH_LINES := {
	"kid": ["엉엉, 엄마~!", "새싹이 시들었어요..."],
	"runny": ["미끄러져 간다~!", "화장실이 급해서 간다~"],
	"gassy": ["뿌웅~ 날아간다~", "방귀 힘이 다 빠졌어요..."],
	"icy": ["와장창! 녹는다~", "팥빙수가 되었어요..."],
	"rock": ["쿠웅... 변비야...", "조각상이 되었어요..."],
	"prince": ["왕관아, 어디 가니~", "짐은... 잠깐 쉰다..."],
	"ddonggun": ["팔굽혀펴기... 하나 더...", "근육이... 쥐 났어..."],
	"ddongyeon": ["외계 본부, 응답하라~", "UFO가 나를 부른다~"],
}

## 레벨업 카드 고를 때 영웅의 한마디
const LEVEL_LINES := {
	"kid": ["쑥쑥 자란다!", "나 좀 컸나?", "새싹이 간질간질!"],
	"runny": ["힘이 콸콸 난다!", "더 빨리 달려야지!", "급한 일은 없어요!"],
	"gassy": ["힘이 뿡뿡 솟는다!", "방귀 파워 업!", "뿡, 뭘 고를까?"],
	"icy": ["얼음처럼 쿨하게!", "꽁꽁 힘을 모아요!", "머리가 띵~ 차가워!"],
	"rock": ["단단해지는 중이야.", "굴러서 고민 중...", "돌머리도 생각을 해요!"],
	"prince": ["에헴! 짐이 고르겠다!", "왕은 신중하다!", "왕관이 반짝반짝!"],
	"ddonggun": ["근육이 좋아한다!", "이건 득근이다!", "하나, 둘, 고른다!"],
	"ddongyeon": ["외계 두뇌 가동!", "삐리빅, 분석 중!", "별이 알려 주네!"],
}

## 보스가 나타난 뒤 한 번 더 외치는 말 (보스 고유 스킬과 어울리게: docs/boss-skills.md)
const BOSS_QUIPS := {
	"bat": ["삐이이~ 초음파 간다!", "내 귀는 코보다 예민해!"],
	"golem": ["쿵! 바위 한 판 갈까?", "변비 때문에 화났다!"],
	"wyrm": ["불 세 갈래, 주문하셨죠?", "화장실 줄 서는 중이야!"],
	"captain": ["돌격이다! 앞으로~!", "내 칼은 빠르다... 방귀보다!"],
	"demon": ["어둠의 십자가 간다!", "무서워서 방귀 뀌지 마라!"],
	"final": ["불꽃 별이 쏟아진다!", "이 몸이 똥 드래곤이다!"],
	"mutant": ["부글부글 거품 폭탄!", "내 거품을 건드리지 마!"],
	"octo": ["먹물 비가 내려요~", "다리가 여덟이라 바빠!"],
}

## 전설 옷 상자가 터질 때, 영웅이 놀라서
const SURPRISE_LINES := ["으앗! 이게 뭐야?!", "깜짝이야!", "상자가 터졌다!", "와아~ 번쩍번쩍!"]

## 졸개가 방귀에 맞고 모자가 날아갈 때
const HAT_LINES := ["내 모자!", "모자야~", "머리 시려워!"]


static func pick(arr: Array) -> String:
	return String(arr[randi() % arr.size()])


static func death_line(hero: String) -> String:
	return pick(DEATH_LINES.get(hero, DEATH_LINES.kid))


static func level_line(hero: String) -> String:
	return pick(LEVEL_LINES.get(hero, LEVEL_LINES.kid))


static func boss_quip(kind: String) -> String:
	if not BOSS_QUIPS.has(kind):
		return ""
	return pick(BOSS_QUIPS[kind])


static func with_commas(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" if n < 0 else "") + out


## 결과 창 웃긴 칭호. stats: farts 방귀 횟수, kills 처치 수, taken 받은 피해 합, time 초, level, cleared 대마왕을 잡았는지
## 조건에 맞는 것 중 위에서부터 둘까지 골라요 (아무것도 안 맞아도 하나는 꼭 나와요)
static func titles(stats: Dictionary) -> Array:
	var f := int(stats.get("farts", 0))
	var k := int(stats.get("kills", 0))
	var tk := int(round(float(stats.get("taken", 0.0))))
	var t := float(stats.get("time", 0.0))
	var lv := int(stats.get("level", 1))
	var out: Array = []
	if bool(stats.get("cleared", false)):
		out.append("똥 제국을 구한 위대한 똥")
	if tk <= 0 and t >= 60.0:
		out.append("한 대도 안 맞은 깔끔쟁이")
	if f >= 25:
		out.append("방귀 %s번 뀐 자" % with_commas(f))
	if k >= 800:
		out.append("똥 %s마리 쓸어버린 청소부" % with_commas(k))
	elif k >= 300:
		out.append("똥 %s마리 물리친 사냥꾼" % with_commas(k))
	if tk >= 1500:
		out.append("엉덩이로 %s 아픔 받은 맷집왕" % with_commas(tk))
	if lv >= 20:
		out.append("레벨 %d까지 쑥쑥 큰 똥나무" % lv)
	if t < 45.0:
		out.append("화장실 가다 쓰러진 급똥이")
	if t >= 240.0:
		out.append("끝까지 안 놓친 참을성 대장")
	if f >= 1 and f < 25:
		out.append("방귀 %d번 뀐 수줍은 똥" % f)
	if out.is_empty():
		out.append("씩씩한 똥 모험가")
	return out.slice(0, 2)
