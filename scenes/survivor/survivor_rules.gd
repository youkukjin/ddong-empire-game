extends RefCounted
## 서바이버 모드 규칙 (제안: 원작에 없는 놀이 방식이에요).
## 똥 왕자는 알아서 공격하고, 플레이어는 움직이기만 해요. 몰려오는 적을 물리치면 똥 구슬이 떨어지고,
## 구슬을 모아 레벨업하면 카드 3장 중 1장을 골라 강해져요. 5분에 중간 보스, 10분에 무대 보스.
## 좌표: 넓은 마당 위 픽셀 단위 (왕자가 화면 가운데). 화면 그림과 3D는 이 숫자를 따라 그려요.
## 숫자는 처음 정한 값이라 해보고 고쳐요.

const Skins := preload("res://scripts/skins.gd")
const Gags := preload("res://scripts/gags.gd")
const Combos := preload("res://scripts/combos.gd")
const StarBadge := preload("res://scripts/star_badge.gd")
const Remote := preload("res://scripts/remote_config.gd")
const CollBonus := preload("res://scripts/collection_bonus.gd")
const UserLevel := preload("res://scripts/user_level.gd")    # 원격 설정 (자잘한 숫자 조정)

const ARENA := 4000.0                 # 마당 한 변 (가운데가 0,0). 둘레는 성벽이에요
const HERO_SPEED := 240.0
const HERO_HP := 100.0
const HERO_RADIUS := 26.0
const HURT_INVULN := 0.8
const REGEN := 0.3                    # 1초에 체력 회복
const MAGNET := 140.0                 # 구슬을 끌어오는 거리
const ENEMY_CAP := 150
const MID_BOSS_TIME := 120.0          # 두 번째 중간 보스 시간
const BOSS_TIME := 300.0
## 2026-12-06 주인님 "일반모드 보스들 더 강하게, 6장부터는 더 강하게": 무대별 보스(중간 보스·대마왕) 체력 배수 [제안]
## 무대 1~5는 약간(1.15~1.35), 6부터 단계가 확 올라요. 원격 boss_stage_mult 로 한꺼번에 조절
const STAGE_BOSS_HP := [1.15, 1.2, 1.25, 1.3, 1.35, 2.0, 2.4, 2.8, 3.2, 3.6]
## 보스 공격력 배수 (1~5는 +5~15%, 6부터 +30~70%) [제안]
## 2026-12-11 주인님 "쪼꼬미 Lv23로 10장 깼네" : 무대 7~10 졸개(보스 아님) 체력·공격 추가 배수 [제안]. 원격 minion_stage_mult 가 (표값-1)에 곱해져요(0이면 끔, 1이면 표 그대로)
const STAGE_MINION_MULT := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.15, 1.25, 1.35, 1.5]
const STAGE_BOSS_DMG := [1.05, 1.08, 1.1, 1.12, 1.15, 1.3, 1.4, 1.5, 1.6, 1.7]
## 똥 폭풍(가만히 있어도 체력이 줄어요)은 7분부터 (2026-11-30 사용자: "폭풍은 7분 부터 나오게 하고", 예전엔 8분)
## 시작 시각은 원격 설정 storm_start_min 으로도 바꿀 수 있어요 (기본 7분)
static func storm_time() -> float:
	return Remote.num("storm_start_min") * 60.0


## 지금 폭풍 단계 (0 = 아직, 1~3). 6분 1단계, 7분 2단계, 8분 3단계 (2026-12-04 사용자)
static func storm_stage_at(t: float) -> int:
	var d := t - storm_time()
	if d < 0.0:
		return 0
	return mini(3, 1 + int(d / (Remote.num("storm_step_min") * 60.0)))


## 폭풍 피해 (1초에 최대 체력 비율). 3단계부터는 단계 간격마다 25%씩 더 세져요
static func storm_rate_at(t: float, late_off := false) -> float:
	var s := storm_stage_at(t)
	if s == 0:
		return 0.0
	var r: float = Remote.num("storm_dmg%d" % s) / 100.0
	if s == 3:
		var step := Remote.num("storm_step_min") * 60.0
		r *= 1.0 + 0.25 * maxf(t - storm_time() - 2.0 * step, 0.0) / step
		# 2026-12-06 주인님 "폭풍3단계도 9분부터는 더강해져": 9분부터 피해가 한 단계 더 세져요 (원격 storm_late_min·storm_late_mult)
		# 2026-12-14 오빠 "일반 모드에선 갑자기 강해지는 거 빼자": 일반 난이도는 이 점프를 빼요 (원격 normal_late_off 1)
		if t >= Remote.num("storm_late_min") * 60.0 and not late_off:
			r *= Remote.num("storm_late_mult")
	return r


## 탑 똥폭풍 [제안: 2026-12-14 "첫층은 그대로, 한 층 올라가면 1단계, 3단계까지"]: 1층 없음, 2층 1단계, 3층 2단계, 4층부터 3단계 유지. 원격 tower_storm 0이면 끔
func tower_storm_stage() -> int:
	if not tower or Remote.num("tower_storm") < 0.5:
		return 0
	return clampi(tower_floor - 1, 0, 3)


## 탑 폭풍 피해 (1초에 최대 체력 비율): 일반 폭풍 단계 표 × 원격 tower_storm_mult (기본 0.4, 층이 짧아서 약하게)
func tower_storm_rate() -> float:
	var s := tower_storm_stage()
	if s == 0:
		return 0.0
	return Remote.num("storm_dmg%d" % s) / 100.0 * Remote.num("tower_storm_mult")


## 화면에 보여 줄 폭풍 시작 시각 (예: "7분", "7분 30초")
static func storm_label() -> String:
	var t := int(round(storm_time()))
	return "%d분" % (t / 60) if t % 60 == 0 else "%d분 %d초" % [t / 60, t % 60]
## 아이템 똥 나오는 확률 배수 (2026-11-29 사용자: "아이템 나오는거 10%만 상승")
const ITEM_RATE := 1.1
## 중간 보스는 1분마다 한 마리씩, 5분에는 대마왕 (2026-11-28 사용자: "중간 보스는 1분마다 한 마리씩", "5분 뒤에는 중간 보스 안 나오게").
## 1분 박쥐, 2분 골렘, 3분 드래곤, 4분 무사 대장, 5분 대마왕. 모습과 이름은 무대마다 달라요(STAGE_BOSSES).
const MID_BOSSES := [
	[60.0, "bat"],
	[120.0, "golem"],
	[180.0, "wyrm"],
	[240.0, "captain"],
]
## 무대마다 그 무대에 어울리는 중간 보스 (2026-11-28 사용자: "중간 보스들도 각 챕터마다 컨셉에 맞추고").
## [이름, 나올 때 한마디, 몸 색]
const STAGE_BOSSES := [
	{"bat": ["똥 박쥐 왕", "똥 박쥐 왕: 킁킁, 냄새 맡고 왔다!", Color(0.42, 0.22, 0.5)],
		"golem": ["바위 똥 골렘", "바위 똥 골렘: 쿵... 나 변비야...", Color(0.55, 0.52, 0.5)],
		"wyrm": ["꼬마 보라 드래곤", "꼬마 보라 드래곤: 화장실 어디야!!", Color(0.55, 0.3, 0.85)],
		"captain": ["똥 무사 대장", "똥 무사 대장: 성문은 내가 지킨다!", Color(0.56, 0.33, 0.15)]},
	{"bat": ["방귀 나방", "방귀 나방: 팔랑팔랑~ 뿡!", Color(0.55, 0.75, 0.3)],
		"golem": ["이끼 그루터기", "이끼 그루터기: 뿌리째 뽑혀 왔다!", Color(0.35, 0.5, 0.2)],
		"wyrm": ["독버섯 지렁이", "독버섯 지렁이: 꿈틀꿈틀 냄새 공격!", Color(0.85, 0.25, 0.3)],
		"captain": ["숲 도깨비 대장", "숲 도깨비 대장: 내 숲에서 뀌지 마!", Color(0.3, 0.45, 0.18)]},
	{"bat": ["고드름 박쥐", "고드름 박쥐: 에취! 이빨이 시려!", Color(0.6, 0.85, 1.0)],
		"golem": ["얼음 똥 골렘", "얼음 똥 골렘: 꽁꽁... 엉덩이가 붙었어...", Color(0.7, 0.9, 1.0)],
		"wyrm": ["눈보라 드래곤", "눈보라 드래곤: 후우우~ 얼려 주마!", Color(0.85, 0.95, 1.0)],
		"captain": ["눈사람 대장", "눈사람 대장: 내 코 당근 내놔!", Color(0.95, 0.97, 1.0)]},
	{"bat": ["불똥 박쥐", "불똥 박쥐: 앗 뜨거, 앗 뜨거!", Color(1.0, 0.45, 0.15)],
		"golem": ["용암 똥 골렘", "용암 똥 골렘: 부글부글 화났다!", Color(0.55, 0.15, 0.08)],
		"wyrm": ["불꽃 드래곤", "불꽃 드래곤: 매운 거 먹었다! 화르르!", Color(1.0, 0.3, 0.1)],
		"captain": ["화산 무사 대장", "화산 무사 대장: 뜨거운 맛을 보여 주마!", Color(0.35, 0.1, 0.08)]},
	{"bat": ["보라 가시 박쥐", "보라 가시 박쥐: 끼익! 보물 냄새다!", Color(0.6, 0.3, 0.8)],
		"golem": ["보석 똥 골렘", "보석 똥 골렘: 반짝반짝... 내 보석 건드리지 마!", Color(0.5, 0.4, 0.75)],
		"wyrm": ["아기 가시 드래곤", "아기 가시 드래곤: 엄마 드래곤한테 이를 거야!", Color(0.55, 0.25, 0.85)],
		"captain": ["드래곤 기사 대장", "드래곤 기사 대장: 본거지는 한 발짝도 못 들어온다!", Color(0.3, 0.18, 0.45)]},
	# 6번 무대 드래곤 재도전 둥지 (2026-11-30 주인님 "7장까지 추가", 원작 6장 재도전·2차 보스). 중간 보스 이름과 대사는 제안.
	# "demon" 자리에는 대마왕 대신 더 세진 똥 드래곤이 나와요 (원작 6장)
	{"bat": ["둥지 지킴이 박쥐", "둥지 지킴이 박쥐: 드래곤 님 둥지에 오지 마!", Color(0.45, 0.3, 0.6)],
		"golem": ["나뭇가지 똥 골렘", "나뭇가지 똥 골렘: 우지끈... 둥지 수리 중이야!", Color(0.5, 0.36, 0.22)],
		"wyrm": ["꼬마 드래곤 형님", "꼬마 드래곤 형님: 동생 울린 게 너지!", Color(0.45, 0.22, 0.8)],
		"captain": ["드래곤 근위대장", "드래곤 근위대장: 일주일 동안 나도 연습했다!", Color(0.28, 0.15, 0.42)],
		"demon": ["더 세진 똥 드래곤", "", Color(0, 0, 0, 0)]},
	# 7번 무대 똥의 신 제단 (원작 7장 각성과 결말). 마지막 똥 드래곤을 물리치면 똥의 신으로 각성해요.
	{"bat": ["황금 박쥐", "황금 박쥐: 반짝반짝 눈부셔!", Color(1.0, 0.78, 0.25)],
		"golem": ["황금 똥 골렘", "황금 똥 골렘: 나는 제단을 지키는 똥이다!", Color(0.85, 0.65, 0.2)],
		"wyrm": ["그림자 드래곤", "그림자 드래곤: 빛이 너무 밝아! 눈부셔!", Color(0.25, 0.15, 0.35)],
		"captain": ["제단 수호 대장", "제단 수호 대장: 똥의 신이 되려면 나를 넘어라!", Color(0.6, 0.45, 0.15)],
		"demon": ["마지막 똥 드래곤", "", Color(0, 0, 0, 0)]},
	# 2026-12-01 주인님 "10장까지 만들어줘", "이야기책에서 벗어나도됨" → 무대 8·9·10 (모두 제안: 각성 뒤 똥 제국에 온 새 위협)
	# 8번 뭉게뭉게 구름 왕국: 하늘 위 구름 나라. 5분 보스는 천둥 방귀 대마왕 (대마왕 모습 + 구름 색)
	{"bat": ["번개 박쥐", "번개 박쥐: 찌릿찌릿! 머리카락 다 선다!", Color(1.0, 0.85, 0.2)],
		"golem": ["솜사탕 구름 골렘", "솜사탕 구름 골렘: 폭신폭신... 먹지 마!", Color(1.0, 0.75, 0.88)],
		"wyrm": ["무지개 드래곤", "무지개 드래곤: 일곱 빛깔 방귀 받아라!", Color(0.45, 0.75, 1.0)],
		"captain": ["바람 무사 대장", "바람 무사 대장: 휘이잉~ 날려 버리겠다!", Color(0.6, 0.72, 0.9)],
		"demon": ["천둥 방귀 대마왕", "", Color(0.36, 0.4, 0.6)]},
	# 9번 반짝반짝 우주 똥별: 우주에서 온 외계 똥들. 5분 보스는 외계 똥 대마왕 (초록 몸 + 더듬이)
	{"bat": ["별똥별 박쥐", "별똥별 박쥐: 슈웅~ 소원 들어줄까? 아니 안 들어줘!", Color(0.95, 0.9, 0.45)],
		"golem": ["운석 똥 골렘", "운석 똥 골렘: 쿠웅! 하늘에서 떨어졌다!", Color(0.45, 0.4, 0.42)],
		"wyrm": ["은하수 드래곤", "은하수 드래곤: 반짝반짝 별가루 브레스!", Color(0.35, 0.3, 0.85)],
		"captain": ["외계 무사 대장", "외계 무사 대장: 삐빅! 지구 똥 발견!", Color(0.4, 0.8, 0.45)],
		"demon": ["외계 똥 대마왕", "", Color(0.42, 0.75, 0.38)]},
	# 10번 거꾸로 그림자 제국: 똥 제국의 그림자 세계. 5분 보스는 그림자 똥 드래곤 (가장 셈)
	{"bat": ["그림자 박쥐", "그림자 박쥐: 깜깜한 게 좋아~ 불 꺼!", Color(0.25, 0.2, 0.3)],
		"golem": ["거울 똥 골렘", "거울 똥 골렘: 너랑 똑같이 생겼지? 메롱!", Color(0.7, 0.72, 0.82)],
		"wyrm": ["그림자 꼬마 드래곤", "그림자 꼬마 드래곤: 형님 오시기 전에 혼내 줄게!", Color(0.3, 0.15, 0.45)],
		"captain": ["그림자 무사 대장", "그림자 무사 대장: 거꾸로 제국에 온 걸 환영한다!", Color(0.2, 0.16, 0.26)],
		"demon": ["그림자 똥 드래곤", "", Color(0.24, 0.18, 0.32)]},
]
const BOSS_NAMES := {"bat": "똥 박쥐 왕", "captain": "똥 무사 대장", "golem": "바위 똥 골렘", "wyrm": "꼬마 보라 드래곤", "demon": "똥 대마왕", "mutant": "돌연변이 똥드래곤", "octo": "먹물 똥문어"}


## 도감 칸 id (2026-12-13 [제안]): 졸개는 종류, 중간·마지막 보스는 무대 번호+종류, 레이드 보스는 종류
func codex_id(kind: String) -> String:
	if RAID_BOSSES.has(kind):
		return "r_" + kind
	if kind in ["bat", "golem", "wyrm", "captain", "demon"]:
		return "b%d_%s" % [stage, kind]
	return "m_" + kind


## 이 무대의 보스 이름
func boss_name(kind: String) -> String:
	if RAID_BOSSES.has(kind) and raid:
		return Remote.raid_name(kind, String(BOSS_NAMES[kind]))
	var sb: Dictionary = STAGE_BOSSES[stage]
	if sb.has(kind):
		return String(sb[kind][0])
	return String(BOSS_NAMES.get(kind, "보스"))


## 이 무대의 보스 몸 색 (없으면 투명 = 원래 색)
func boss_color(kind: String) -> Color:
	var sb: Dictionary = STAGE_BOSSES[stage]
	if sb.has(kind):
		return sb[kind][2]
	return Color(0, 0, 0, 0)


const ENDLESS_EVERY := 45.0           # 무한 모드에서 중간 보스가 다시 오는 간격
const SPIN_TIME := 0.8                # 방귀 맞은 졸개가 뱅글 도는 시간 (그림만)
const GOD_TIME := 5.0                # 각성은 짧게 (2026-11-29 사용자: "각성하니까 너무 세지고 렙업도 많이 해")
const GOD_KILLS := 400                # 각성 게이지가 차는 처치 수
const MAX_WEAPONS := 6
const MAX_LEVEL := 5

const MAX_PASSIVES := 6

## 무기 12개. pair: 이 무기가 Lv5이고 짝 능력치를 가지면 진화 카드가 나와요.
const WEAPONS := {
	"sword": {"name": "검", "desc": "앞을 반달 모양으로 베어요", "pair": "dumbbell", "evo": "천둥 대검", "evo_desc": "사방을 크게 베고 번개가 쳐요"},
	"chain": {"name": "사슬 철퇴", "desc": "왕자 둘레를 철퇴가 빙글빙글 돌아요. 닿은 적에게 피해를 줘요", "pair": "swift", "evo": "회오리 철퇴", "evo_desc": "철퇴 5개가 아주 빠르게 돌아요"},
	"fist": {"name": "근육 주먹", "desc": "가끔 땅을 쾅! 둘레를 밀어내요", "pair": "heart", "evo": "거인 주먹", "evo_desc": "더 넓게 쾅! 적이 잠깐 멈춰요"},
	"bomb": {"name": "똥폭탄", "desc": "가까운 적에게 던지면 펑!", "pair": "power", "evo": "똥화산", "evo_desc": "폭탄이 비처럼 쏟아져요"},
	"flies": {"name": "똥파리 떼", "desc": "알아서 적을 찾아가 물어요", "pair": "magnet", "evo": "말벌 군단", "evo_desc": "파리 16마리가 세게 쏘아요"},
	"beam": {"name": "보라 광선", "desc": "가까운 적 쪽으로 쭉 뻗어 꿰뚫어요", "pair": "crown", "evo": "무지개 광선", "evo_desc": "광선이 빙글 돌며 사방을 쏴요"},
	"boomerang": {"name": "똥 부메랑", "desc": "던지면 날아갔다 돌아와요", "pair": "luck", "evo": "황금 부메랑", "evo_desc": "커다란 부메랑 여러 개"},
	"cloud": {"name": "방귀 구름", "desc": "둘레의 적이 계속 아파하고 느려져요", "pair": "milk", "evo": "방귀 폭풍", "evo_desc": "구름이 훨씬 크고 독해져요"},
	"lightning": {"name": "번개 똥", "desc": "하늘에서 번개가 적에게 떨어져요", "pair": "book", "evo": "천둥 폭풍", "evo_desc": "번개가 한꺼번에 우르르"},
	"thorns": {"name": "가시 갑옷", "desc": "부딪힌 적을 찌르고, 맞으면 가시가 튀어요", "pair": "armor", "evo": "드래곤 비늘", "evo_desc": "가시가 두 배, 받는 피해 줄어요"},
	"puddle": {"name": "똥 웅덩이", "desc": "웅덩이에 들어온 적이 느려지고 아파요", "pair": "cape", "evo": "똥 늪", "evo_desc": "커다란 늪이 왕자를 따라와요"},
	"ice": {"name": "얼음 똥", "desc": "사방으로 얼음 조각을 쏴서 얼려요", "pair": "crown", "evo": "눈보라", "evo_desc": "얼음 조각이 많아지고 꽁꽁 얼려요"},
	# ---- 똥마다 하나뿐인 새 스킬 (2026-11-28 사용자: "각 똥의 특성에 맞게 정리하고 새로운 스킬을 만들어")
	"marbles": {"name": "알록달록 구슬", "desc": "구슬을 사방으로 쏴요, 적을 뚫고 지나가요", "pair": "luck", "evo": "무지개 구슬비", "evo_desc": "구슬이 두 배, 더 세게 튕겨요"},
	"slingshot": {"name": "똥 새총", "desc": "가장 가까운 적을 딱! 아주 세게 맞혀요", "pair": "power", "evo": "황금 새총", "evo_desc": "한 번에 세 발씩, 맞으면 펑!"},
	"banana": {"name": "바나나 껍질", "desc": "적 발밑에 휙! 밟으면 꽈당 뒤로 날아가요", "pair": "swift", "evo": "바나나 폭풍", "evo_desc": "껍질이 잔뜩, 꽈당한 적이 옆 적까지 쾅"},
	"spray": {"name": "설사 분수", "desc": "뒤로 주르륵 뿜어서 쫓아오는 적을 맞혀요", "pair": "milk", "evo": "설사 대폭포", "evo_desc": "사방으로 콸콸 뿜어요"},
	"stink": {"name": "방귀 폭발", "desc": "몸에서 뿌웅! 둘레 적을 멀리 날려요", "pair": "cape", "evo": "방귀 화산", "evo_desc": "더 크고 더 자주 터져요"},
	"mine": {"name": "냄새 지뢰", "desc": "땅에 냄새 지뢰, 밟으면 뻥!", "pair": "power", "evo": "똥 지뢰밭", "evo_desc": "지뢰가 잔뜩, 크게 터져요"},
	"snowball": {"name": "눈덩이 굴리기", "desc": "눈덩이가 굴러가며 점점 커져요", "pair": "crown", "evo": "눈사태", "evo_desc": "커다란 눈덩이가 여러 개"},
	"frost": {"name": "꽁꽁 파동", "desc": "둘레 적을 잠깐 꽁꽁 얼려요", "pair": "book", "evo": "얼음 왕국", "evo_desc": "더 넓게, 더 오래 얼려요"},
	"boulder": {"name": "굴러가는 바위", "desc": "커다란 바위가 데굴데굴 다 밀어버려요", "pair": "heart", "evo": "산사태", "evo_desc": "바위가 세 개씩 굴러가요"},
	"quake": {"name": "쿵쿵 지진", "desc": "적 밑에서 땅이 쿵! 솟아올라요", "pair": "armor", "evo": "대지진", "evo_desc": "더 많이, 더 세게 쿵쿵"},
	# ---- 똥마다 6개 모두 그 똥만의 스킬 (2026-11-29 사용자: "캐릭터마다 스킬트리가 비슷해, 전혀 색다르게 각각 개성에 맞게")
	# 꼬마 똥: 장난감과 놀이
	"plane": {"name": "종이비행기", "desc": "여러 적에게 슝슝 날아가 꽂혀요", "pair": "book", "evo": "종이 편대", "evo_desc": "비행기가 잔뜩, 꿰뚫고 날아가요"},
	"squirt": {"name": "물총 놀이", "desc": "앞으로 물을 쏴쏴 빠르게 쏴요", "pair": "magnet", "evo": "소방차 물대포", "evo_desc": "물줄기가 굵고 길어져요"},
	"candy": {"name": "사탕 폭탄", "desc": "알록달록 사탕이 적 위에서 팡!", "pair": "cape", "evo": "사탕 비", "evo_desc": "사탕이 비처럼 팡팡팡"},
	"rope": {"name": "줄넘기", "desc": "휙휙! 둘레를 줄로 후려쳐요", "pair": "heart", "evo": "쌩쌩 이단뛰기", "evo_desc": "더 넓게, 더 자주 휙휙"},
	# 설사 똥: 물과 화장실
	"flush": {"name": "변기 물 내림", "desc": "쏴아! 적들을 소용돌이로 빨아들여요", "pair": "book", "evo": "대왕 변기", "evo_desc": "더 넓게 빨아들이고 세게 쏴아"},
	"slide": {"name": "부글 설사길", "desc": "지나간 길에 설사, 밟은 적은 설사가 묻어 계속 아파요", "pair": "luck", "evo": "설사 늪", "evo_desc": "길이 넓고 오래, 묻은 설사가 더 아파요"},
	"plunger": {"name": "뚫어뻥 발사", "desc": "뽁! 맞은 적을 내 쪽으로 끌어와요", "pair": "magnet", "evo": "황금 뚫어뻥", "evo_desc": "세 발씩, 맞으면 쾅"},
	"geyser": {"name": "설사 간헐천", "desc": "적 밑에서 설사가 철퍽! 솟아요", "pair": "heart", "evo": "설사 대분출", "evo_desc": "여러 곳에서 크게 솟아요"},
	# 방귀 똥: 냄새와 가스
	"gasball": {"name": "방귀 풍선", "desc": "둥둥 떠가다 닿으면 뻥 터져요", "pair": "magnet", "evo": "방귀 열기구", "evo_desc": "커다란 풍선이 여러 개"},
	"twister": {"name": "방귀 회오리", "desc": "커다란 회오리가 천천히 쓸고 가요", "pair": "milk", "evo": "냄새 태풍", "evo_desc": "회오리가 커지고 여러 개"},
	"bombard": {"name": "냄새 폭격", "desc": "하늘에서 방귀탄이 뿡뿡 떨어져요", "pair": "book", "evo": "방귀 융단폭격", "evo_desc": "더 많이 떨어져요"},
	"beans": {"name": "콩알탄", "desc": "콩알을 부채꼴로 와르르 쏴요", "pair": "heart", "evo": "콩 기관총", "evo_desc": "콩알이 두 배"},
	# 얼음 똥: 얼음과 눈
	"icicle": {"name": "고드름 비", "desc": "하늘에서 고드름이 쨍! 꽂혀 얼려요", "pair": "luck", "evo": "고드름 폭풍", "evo_desc": "고드름이 잔뜩, 꽁꽁"},
	"shard": {"name": "얼음 송곳", "desc": "네 방향으로 얼음 송곳이 꿰뚫어요", "pair": "dumbbell", "evo": "얼음 별", "evo_desc": "여덟 방향으로 쏴요"},
	"blizzard": {"name": "눈보라", "desc": "눈송이가 빙글빙글 퍼져 나가요", "pair": "magnet", "evo": "대설", "evo_desc": "눈송이가 두 배"},
	"iceway": {"name": "꽁꽁 빙판길", "desc": "지나간 길이 얼어서 적이 꽁꽁", "pair": "armor", "evo": "얼음 궁전", "evo_desc": "빙판이 넓고 오래 남아요"},
	# 돌 똥: 바위와 땅
	"gravel": {"name": "자갈 던지기", "desc": "가까운 적에게 자갈을 퍽퍽", "pair": "power", "evo": "자갈 폭풍", "evo_desc": "자갈이 다섯 개씩"},
	"stomp": {"name": "쿵쾅 발구르기", "desc": "쿵쾅! 둘레 적을 멀리 밀어내요", "pair": "dumbbell", "evo": "거인 발구르기", "evo_desc": "더 넓게, 잠깐 기절"},
	"spikes": {"name": "돌가시 길", "desc": "앞으로 돌가시가 뾰족뾰족 솟아요", "pair": "cape", "evo": "돌가시 산맥", "evo_desc": "세 줄로 솟아요"},
	# 똥건 [제안] 2026-12-02 아드님 그림. 근접 몸통. docs/character-ddonggun.md
	"headbutt": {"name": "6팩 박치기", "desc": "머리로 쾅! 몸 바로 둘레의 적을 밀어내요", "pair": "heart", "evo": "돌머리 박치기", "evo_desc": "더 넓게, 더 세게 쾅!"},
	"tackle": {"name": "돌진 어깨치기", "desc": "몸을 날려 어깨로 쿵! 앞 길의 적을 쓸어요", "pair": "swift", "evo": "불도저 돌진", "evo_desc": "사방으로 길게 쓸어요"},
	"pushup": {"name": "팔굽혀 쿵", "desc": "팔굽혀 쿵! 땅이 울려 둘레 적을 밀어내요", "pair": "dumbbell", "evo": "지진 쿵", "evo_desc": "충격파가 더 넓게, 적이 잠깐 멈춰요"},
	"dungfly": {"name": "똥파리", "desc": "몸 둘레를 도는 똥파리가 닿는 적을 물어요", "pair": "magnet", "evo": "똥파리 대군", "evo_desc": "8마리, 더 넓게, 물린 적이 멈칫해요"},
	"barbell": {"name": "아령 던지기", "desc": "가까운 적에게 묵직한 아령을 휙! 맞은 적은 쾅 밀려나요", "pair": "power", "evo": "쇠 아령 폭풍", "evo_desc": "아령이 세 개 더, 맞은 자리가 펑 터져요"},
	"mob": {"name": "똥 무리 응원", "desc": "졸개 똥 무리가 서 있는 자리가 적을 아프게 해요", "pair": "milk", "evo": "똥 군단", "evo_desc": "무리가 훨씬 넓게 따라와요"},
	"musclearmor": {"name": "근육 갑옷", "desc": "방어력이 오르고 부딪힌 적을 튕겨 내요", "pair": "armor", "evo": "강철 근육", "evo_desc": "튕겨 내는 힘이 두 배"},
	# 똥연 [제안] 2026-12-03 아드님 그림(외계 똥). 광선·UFO·별빛 스킬 여섯. docs/character-ddongyeon.md
	"saber": {"name": "광선검 베기", "desc": "광선검을 휙! 분홍 빛 칼날이 날아가 줄줄이 꿰뚫어요", "pair": "power", "evo": "빛의 대검", "evo_desc": "세 갈래 큰 빛 칼날이 날아가요"},
	"ufo": {"name": "UFO 납치 광선", "desc": "작은 UFO가 적 위에 나타나 광선을 쏴요", "pair": "book", "evo": "마더쉽", "evo_desc": "더 크고 많이, 맞은 적이 잠깐 멈춰요"},
	"satellite": {"name": "별 위성", "desc": "몸 둘레를 도는 별 위성이 닿는 적을 쏘아요", "pair": "magnet", "evo": "별무리 위성", "evo_desc": "8개, 더 넓게, 맞은 적이 멈칫해요"},
	"stardust": {"name": "별가루 총", "desc": "별 모양 가루를 앞쪽 부채꼴로 와르르 쏴요", "pair": "crown", "evo": "은하수 총", "evo_desc": "별이 두 배, 하나씩 두 마리를 꿰뚫어요"},
	"psychic": {"name": "염력 파동", "desc": "몸 둘레로 보랏빛 파동이 퍼져 적이 잠깐 멈춰요", "pair": "cape", "evo": "대염력", "evo_desc": "더 넓게, 더 오래 멈춰요"},
	"gravity": {"name": "중력 구슬", "desc": "작은 블랙홀을 놓아 둘레 적을 끌어당기고 계속 아프게 해요", "pair": "dumbbell", "evo": "큰 블랙홀", "evo_desc": "더 넓고 세게 끌어당겨요"},
	"meteor": {"name": "운석 떨구기", "desc": "가끔 커다란 운석이 콰광!", "pair": "milk", "evo": "운석 비", "evo_desc": "운석이 세 개씩"},
}
const BASE_WEAPONS := ["sword", "chain", "fist", "bomb", "flies", "beam", "boomerang", "cloud", "lightning", "thorns", "puddle", "ice"]
## 능력치 11개 (한 판에 6개까지)
const PASSIVES := {
	"power": {"name": "힘", "desc": "공격력 +12%", "max": 5},
	"swift": {"name": "민첩", "desc": "이동 속도 +10%", "max": 5},
	"heart": {"name": "체력", "desc": "최대 체력 +25, 바로 회복", "max": 5},
	"magnet": {"name": "자석", "desc": "구슬 줍는 거리 +30%", "max": 5},
	"dumbbell": {"name": "아령", "desc": "공격 속도 +8%", "max": 5},
	"cape": {"name": "왕 망토", "desc": "공격 범위 +12%", "max": 5},
	"crown": {"name": "금왕관", "desc": "던지고 쏘는 개수 +1", "max": 2},
	"armor": {"name": "갑옷", "desc": "방어력 +8%", "max": 5},
	"luck": {"name": "행운 네잎", "desc": "큰 구슬, 아이템 똥, 크리티컬이 더 자주", "max": 5},
	"milk": {"name": "똥우유", "desc": "체력이 더 빨리 차요", "max": 5},
	"book": {"name": "지혜의 책", "desc": "구슬 경험치 +12%", "max": 5},
}

enum Outcome { ONGOING, WIN, LOSE }

var rng := RandomNumberGenerator.new()
var time := 0.0
var hero := Vector2.ZERO
var facing := Vector2.RIGHT
var hp := HERO_HP
var max_hp := HERO_HP
var invuln := 0.0
var level := 1
var xp := 0
var kills := 0
var skin_have: Array = []     # 이미 가진 스킨 id (survivor.gd가 판 시작 때 채워요)
var skins_got: Array = []     # 이번 판에 새로 나온 스킨 id (판 끝에 Skins.grant)
var codex_seen := {}    # 도감(2026-12-13 [제안]): 이번 판에 만난 똥 id -> 1 만남 / 2 물리침 (판 끝에 Codex.record_run)
var ranged_kills := 0    # 원거리·포격 똥 처치 수 (매일 미션용)
var coins := 0
var weapons := {"sword": 1}          # 이름 -> 레벨
var passives := {}                   # 이름 -> 단계
var enemies: Array = []              # {id, kind, pos, hp, max_hp, speed, dmg, radius, boss, hit_cd: {}}
var gems: Array = []                 # {pos, value}
var items: Array = []                # {kind: "heal"|"magnet"|"bread"|"rocket", pos, age}
var vacuum := 0.0
var _ring_t := 0.0                    # 자석 똥을 먹으면 잠깐 모든 구슬이 날아와요
const ITEM_HEAL_FRAC := 0.3            # 생명력 똥: 최대 체력의 30% (원격 설정 item_heal_frac)
var bombs: Array = []                # {pos, target, t}
var shots: Array = []                # 날아가는 것 {kind, pos, vel, life, r, dmg, pierce, hit}
var puddles: Array = []              # {pos, r, life, dmg}
var drops: Array = []                # 하늘에서 떨어지는 것 {pos, t, r, dmg, color, word, fx}: 떨어지는 게 보이고 땅에 닿으면 펑
var evolved := {}                    # 진화한 무기 이름 -> true
var evo_fx: Array = []               # 진화한 무기가 쏠 때마다 쌓여요 (2026-11-29 사용자: 진화하면 임팩트도 바뀌게). 화면이 가져가요
var xp_frac := 0.0
var flies: Array = []                # {pos, target_id}
var choices: Array = []              # 레벨업 카드 (비어 있지 않으면 멈춰서 골라야 해요)
## 카드 다시 뽑기 (2026-11-30 주인님: "리롤 시스템 추가", "1회 무료", "2회 광고", "3회 불가" = 무료 1번 + 광고 2번, 4번째는 안 돼요)
## 한 판에 무료 reroll_free 번, 그다음 광고를 보고 reroll_ads 번까지. 둘 다 원격 설정에서 바꿔요.
var rerolls_free_left := 0
var rerolls_ad_left := 0
var god_left := 0.0
var god_gauge := 0.0
var boss_spawned := false
var mid_spawned := false
var boss_defeated := false
var knock_instant := false             # 시험용: 밀려나는 적을 바로 옮겨요
var endless := false                 # 대마왕을 물리치면 무한 모드: 적이 점점 세져요
var _mid_index := 0
var _endless_boss_t := 0.0
var coins_before_endless := -1         # 대마왕을 물리친 순간까지 번 몫 (무한 모드 전, 절반 안 함). -1 = 아직 무한 아님
var chain_angle := 0.0
var bonus := {"dmg": 1.0, "speed": 1.0, "magnet": 1.0, "cool": 1.0, "area": 1.0, "amount": 0, "armor": 0.0, "luck": 1.0, "regen": 0.0, "xp": 1.0}

var _next_id := 1
var _spawn_acc := 0.0
var _cd := {}                        # 무기 이름 -> 남은 시간


func _init(seed_value := -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	rerolls_free_left = int(Remote.num("reroll_free"))
	rerolls_ad_left = int(Remote.num("reroll_ads"))


# ------------------------------------------------------------------ 밖에서 부르는 곳

## 고를 수 있는 똥 캐릭터 (2026-11-28 사용자: "초반에는 약한 똥들, 똥 왕자는 똥전으로 해금, 왕자 능력이 제일 좋게").
## 캐릭터마다 체력, 이동 속도, 시작 무기, 특기가 달라요. cost 0이면 처음부터 열려 있어요.
const HEROES := {
	"kid": {"name": "쪼꼬미 (꼬마 똥)", "short": "왕똥", "hp": 70.0, "speed": 1.0, "weapon": "slingshot", "cost": 0,
		"skill": "무럭무럭: 경험치 +10%", "desc": "작고 약하지만 쑥쑥 자라요"},
	"runny": {"name": "쌩쌩이 (설사 똥)", "short": "폭주", "hp": 85.0, "speed": 1.3, "weapon": "plunger", "cost": 0,
		"skill": "설사 묻히기: 때린 적이 4초 동안 계속 아파요", "desc": "빠르고, 스킬마다 설사가 따로 묻어 쌓여요"},
	"gassy": {"name": "뿌웅이 (방귀 똥)", "short": "방귀", "hp": 80.0, "speed": 0.95, "weapon": "gasball", "cost": 400, "stage": 2,
		"skill": "냄새 배기: 냄새 밴 적은 모든 공격에 더 아파요", "desc": "방귀로 적을 약하게 만들어요 (공격 범위 +10%)"},
	"icy": {"name": "꽁꽁이 (얼음 똥)", "short": "얼음", "hp": 75.0, "speed": 1.0, "weapon": "icicle", "cost": 650, "stage": 3,
		"skill": "꽁꽁: 공격 속도 +6%, 공격력 +12%", "desc": "얼음 조각으로 적을 얼려요"},
	"rock": {"name": "우직돌 (돌 똥)", "short": "거인", "hp": 130.0, "speed": 0.85, "weapon": "gravel", "cost": 1000, "stage": 4,
		"skill": "단단: 방어력 +8%, 공격력 +8%", "desc": "튼튼해요! 스토리를 끝까지 깨도 열려요"},
	"prince": {"name": "금똥왕 (똥 왕자)", "short": "신", "hp": 120.0, "speed": 1.1, "weapon": "beam", "cost": 2500, "stage": 6,
		"skill": "왕의 힘: 공격력 +15%, 크리티컬 +4%, 각성 빨리", "desc": "철퇴도 들고 시작! 똥 제국에서 가장 강해요"},
	# 똥건 [제안] 2026-12-02 아드님 그림. 근접 몸통 전용. 쓰는 근육이 커져요 + 100마리 처치마다 체력 2% 회복. docs/character-ddonggun.md
	"ddonggun": {"name": "똥건 (근육 똥)", "short": "근육", "hp": 134.0, "speed": 0.9, "weapon": "barbell", "cost": 3500, "stage": 8,
		"skill": "많이 쓴 근육이 판 끝까지 커져요! 커질 때마다 공격력 +4%(최대 +20%), 100마리마다 체력 2% 회복", "desc": "근육질 몸으로 부딪쳐요! 똥파리가 따라다녀요"},
	# 똥연 [제안] 2026-12-03 아드님 그림. 외계 똥, 분홍 광선검. docs/character-ddongyeon.md
	"ddongyeon": {"name": "똥연 (외계 똥)", "short": "외계", "hp": 115.0, "speed": 1.05, "weapon": "saber", "cost": 4500, "stage": 9,
		"skill": "외계 두뇌: 크리티컬 +6%, 공격 속도 +5%", "desc": "광선검과 UFO로 싸우는 외계 똥! 별 위성이 따라다녀요"},
}
## 캐릭터마다 레벨업 카드에 나오는 무기가 달라요 (2026-11-28 사용자: "케릭터마다 스킬이 달라야").
## 똥 왕자만 12개 전부 나와요.
const HERO_KITS := {
	"kid": ["marbles", "slingshot", "plane", "squirt", "candy", "rope"],
	"runny": ["flies", "spray", "flush", "slide", "plunger", "geyser"],    # 2026-12-01 주인님 "쌩쌩이 바나나 버리고 파리떼 넣어"
	"gassy": ["stink", "mine", "gasball", "twister", "bombard", "beans"],
	"icy": ["snowball", "frost", "icicle", "shard", "blizzard", "iceway"],
	"rock": ["boulder", "quake", "gravel", "stomp", "spikes", "meteor"],
	# 똥 왕자도 6개 (2026-11-29 사용자: 캐릭터마다 무기 수는 같고 스타일만 다르게). 기본 무기 중 왕자에게 맞는 6개
	"prince": ["sword", "chain", "fist", "bomb", "beam", "lightning"],
	"ddongyeon": ["saber", "ufo", "satellite", "stardust", "psychic", "gravity"],    # 광선검·UFO·위성·별가루·염력·중력
	"ddonggun": ["barbell", "tackle", "pushup", "dungfly", "headbutt", "musclearmor"],    # 아령 던지기(원거리 시작, 2026-12-06 주인님 "똥건이 원거리 하나만")·어깨치기·팔굽혀 쿵·똥파리·박치기·근육 갑옷
}
## 캐릭터마다 나오는 능력치 카드도 달라요 (8개씩, 똥 왕자만 11개 전부). 진화 짝은 꼭 들어 있어요.
const HERO_PASSIVES := {
	"kid": ["book", "cape", "heart", "luck", "magnet", "power", "milk", "crown"],
	"runny": ["book", "cape", "crown", "luck", "magnet", "milk", "swift", "heart"],
	"gassy": ["book", "cape", "crown", "magnet", "milk", "power", "heart", "armor"],
	"icy": ["armor", "book", "crown", "dumbbell", "luck", "power", "magnet", "swift"],
	"rock": ["armor", "cape", "dumbbell", "heart", "power", "swift", "milk", "crown"],
	"ddonggun": ["heart", "dumbbell", "magnet", "swift", "armor", "power", "crown", "milk"],
	"ddongyeon": ["power", "book", "magnet", "crown", "cape", "dumbbell", "swift", "heart"],
}
## 똥마다 자기만의 무기 이름과 맛 (2026-11-28 사용자: "스킬들이 중복이 많네"). 똥 왕자는 원래 이름 그대로.
## 맞은 적에게 붙는 효과도 똥마다 달라요: 설사=미끌미끌, 방귀=냄새로 비틀, 얼음=꽁꽁, 돌=쾅 밀쳐요.
const HERO_WEAPONS := {
	"kid": {"bomb": ["물풍선", "던지면 퐁! 터져요"], "boomerang": ["종이 부메랑", "슝 날아갔다 돌아와요"],
		"fist": ["꼬마 주먹", "가끔 땅을 콩! 둘레를 밀어요"], "flies": ["똥파리 친구", "친구 파리가 적을 물어요"],
		"lightning": ["찌릿 번개", "하늘에서 찌릿! 번개가 떨어져요"], "puddle": ["흙탕물", "첨벙! 들어온 적이 느려져요"]},
	"runny": {"flies": ["설사 파리", "파리가 쫓아가 물고 미끌미끌"], "puddle": ["주르륵 웅덩이", "미끄러운 설사 웅덩이"],
		"boomerang": ["휴지 부메랑", "두루마리 휴지가 날아갔다 와요"], "beam": ["설사 물총", "쭉 뿜어서 꿰뚫어요"],
		"cloud": ["설사 안개", "둘레에 냄새나는 안개"], "lightning": ["설사 소나기", "하늘에서 철퍽! 떨어져요"]},
	"gassy": {"cloud": ["방귀 구름", "둘레의 적이 계속 아파하고 느려져요"], "beam": ["방귀 광선", "뿌우웅~ 길게 뿜어 꿰뚫어요"],
		"bomb": ["방귀 풍선", "던지면 뻥! 냄새 폭발"], "flies": ["냄새 파리", "냄새 맡은 파리가 몰려가요"],
		"puddle": ["방귀 늪", "부글부글 냄새나는 늪"], "lightning": ["방귀 번개", "하늘에서 뿡! 번쩍"]},
	"icy": {"ice": ["얼음 똥", "사방으로 얼음 조각을 쏴요"], "beam": ["얼음 광선", "차가운 빛줄기로 꿰뚫어요"],
		"lightning": ["우박", "하늘에서 얼음덩이가 쿵!"], "boomerang": ["눈꽃 부메랑", "눈꽃이 날아갔다 돌아와요"],
		"sword": ["고드름 칼", "앞을 고드름으로 베어요"], "thorns": ["얼음 가시", "부딪힌 적을 얼음 가시로 찔러요"]},
	"rock": {"fist": ["바위 주먹", "땅을 쾅! 크게 밀어내요"], "thorns": ["돌 가시", "부딪힌 적을 돌 가시로 찔러요"],
		"bomb": ["바위 던지기", "커다란 돌을 던져 쿵!"], "sword": ["돌칼", "앞을 돌칼로 베어요"],
		"chain": ["돌 철퇴", "둘레를 돌덩이가 빙글빙글"], "puddle": ["모래 늪", "빠지면 느려지는 모래 늪"]},
}
const HERO_HIT_FX := {"runny": "미끌", "gassy": "비틀", "icy": "꽁꽁", "rock": "쾅"}


static func weapon_name_for(hid: String, id: String) -> String:
	if HERO_WEAPONS.has(hid) and HERO_WEAPONS[hid].has(id):
		return String(HERO_WEAPONS[hid][id][0])
	return String(WEAPONS[id].name)


## 영웅을 따로 지정해서 스킬 이름 (수집 화면 합체 도감용)
static func weapon_name_of(hid: String, id: String) -> String:
	if HERO_WEAPONS.has(hid) and HERO_WEAPONS[hid].has(id):
		return String(HERO_WEAPONS[hid][id][0])
	return String(WEAPONS[id].name) if WEAPONS.has(id) else id


func weapon_name(id: String) -> String:
	return weapon_name_for(hero_id, id)


## 결과 창용: [[이름, 피해], ...] 많이 준 순서
func damage_report() -> Array:
	var out: Array = []
	for k in dmg_by:
		var v: float = dmg_by[k]
		if v < 1.0:
			continue
		var nm := ""
		match String(k):
			"god":
				nm = "각성: " + String(god_info_of().get("short", "각성"))
			"fart":
				nm = "장난 방귀"
			"trait":
				nm = "고유 특성"
			"item":
				nm = "아이템"
			"etc":
				nm = "그 밖의 공격"
			_:
				nm = weapon_name(k) if WEAPONS.has(k) else "그 밖의 공격"
		var found := false
		for r in out:
			if r[0] == nm:
				r[1] += v
				found = true
		if not found:
			out.append([nm, v])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out


func weapon_desc(id: String) -> String:
	var d := String(WEAPONS[id].desc)
	if HERO_WEAPONS.has(hero_id) and HERO_WEAPONS[hero_id].has(id):
		d = String(HERO_WEAPONS[hero_id][id][1])
	match hero_id:
		"runny":
			d += " (맞으면 미끌미끌 느려져요)"
		"gassy":
			d += " (가끔 냄새로 비틀비틀)"
		"icy":
			d += " (맞으면 꽁꽁 느려져요)"
		"rock":
			d += " (세게 밀쳐내요)"
	return d


## 캐릭터 특기와 어울리는 능력치 카드가 더 자주 나와요
const HERO_FAVORITE := {"ddonggun": "dumbbell", "kid": "book", "runny": "swift", "gassy": "cape", "icy": "dumbbell", "rock": "armor", "prince": "power", "ddongyeon": "crown"}
var hero_id := "prince"


## 이 캐릭터가 레벨업에서 얻을 수 있는 무기들
static func hero_kit(id: String) -> Array:
	if HERO_KITS.has(id):
		return HERO_KITS[id]
	return BASE_WEAPONS
var crit_bonus := 0.0
var god_rate := 1.0


## 캐릭터 고유 기본 능력 (시작할 때 한 번 더해요). 키: xp 경험치, dmg 공격력, area 범위, armor 방어력, cool 쿨타임 줄임, crit 크리티컬 (0.1 = 10%)
const HERO_INNATE := {
	"kid": {"xp": 0.10},
	"runny": {"dmg": 0.12},
	"gassy": {"area": 0.10},
	"icy": {"cool": 0.06, "dmg": 0.12},
	"rock": {"armor": 0.08, "dmg": 0.08},
	"prince": {"dmg": 0.15, "crit": 0.04},
	"ddonggun": {"area": 0.08},
	"ddongyeon": {"crit": 0.06, "cool": 0.05},
}


func set_hero(id: String) -> void:
	if not HEROES.has(id):
		return
	hero_id = id
	user_atk = UserLevel.atk_mult() * CollBonus.atk_mult()
	user_hurt = UserLevel.hurt_mult() * CollBonus.hurt_mult()
	coll_coin = CollBonus.coin_mult()
	coll_xp = CollBonus.xp_mult()
	var h: Dictionary = HEROES[id]
	max_hp = float(h.hp)
	hp = max_hp
	bonus.speed = float(h.speed)
	weapons = {String(h.weapon): 1}
	# 통특성(캐릭터 고유 기본 능력): 한 곳에서 조절해요 (2026-12-03 주인님 "통특성 퍼센트가 너무 높아" → 전체 낮춤, docs/BALANCE.md)
	var inn: Dictionary = HERO_INNATE.get(id, {})
	bonus.xp += float(inn.get("xp", 0.0))
	bonus.dmg += float(inn.get("dmg", 0.0))
	bonus.area += float(inn.get("area", 0.0))
	bonus.armor += float(inn.get("armor", 0.0))
	bonus.cool -= float(inn.get("cool", 0.0))
	crit_bonus += float(inn.get("crit", 0.0))
	if id == "prince":
		god_rate = 1.5
		weapons["chain"] = 1


## 광고 보고 이어하기 (한 판에 한 번)
## 2026-11-30 주인님 "광고보고 부활 해도 금방 죽네 애들이 쎈 상태니까" → 부활이 제대로 숨 돌릴 틈이 되게:
## 체력 가득, 무적 6초, 화면 안 졸개는 모두 펑 (보스는 멀리 밀어내요), 10초 동안 적이 덜 나오고
## 포위·똥 폭풍도 쉬어요, 그리고 남은 판 동안 공격력 +30%. 숫자는 모두 원격 설정 revive_* 로 바꿔요.
var revived := false
var revive_calm := 0.0    # 부활 뒤 숨 돌리는 시간 (적이 덜 나오고 포위·똥 폭풍이 쉬어요)


var star_revive := false    # ★4 옷: 한 판에 한 번 광고 없이 일어나요


## ★4 부활을 써요 (광고 부활은 그대로 남아요). 썼으면 true
func use_star_revive() -> bool:
	if not star_revive or hp > 0.0 or raid or tower:
		return false
	star_revive = false
	var was := revived
	revive()
	revived = was
	return true


func can_revive() -> bool:
	return hp <= 0.0 and not revived and not raid and not tower    # 레이드는 비용을 낸 판이라 광고 부활이 없어요


func revive() -> void:
	revived = true
	hp = max_hp * Remote.num("revive_hp")
	invuln = Remote.num("revive_invuln")
	revive_calm = Remote.num("revive_calm")
	_ring_t = 0.0
	_spawn_acc = 0.0
	bonus.dmg += Remote.num("revive_dmg_bonus")
	var r := Remote.num("revive_clear_r")
	for e in enemies:
		var to: Vector2 = e.pos - hero
		if to.length() < r:
			if e.boss:
				e.pos = hero + (to.normalized() if to.length() > 0.01 else Vector2.UP) * r
			else:
				e.hp = 0.0
	vacuum = 2.0


func outcome() -> int:
	if hp <= 0.0:
		return Outcome.LOSE
	if odd != "" and time >= Remote.num("odd_secs"):    # 황당 규칙 판: 시간을 버티면 성공
		return Outcome.WIN
	if raid:
		if raid_won:
			return Outcome.WIN
		if time >= raid_time():    # 제한 시간 안에 못 잡았어요
			return Outcome.LOSE
	return Outcome.ONGOING


## 무한 모드에서 적이 얼마나 센지 (1분마다 +35%)
## 대마왕 시간(5분)이 지나면 적이 1분마다 두 배 넘게 세져요. 오래 버텨도 결국 끝나요
## (2026-11-28 사용자: "무한 모드에서는 점점 더 적이 강해지게, 무조건 빨리 끝날 수 있게").
func power_mult() -> float:
	# 갑자기 확 세지지 않고 1분마다 조금씩 더 세져요 (2026-11-29 사용자: "갑자기 너무 세지지 말고 점점 강해지게")
	# (예전: 1분 1.5배, 2분 2.2배 — 너무 급해서 낮춤)
	# 2026-11-29 사용자: 무한 모드 들어가자마자 급하게 세져서 완만하게, 8분부터 두 배 (처음엔 10분)
	if tower:
		return tower_power()
	var over := overtime()
	# 8분 두 배는 뺐어요 (2026-11-29 사용자: "8분부터 두배강화는 빼자 넘 어렵다")
	return 1.0 + over * 0.25 + 0.05 * pow(over, 2.2)


## 5분이 지나고 몇 분 더 버텼는지
var _storm_said := false
var storm_stage := 0


func overtime() -> float:
	if tower:
		return 0.0    # 탑은 시간이 아니라 층으로 세져요
	return maxf(time - BOSS_TIME, 0.0) / 60.0


func xp_needed() -> int:
	# 레벨이 오를수록 훨씬 많이 필요해요 (2026-11-28 사용자: "경험치 너무 빨리 올라, 렙업 할 때마다 양을 늘려")
	# 조금 빠르게 (2026-11-29 사용자: "렙업이 살짝 느려"), 그 뒤 10% 더 많이 (2026-11-29 사용자: "레벨업 10% 늘려")
	return int(round((5 + (level - 1) * 6 + int(pow(level - 1, 1.65))) * 1.1))


func minute() -> int:
	return int(time / 60.0)


## 난이도 시계: 10단계 흐름을 5분에 담아요 (1분 = 난이도 2)
func pace() -> float:
	if tower:
		return tower_pace()
	if time <= BOSS_TIME:
		return time / BOSS_TIME * 10.0
	return 10.0 + (time - BOSS_TIME) / 60.0 * 2.5    # 5분 뒤엔 더 빨리 늘어요


## 똥건 '쓰는 근육이 커진다!' (2026-12-29 오빠 "근육 커지는걸로 만들어보자", 수치는 모두 [제안], 표: docs/character-ddonggun.md 3-2)
## 적을 잡아 게이지가 차면 그동안 가장 많이 쓴 부위가 한 단계 커져요(판 끝까지 유지). 부위마다 3단계.
## 커질 때마다 공격력 +4%·범위 +2% (5번까지, 최대 +20%·+10%) + 부위 효과. 맞으면 게이지만 조금 줄어요.
const MUSCLE_MAX := 0.2
const MUSCLE_STEP := 0.04
const MUSCLE_PARTS := ["arm", "leg", "belly", "head"]
const MUSCLE_PART_MAX := 3
const MUSCLE_NEED := [20, 40, 80, 140, 220, 320]    # n번째로 커질 때 필요한 처치 수 (그 뒤로는 100마리씩 더)
const MUSCLE_HIT_LOSS := 0.08    # 맞을 때 줄어드는 게이지 (필요한 양의 8%)
## 스킬을 한 번 쓰면 그 부위에 쌓이는 운동량 (쿨타임이 긴 스킬일수록 한 번에 많이)
const MUSCLE_USE := {"barbell": ["arm", 1.2], "tackle": ["leg", 2.4], "pushup": ["belly", 2.8], "musclearmor": ["belly", 0.8], "headbutt": ["head", 2.2]}
const MUSCLE_RUN := 0.5          # 1초 뛸 때 다리에 쌓이는 운동량
const MUSCLE_BARBELL := 0.18     # 팔 한 단계마다 아령 크기(맞는 넓이)
const MUSCLE_SPEED := 0.04       # 다리 한 단계마다 이동 속도
const MUSCLE_DEFLECT := [0.0, 0.3, 0.55, 0.8]    # 배 단계마다 똥 총알을 튕겨 낼 확률
const MUSCLE_HEAD_R := 0.08      # 머리 한 단계마다 박치기 반지름
const MUSCLE_HEAD_DMG := 0.1     # 머리 한 단계마다 박치기 피해
const MUSCLE_RAID := 5.0         # 레이드: 보스 체력 전체를 깎는 동안 더 커지는 횟수
var muscle := 0.0                # 지금 공격력 보너스 (커진 횟수로 정해져요)
var muscle_max_add := 0.0        # 특성 '근육 똥'으로 늘어나요
var muscle_lv := {"arm": 0, "leg": 0, "belly": 0, "head": 0}
var muscle_use := {"arm": 0.0, "leg": 0.0, "belly": 0.0, "head": 0.0}
var muscle_gauge := 0.0          # 다음에 커질 때까지 0~1


func muscle_total() -> int:
	return int(muscle_lv.arm) + int(muscle_lv.leg) + int(muscle_lv.belly) + int(muscle_lv.head)


func muscle_done() -> bool:
	return muscle_total() >= MUSCLE_PARTS.size() * MUSCLE_PART_MAX


func muscle_need() -> float:
	var n := muscle_total()
	return float(MUSCLE_NEED[n]) if n < MUSCLE_NEED.size() else float(MUSCLE_NEED[-1]) + 100.0 * (n - MUSCLE_NEED.size() + 1)


## 다음에 커질 부위: 지금까지 가장 많이 쓴 곳 (다 큰 곳은 빼요). 모두 다 컸으면 ""
func muscle_next() -> String:
	var best := ""
	for p in MUSCLE_PARTS:
		if int(muscle_lv[p]) < MUSCLE_PART_MAX and (best == "" or float(muscle_use[p]) > float(muscle_use[best])):
			best = p
	return best


func _muscle_add(part: String, v: float) -> void:
	muscle_use[part] = float(muscle_use[part]) + v


## 공격력 보너스 다시 계산: 5번까지 +4%씩 (각성 중엔 꽉 찬 힘)
func _muscle_refresh() -> void:
	var full := MUSCLE_MAX + muscle_max_add
	muscle = full if god_left > 0.0 else full * minf(muscle_total() * MUSCLE_STEP / MUSCLE_MAX, 1.0)


func _muscle_fill(kill_n: float, ev: Array) -> void:
	if muscle_done():
		muscle_gauge = 1.0
		return
	muscle_gauge += kill_n / muscle_need()
	if muscle_gauge < 1.0:
		return
	var part := muscle_next()
	muscle_lv[part] = int(muscle_lv[part]) + 1
	muscle_use[part] = 0.0    # 큰 곳은 처음부터 다시. 다른 곳에 쌓인 운동량은 남아서 골고루 쓰면 골고루 커져요
	muscle_gauge = 1.0 if muscle_done() else 0.0
	_muscle_refresh()
	ev.append({"type": "muscle", "part": part, "lv": int(muscle_lv[part])})


## 판이 끝났을 때 보여 주는 "오늘의 몸매" 이름
func muscle_title() -> String:
	var top := 0
	var low := MUSCLE_PART_MAX
	var tops: Array = []
	for p in MUSCLE_PARTS:
		var v := int(muscle_lv[p])
		low = mini(low, v)
		if v > top:
			top = v
			tops = [p]
		elif v == top:
			tops.append(p)
	if top == 0:
		return "말랑말랑 똥건"
	if low >= 2:
		return "완벽 몸짱 똥건"
	if low >= 1 and tops.size() >= 2:
		return "골고루 튼튼 똥건"
	if tops.size() > 1:    # 같은 단계면 운동량이 더 쌓인 곳
		tops.sort_custom(func(a, b) -> bool: return float(muscle_use[a]) > float(muscle_use[b]))
	return {"arm": ["꿈틀 알통 똥건", "불끈 팔뚝 똥건", "왕팔뚝 똥건"], "leg": ["씽씽 다리 똥건", "튼튼 말벅지 똥건", "쿵쿵 왕다리 똥건"],
		"belly": ["볼록 배 똥건", "탱탱 배 똥건", "강철 왕배 똥건"], "head": ["단단 머리 똥건", "돌머리 똥건", "왕머리 똥건"]}[tops[0]][top - 1]


func _muscle_hit() -> void:
	if not muscle_done():
		muscle_gauge = maxf(muscle_gauge - MUSCLE_HIT_LOSS, 0.0)


func muscle_speed() -> float:
	return 1.0 + MUSCLE_SPEED * int(muscle_lv.leg)


## 사용자 레벨 보너스 (판을 시작할 때 한 번 읽어요: 공격력 배수, 받는 피해 배수)
var user_atk := 1.0
var user_hurt := 1.0
var coll_coin := 1.0    # 수집 보유 효과: 똥전 배수, 경험치 배수 (collection_bonus.gd)
var coll_xp := 1.0


func damage_mult() -> float:
	return bonus.dmg * float(HERO_POWER.get(hero_id, 1.0)) * (god_dmg() if god_left > 0.0 else 1.0) * (1.0 + muscle) * charm_dmg() * user_atk * bean_atk_mult() * hero_star_atk


## 캐릭터별 기본 피해 보정 (2026-12-03 균형 점검): 시작 스킬 모양 때문에 생기는 세기 차이를 맞춰요.
## 화면에 보이는 특성 퍼센트(HERO_INNATE)와는 따로예요. 표: docs/BALANCE.md
const HERO_POWER := {"kid": 1.0, "runny": 1.7, "gassy": 1.2, "icy": 1.7, "rock": 1.0, "prince": 1.15, "ddonggun": 1.4, "ddongyeon": 1.9}


## 영웅 x 무대 궁합 (2026-12-13 주인님 "캐릭마다 스테이지 특화, 강해지거나 약해지는") [제안] 수치
## 값 = 그 무대에서 내 공격(피해)에 곱하고, 받는 피해는 그 값으로 나눠요 (1.2 = 20% 강함, 0.9 = 약간 약함).
## 레이드(둥지를 빌려 씀)는 궁합이 없어요. 원격 설정 switches.stage_affinity 로 끄고, affinity_scale 로 세기를 줄이거나 키워요.
## 무대 번호: 0 성 마당, 1 방귀 숲, 2 얼음 동굴, 3 똥 화산, 4 드래곤 본거지, 5 재도전 둥지, 6 똥의 신 제단, 7 구름 왕국, 8 우주 똥별, 9 그림자 제국
const STAGE_SHORT := ["성 마당", "방귀 숲", "얼음 동굴", "똥 화산", "드래곤 본거지", "재도전 둥지", "똥의 신 제단", "구름 왕국", "우주 똥별", "그림자 제국"]
const STAGE_AFFINITY := {
	"kid": {0: 1.15, 7: 1.15, 9: 0.9},        # 쪼꼬미: 햇볕 드는 곳에서 쑥쑥, 어두운 그림자는 무서워요
	"runny": {3: 1.15, 6: 1.15, 2: 0.9},      # 쌩쌩이: 뜨끈한 곳에서 폭주, 꽁꽁 언 곳에선 느려져요
	"gassy": {1: 1.2, 7: 1.15, 8: 0.9},       # 뿌웅이: 숲과 바람 부는 하늘에서 신나고, 공기 없는 우주에선 방귀가 안 퍼져요
	"icy": {2: 1.2, 9: 1.15, 3: 0.9},         # 꽁꽁이: 얼음 동굴이 안방, 화산에선 녹아요
	"rock": {3: 1.15, 4: 1.15, 7: 0.9},       # 우직돌: 바위 동굴에서 든든, 땅이 없는 구름 위는 불안해요
	"prince": {0: 1.15, 6: 1.2, 1: 0.9},      # 금똥왕: 제국 마당·제단에서 왕답게, 숲 냄새는 싫어요
	"ddonggun": {5: 1.15, 4: 1.15, 2: 0.9},   # 똥건: 둥지·굴에서 힘 자랑, 추우면 근육이 굳어요
	"ddongyeon": {8: 1.2, 9: 1.15, 1: 0.9},   # 똥연: 우주가 고향, 지구 숲 공기는 어색해요
}


## 지금 무대에서의 궁합 배수 (1.0 = 그대로). 레이드·끈 경우는 1.0
func affinity() -> float:
	if raid or not Remote.on("stage_affinity"):
		return 1.0
	return stage_affinity_of(hero_id, stage)


static func stage_affinity_of(hid: String, st: int) -> float:
	var a: float = float(STAGE_AFFINITY.get(hid, {}).get(st, 1.0))
	if a == 1.0:
		return 1.0
	return maxf(0.5, 1.0 + (a - 1.0) * Remote.num("affinity_scale"))


## 한눈에 보이는 궁합 글 (무대 고르기·판 중 표시): 좋으면 "궁합 좋음! 강해요 +15%", 나쁘면 "궁합 나쁨... 약해져요 -10%", 보통이면 ""
static func affinity_badge(hid: String, st: int, is_raid := false) -> String:
	if is_raid or not Remote.on("stage_affinity"):
		return ""
	var a := stage_affinity_of(hid, st)
	var pct := int(round((a - 1.0) * 100.0))
	if pct > 0:
		return "궁합 좋음! 강해요 +%d%%" % pct
	if pct < 0:
		return "궁합 나쁨... 약해져요 %d%%" % pct
	return ""


## 영웅 고르기에 보여 줄 글: {"up": [무대 이름들], "down": [...]}
static func affinity_names(hid: String) -> Dictionary:
	var up: Array = []
	var down: Array = []
	var tab: Dictionary = STAGE_AFFINITY.get(hid, {})
	var keys: Array = tab.keys()
	keys.sort()
	for k in keys:
		if float(tab[k]) > 1.0:
			up.append(STAGE_SHORT[k])
		elif float(tab[k]) < 1.0:
			down.append(STAGE_SHORT[k])
	return {"up": up, "down": down}


## 캐릭터마다 각성이 달라요 (2026-11-28 사용자: "각성효과도 다 다르게"). 모두 5초 동안 안 아파요.
const GOD_INFO := {
	"kid": {"name": "왕똥 변신!", "short": "왕똥", "desc": "몸이 커져요, 구슬이 날아와요"},
	"runny": {"name": "설사 폭주!", "short": "폭주", "desc": "엄청 빨라지고, 지나간 자리에 웅덩이"},
	"gassy": {"name": "방귀 핵폭탄!", "short": "방귀", "desc": "1초마다 큰 방귀가 터져 적을 날려요"},
	"icy": {"name": "꽁꽁 얼음 왕국!", "short": "얼음", "desc": "화면의 적이 전부 얼어서 못 움직여요"},
	"rock": {"name": "돌 거인!", "short": "거인", "desc": "몸이 커지고, 부딪힌 적이 튕겨 나가요"},
	"prince": {"name": "똥의 신!", "short": "신", "desc": "공격력 2배, 공격 속도 UP, 이동 속도 UP"},
	"ddongyeon": {"name": "외계 대폭발!", "short": "외계", "desc": "몸이 분홍빛으로 빛나고, 1초마다 UFO 광선이 적들 위에 떨어져요"},
	"ddonggun": {"name": "슈퍼 똥건!", "short": "근육", "desc": "근육이 터질 듯 부풀고, 0.8초마다 쾅! 박치기가 저절로 나가요"},
}
var _god_fx_t := 0.0


func god_info_of(id := "") -> Dictionary:
	return GOD_INFO.get(hero_id if id == "" else id, GOD_INFO.prince)


func god_dmg() -> float:
	return GOD_DMG if hero_id == "prince" else 1.5


## 밀려나는 적: 순간이동하지 않고 미끄러지듯 날아가요 (2026-11-29 사용자: "돌똥 적이 부딪치면 튕겨 나가는게 안보이네")
## 밀리는 거리 = 속도 / KNOCK_DECAY. 크게 밀리면 붕 떠서 뒤로 넘어가는 모습도 보여요(bump_t).
const KNOCK_DECAY := 9.0
const BUMP_TIME := 0.4


## 한 번에 밀리는 거리 상한 (2026-12-06 방귀 넉백 강화, 적이 화면 밖으로 사라지지 않게)
const KNOCK_MAX := 260.0
var _knock_org := Vector2.INF    # 밀치는 중심 (INF면 내 몸). 폭발은 터진 곳에서 퍼져 나가요


func _push(e: Dictionary, v: Vector2) -> void:
	if v.length() > KNOCK_MAX:
		v = v.normalized() * KNOCK_MAX
	if knock_instant:
		e.pos += v
		return
	e.kv = (e.get("kv", Vector2.ZERO) as Vector2) + v * KNOCK_DECAY
	if v.length() >= 60.0:
		e.bump_t = BUMP_TIME


func god_speed() -> float:
	match hero_id:
		"runny":
			return 2.0
		"prince":
			return GOD_SPEED
		"rock":
			return 1.15
	return 1.2


## 각성 중 캐릭터마다 다른 특별한 힘
func _god_special(delta: float, ev: Array) -> void:
	_stamp()
	_src = "god"
	_god_fx_t -= delta
	match hero_id:
		"kid":
			vacuum = maxf(vacuum, 0.3)
		"runny":
			if _god_fx_t <= 0.0:
				_god_fx_t = 0.15
				puddles.append({"pos": hero, "r": 60.0, "life": 2.5, "dmg": 12.0, "follow": false})
		"gassy":
			if _god_fx_t <= 0.0:
				_god_fx_t = 1.0
				for e in enemies:
					if e.hp > 0.0 and e.pos.distance_to(hero) < 300.0 + float(e.radius):
						damage(e, 30.0, ev, 130.0)
				ev.append({"type": "god_fart", "r": 300.0})
		"icy":
			for e in enemies:
				if e.pos.distance_to(hero) < 900.0:
					_slow(e, 0.0, 0.3)
			if _god_fx_t <= 0.0:
				_god_fx_t = 1.5
				ev.append({"type": "god_freeze"})
		"rock":
			for e in enemies:
				if e.hp > 0.0 and e.pos.distance_to(hero) < HERO_RADIUS + float(e.radius) + 30.0 and _hit_once(e, "rock_god", 0.3):
					damage(e, 45.0, ev, 160.0)
		"ddongyeon":
			if _god_fx_t <= 0.0:
				_god_fx_t = 1.0
				for k in 4:
					var t := _nearest(800.0, k * 2)
					var at: Vector2 = hero + Vector2.from_angle(rng.randf() * TAU) * 220.0 if t.is_empty() else t.pos
					_drop(at, 0.45 + k * 0.1, 90.0 * _ar(), 38.0, ev, Color(1.0, 0.45, 0.9), "슈우웅!", "ufo")
				drops.back()["src"] = "god"
		"ddonggun":
			if _god_fx_t <= 0.0:
				_god_fx_t = 0.8
				var rr := 130.0 * _ar()
				for e in enemies:
					if e.hp > 0.0 and e.pos.distance_to(hero) < rr + float(e.radius):
						damage(e, 40.0, ev, 160.0)
				ev.append({"type": "headbutt", "radius": rr, "evolved": true})


## 똥의 신 각성 (10초): 공격 3배, 무기 2배 빨리, 이동 1.4배, 무적,
## 시작할 때 큰 충격파로 주변 적을 날리고 모든 구슬을 끌어와요.
const GOD_DMG := 2.0
const GOD_COOL := 0.7
const GOD_SPEED := 1.4
const GOD_WAVE_R := 460.0
var _god_wave := false
var awaken_n := 0    # 몇 번째 각성인지 (보스가 이번 각성에서 받은 피해를 따로 세요)
## 방귀 똥 각성: 참았던 방귀가 펑 터지면 적들이 코를 쥐고 잠깐 도망가요 (2026-11-29 사용자 아이디어)
const FLEE_WAIT := 0.8
const FLEE_TIME := 2.2
var flee_left := 0.0
var _flee_wait := 0.0


## 이번 각성 게이지가 차는 데 필요한 처치 수: 각성을 쓸 때마다 awaken_need_step 비율씩 늘고 awaken_need_max 배에서 멈춰요.
func god_need() -> float:
	var mult := minf(1.0 + Remote.num("awaken_need_step") * float(awaken_n), Remote.num("awaken_need_max"))
	return float(GOD_KILLS) * maxf(mult, 1.0)


func awaken() -> bool:
	if god_gauge < 1.0 or god_left > 0.0:
		return false
	god_gauge = 0.0
	god_left = Remote.num("awaken_sec")
	awaken_n += 1
	vacuum = 2.5
	_god_wave = true
	if hero_id == "gassy":
		_flee_wait = FLEE_WAIT
	return true


func _god_burst(ev: Array) -> void:
	_god_wave = false
	_src = "god"
	for e in enemies:
		var d: float = e.pos.distance_to(hero)
		if d < GOD_WAVE_R:
			damage(e, (200.0 if e.boss else 80.0) * damage_mult() / god_dmg(), ev, 0.0 if e.boss else 260.0)
	ev.append({"type": "god_wave", "r": GOD_WAVE_R})


## 레벨업 카드 하나를 골라요.
func choose(i: int) -> void:
	if i < 0 or i >= choices.size():
		return
	var c: Dictionary = choices[i]
	if tower and c.kind in ["weapon", "evolve", "passive", "trait"]:
		tower_picks.append({"k": String(c.kind), "id": String(c.id)})
	match c.kind:
		"weapon":
			weapons[c.id] = int(weapons.get(c.id, 0)) + 1
		"evolve":
			evolved[c.id] = true
			_cd[c.id] = 0.0    # 진화하자마자 바뀐 모습으로 한 번 쏴요
		"passive":
			passives[c.id] = int(passives.get(c.id, 0)) + 1
			_apply_passive(c.id)
		"coins":
			coins += 25
		"trait":
			_apply_trait(c.id)
	choices = []
	if xp >= xp_needed():
		_level_up()


## 시간을 흘려요. move: 움직일 방향 (길이 0~1). 일어난 일을 돌려줘요.
func tick(delta: float, move: Vector2) -> Array:
	var ev: Array = []
	if outcome() != Outcome.ONGOING or not choices.is_empty():
		return ev
	time += delta
	invuln = maxf(invuln - delta, 0.0)
	var ot := overtime()
	hp = minf(max_hp, hp + (REGEN + bonus.regen) / (1.0 + ot * 0.8) * delta)
	# 무한 모드의 똥 폭풍: 가만히 있어도 체력이 점점 더 빨리 줄어요 (갑옷도 소용없어요)
	var ns := tower_storm_stage() if tower else storm_stage_at(time)    # 탑은 층 번호로 폭풍 단계가 정해져요
	if ns > storm_stage:
		storm_stage = ns
		ev.append({"type": "storm", "stage": ns})
		_charm_storm(ns, ev)
	revive_calm = maxf(revive_calm - delta, 0.0)
	if ns > 0 and god_left <= 0.0 and revive_calm <= 0.0:
		hp -= max_hp * (tower_storm_rate() if tower else storm_rate_at(time, _normal_late_off())) * delta
	god_left = maxf(god_left - delta, 0.0)
	if hero_id == "ddonggun":
		_muscle_refresh()
		if move.length() > 0.05:
			_muscle_add("leg", MUSCLE_RUN * delta)
	_odd_tick(delta, ev)
	if odd == "slippery":    # 얼음 바닥: 천천히 속도가 붙고 천천히 멈춰요
		var sp: float = HERO_SPEED * bonus.speed * muscle_speed() * (god_speed() if god_left > 0.0 else 1.0)
		_odd_vel = _odd_vel.lerp(move.limit_length(1.0) * sp, 1.0 - exp(-ODD_ICE_GRIP * delta))
		if _odd_vel.length() > 8.0:
			hero += _odd_vel * delta
			facing = _odd_vel.normalized()
			var halfi := ARENA / 2.0 - 40.0
			hero = hero.clamp(Vector2(-halfi, -halfi), Vector2(halfi, halfi))
			hero = push_out(hero, HERO_RADIUS)
	elif move.length() > 0.05:
		var m := move.limit_length(1.0)
		hero += m * HERO_SPEED * bonus.speed * muscle_speed() * (god_speed() if god_left > 0.0 else 1.0) * delta
		facing = m.normalized()
		var half := ARENA / 2.0 - 40.0
		hero = hero.clamp(Vector2(-half, -half), Vector2(half, half))
		hero = push_out(hero, HERO_RADIUS)
	if _god_wave:
		_god_burst(ev)
	if god_left > 0.0:
		_god_special(delta, ev)
	if _flee_wait > 0.0:
		_flee_wait -= delta
		if _flee_wait <= 0.0:
			flee_left = FLEE_TIME
			ev.append({"type": "flee"})
	flee_left = maxf(flee_left - delta, 0.0)
	_charm_tick(delta, ev)
	_tummy_tick(delta)
	_rocket_tick(delta, ev)
	_bean_tick(delta)
	_spawn(delta, ev)
	_move_enemies(delta, ev)
	_eshots_tick(delta, ev)
	_evo_ev = ev
	_evo_mark = ev.size()
	_evo_on = false
	_weapons(delta, ev)
	_evo_flush()
	_evo_ev = null
	_echo_now = false
	_combo_tick(delta, ev)
	_rune_tick(delta, ev)
	_collect(delta, ev)
	# 죽은 적 정리
	for e in enemies.duplicate():
		if e.hp <= 0.0:
			_on_kill(e, ev)
	_charm_rescue(ev)
	return ev


# ------------------------------------------------------------------ 적

func spawn_enemy(kind: String, pos: Vector2) -> Dictionary:
	var m := int(pace())
	var e := {"id": _next_id, "kind": kind, "pos": pos, "boss": false, "hit_cd": {}, "flash": 0.0}
	_next_id += 1
	if not codex_seen.has(codex_id(kind)):
		codex_seen[codex_id(kind)] = 1
	match kind:
		"warrior":
			e.hp = 12.0 + m * 6.0 + m * m * 0.4
			e.speed = 74.0 + m * 6.5
			e.dmg = 5.0 + m * 0.7
			e.radius = 22.0
		"runner":
			e.hp = 8.0 + m * 5.0 + m * m * 0.3
			e.speed = 130.0 + m * 6.5
			e.dmg = 4.0 + m * 0.5
			e.radius = 18.0
		"archer":    # 2026-12-13 원거리 똥 [제안]: 멀리서 느린 탄을 쏴요 (판 시작 archer_start_sec초 뒤부터)
			e.hp = 9.0 + m * 4.5 + m * m * 0.25
			e.speed = 72.0 + m * 4.0
			e.dmg = 4.0 + m * 0.5
			e.radius = 21.0
			e.shot_cd = 1.2 + rng.randf() * 1.5
		"mortar":    # 2026-12-13 포격 똥 [제안]: 멀리서 영웅 자리에 동그란 범위 폭격을 예고하고 터뜨려요
			e.hp = 11.0 + m * 5.0 + m * m * 0.3
			e.speed = 64.0 + m * 3.5
			e.dmg = 5.0 + m * 0.6
			e.radius = 23.0
			e.shot_cd = 2.0 + rng.randf() * 2.0
		"brute":
			e.hp = 60.0 + m * 24.0 + m * m * 2.0
			e.speed = 58.0 + m * 3.5
			e.dmg = 10.0 + m * 1.0
			e.radius = 34.0
		"bat":
			e.hp = 450.0
			e.speed = 125.0
			e.dmg = 9.0
			e.radius = 42.0
			e.boss = true
		"captain":
			e.hp = 2600.0
			e.speed = 80.0
			e.dmg = 12.0
			e.radius = 48.0
			e.boss = true
		"golem":
			e.hp = 1500.0
			e.speed = 50.0
			e.dmg = 18.0
			e.radius = 62.0
			e.boss = true
		"wyrm":
			e.hp = 1800.0
			e.speed = 85.0
			e.dmg = 14.0
			e.radius = 52.0
			e.boss = true
			e.dash = 3.0
		"mutant":
			# 레이드 보스: 체력은 원격 설정 그대로 (무대·시간 배수를 곱하지 않아요), 몸으로 부딪쳐도 안 아파요
			e.hp = Remote.num("raid_boss_hp")
			e.speed = 52.0
			e.dmg = 0.0
			e.radius = 80.0
			e.boss = true
			e.max_hp = e.hp
			enemies.append(e)
			return e
		"octo":
			# 두 번째 레이드 보스: 체력은 원격 설정 raid2_boss_hp, 몸으로 부딪쳐도 안 아파요
			e.hp = Remote.num("raid2_boss_hp")
			e.speed = 40.0
			e.dmg = 0.0
			e.radius = 76.0
			e.boss = true
			e.max_hp = e.hp
			enemies.append(e)
			return e
		"demon":
			e.hp = 5500.0
			e.speed = 75.0
			e.dmg = 16.0
			e.radius = 64.0
			e.boss = true
			if is_dragon_stage():    # 6·7·10번 무대: 똥 드래곤은 가끔 확 날아서 덮쳐요
				e.radius = 72.0
				e.dash = 4.0
	var pm := power_mult() * stage_mult()
	# 2026-12-06 주인님 "8분부터 적들 더강해지고": 8분 이후에 나오는 적은 체력·공격이 한 단계 더 세요 (원격 late_start_min·late_hp_mult·late_dmg_mult)
	var late := time >= Remote.num("late_start_min") * 60.0 and not tower and not raid and Remote.num("normal_late_off") < 0.5
	e.hp *= (Remote.num("late_hp_mult") if late else 1.0)
	e.dmg *= (Remote.num("late_dmg_mult") if late else 1.0)
	e.hp *= pm * Remote.num("enemy_hp_mult") * (Remote.boss_hp_mult(kind) if e.boss else 1.0) * hard_mult("hard_hp_mult") * normal_mult("normal_hp_mult")
	e.dmg *= sqrt(stage_mult()) * power_mult() * Remote.num("enemy_dmg_mult") * hard_mult("hard_dmg_mult") * normal_mult("normal_dmg_mult")
	if e.boss and not raid:
		e.hp *= STAGE_BOSS_HP[stage] * Remote.num("boss_stage_mult")
		e.dmg *= STAGE_BOSS_DMG[stage] * Remote.num("boss_dmg_mult")
	if not e.boss and not raid:
		var mm: float = 1.0 + (float(STAGE_MINION_MULT[stage]) - 1.0) * Remote.num("minion_stage_mult")
		e.hp *= mm
		e.dmg *= mm
	if not e.boss:
		e.speed *= minf(1.0 + (pm - 1.0) * 0.25, 1.6)
	if tower:
		tower_modify(e)
	if odd != "":
		odd_modify(e)
	e.max_hp = e.hp
	enemies.append(e)
	return e


# ------------------------------------------------------------------ 합체 필살기 (2026-12-29, 모두 [제안]: scripts/combos.gd)
## 영웅의 정해진 스킬 2개를 모두 가지면 둘이 합쳐진 필살기가 터져요: 가진 순간 한 번, 그 뒤로 combo_cd 초마다.
## 화면 안(COMBO_R) 졸개를 한꺼번에 쓸고, 보스는 최대 체력의 3%까지만 깎아요. 피해는 짝 첫 스킬의 강화·룬이 그대로 붙어요.
const COMBO_R := 640.0
const COMBO_BOSS_FRAC := 0.03
var combo_next := {}      # 합체 id -> 다음에 터질 시간
var combo_fired := {}     # 합체 id -> 터진 횟수 (판 끝 기록용)


func combo_ready(c: Dictionary) -> bool:
	return int(weapons.get(String(c.a), 0)) > 0 and int(weapons.get(String(c.b), 0)) > 0


func _combo_tick(delta: float, ev: Array) -> void:
	if not Combos.on() or not choices.is_empty():
		return
	for c in Combos.for_hero(hero_id):
		if not combo_ready(c):
			continue
		var id := String(c.id)
		if not combo_next.has(id):
			combo_next[id] = time + 0.4    # 가진 순간 곧바로 한 번
		if time < float(combo_next[id]):
			continue
		combo_next[id] = time + Remote.num("combo_cd")
		_combo_fire(c, ev)


func _combo_fire(c: Dictionary, ev: Array) -> void:
	var id := String(c.id)
	var lv := (int(weapons.get(String(c.a), 1)) + int(weapons.get(String(c.b), 1))) * 0.5
	var amount := (90.0 + 35.0 * lv) * Remote.num("combo_dmg")
	var first := not combo_fired.has(id)
	combo_fired[id] = int(combo_fired.get(id, 0)) + 1
	var keep := _src
	_src = String(c.a)
	var hit := 0
	for e in enemies.duplicate():
		if e.hp <= 0.0 or e.pos.distance_to(hero) > COMBO_R:
			continue
		hit += 1
		var dir: Vector2 = (e.pos - hero).normalized() if e.pos != hero else Vector2.RIGHT
		match String(c.kind):
			"pull":
				e.pos = hero + (e.pos - hero) * 0.35
			"freeze":
				_slow(e, 0.0, 2.5)
		var amt := amount
		if e.boss:
			amt = minf(amt, float(e.max_hp) * COMBO_BOSS_FRAC / maxf(damage_mult(), 0.01))
		damage(e, amt, ev, 0.0)
		if String(c.kind) == "blast" and e.hp > 0.0 and not e.boss:
			_push(e, dir * 220.0)
	_src = keep
	ev.append({"type": "combo", "id": id, "pos": hero, "r": COMBO_R, "first": first, "hit": hit})


# ------------------------------------------------------------------ 오늘의 황당 규칙 (2026-12-29, 모두 [제안])
## 요일마다 규칙이 달라지는 3분짜리 판. 일반 무대(성 마당)를 빌려 쓰고 보스·룬·포위는 없어요. 규칙 목록은 scripts/odd_day.gd.
const ODD_STAGE := 0
const ODD_ICE_GRIP := 1.7           # 얼음 바닥에서 속도가 붙고 멈추는 빠르기 (작을수록 더 미끄러워요)
const ODD_RAIN_EVERY := 1.6         # 똥비 날 아이템이 떨어지는 간격(초)
static var odd_mode := ""           # 황당 규칙 창이 켜 두면 서바이버 화면이 그 규칙으로 시작해요 (한 번 쓰고 꺼요)
static var from_odd := false        # 황당 규칙 창에서 캐릭터 고르기로 들어왔으면 true
var odd := ""                       # 지금 판의 규칙 id ("" = 일반 판)
var _odd_vel := Vector2.ZERO
var _odd_rain_t := 1.0


func start_odd(id: String) -> void:
	odd = id
	boss_spawned = true
	_mid_index = MID_BOSSES.size()
	rune_plan = []
	match id:
		"kingfart":
			bonus.area *= 3.0
		"tiny":
			bonus.speed *= 1.35
		"feast":
			bonus.xp *= 2.0


func odd_spawn_mult() -> float:
	match odd:
		"kingfart":
			return 1.25
		"slow":
			return 2.0
		"sweep":
			return 1.3
	return 1.0


func odd_modify(e: Dictionary) -> void:
	if e.boss:
		return
	match odd:
		"tiny":    # 적은 거대: 몸이 커지고 느려요
			e.radius *= 1.75
			e.hp *= 1.5
			e.speed *= 0.8
		"slow":
			e.speed *= 0.5
		"sweep":
			e.hp *= 0.5
	e.max_hp = e.hp


func _odd_tick(delta: float, _ev: Array) -> void:
	if odd == "rain":    # 하늘에서 아이템이 와르르: 영웅 둘레 아무 곳에 떨어져요
		_odd_rain_t -= delta
		if _odd_rain_t <= 0.0:
			_odd_rain_t = ODD_RAIN_EVERY
			var kinds := ["heal", "magnet", "bread", "rocket", "atkbean", "defbean"]
			var w := [1, 1, 3, 3, 2, 2]
			var tot := 0
			for x in w:
				tot += int(x)
			var r := rng.randi() % tot
			var k := 0
			for i in w.size():
				r -= int(w[i])
				if r < 0:
					k = i
					break
			var p := hero + Vector2.from_angle(rng.randf() * TAU) * (120.0 + rng.randf() * 260.0)
			var half := ARENA / 2.0 - 60.0
			if items.size() < 16:
				items.append({"kind": kinds[k], "pos": p.clamp(Vector2(-half, -half), Vector2(half, half)), "age": 0.0, "fall": 0.6})


func boss() -> Dictionary:
	for e in enemies:
		if e.kind == "demon":
			return e
	return {}


func _spawn(delta: float, ev: Array) -> void:
	if tower:
		_tower_tick(delta, ev)
	elif raid:
		_raid_tick(delta, ev)
	else:
		_boss_skill_tick(delta, ev)
	while _mid_index < MID_BOSSES.size() and time >= MID_BOSSES[_mid_index][0]:
		var mb: Array = MID_BOSSES[_mid_index]
		_mid_index += 1
		if String(mb[1]) in Remote.mid_boss_off():
			continue    # 원격 설정으로 잠시 끈 중간 보스
		mid_spawned = true
		var c := spawn_enemy(mb[1], _edge_point())
		ev.append({"type": "boss", "enemy": c, "text": String(STAGE_BOSSES[stage][mb[1]][1])})
	if not boss_spawned and time >= BOSS_TIME:
		boss_spawned = true
		var d := spawn_enemy("demon", _edge_point())
		ev.append({"type": "boss", "enemy": d, "text": String(STAGES[stage].boss_line)})
	# 포위 공격: 1분 30초부터 1분마다 똥 무사들이 빙 둘러싸요 (도망만 다니면 갇혀요)
	_ring_t += delta
	if time >= 80.0 and _ring_t >= 45.0 and revive_calm <= 0.0 and not raid and not tower and odd == "":    # 중간 보스(1분마다)와 같은 때 몰려오지 않게
		_ring_t = 0.0
		var cnt := mini(18 + int(pace()) * 3, 48)
		for i in cnt:
			if enemies.size() >= ENEMY_CAP:
				break
			var kind := "brute" if (i % 6 == 0 and pace() > 4.0) else "warrior"
			spawn_enemy(kind, hero + Vector2.from_angle(TAU * i / cnt) * 620.0)
		ev.append({"type": "surround"})
	# 1분마다 더 많이 (처음 1초에 1.3마리 → 9분에 약 8마리)
	var rate := 1.3 + pace() * 0.75
	if boss_spawned and not endless:
		rate *= 0.6    # 대마왕과 싸우는 동안은 조금 덜
	rate *= 1.0 + overtime() * 0.35    # 5분 뒤엔 훨씬 많이
	rate *= hard_mult("hard_spawn_mult")
	if tower:
		rate *= tower_spawn_mult()
	if odd != "":
		rate *= odd_spawn_mult()
	if revive_calm > 0.0:
		rate *= 0.3    # 부활 뒤 잠깐은 적이 조금만 와요
	_spawn_acc += rate * delta
	while _spawn_acc >= 1.0:
		_spawn_acc -= 1.0
		if enemies.size() >= ENEMY_CAP:
			_spawn_acc = 0.0
			break
		var kind := "warrior"
		var r := rng.randf()
		if time > 30.0 and r < 0.28:
			kind = "runner"
		elif time > 75.0 and r > (0.9 if time < BOSS_TIME else 0.8):
			kind = "brute"
		elif _archer_ok() and rng.randf() < Remote.num("archer_rate"):
			kind = "archer"
		elif _mortar_ok() and rng.randf() < Remote.num("mortar_rate"):
			kind = "mortar"
		spawn_enemy(kind, _edge_point())


# ------------------------------------------------------------------ 혼자 하는 레이드 (2026-12-01 아드님 제안, 모두 [제안])
## 돌연변이 똥드래곤 한 마리와 혼자 싸워요. 제한 시간 안에 체력을 다 깎으면 클리어.
## 60초마다 한 번 예고 동그라미가 뜨고, 2초 뒤에 큰 내려찍기. 피하면 안 아파요.
## 숫자(체력·공격력·간격·비용·보상·시간·횟수)는 모두 원격 설정 raid_* 예요.
const RAID_STAGE := 5              # 드래곤 둥지 무대를 빌려 써요
const RAID_MINION_MULT := 1.5      # 곁에 나오는 졸개 세기 (일반 무대 배수 대신)
const RAID_WARN := 2.2             # 예고 동그라미가 떠 있는 시간 (초)
const RAID_SLAM_R := 300.0         # 내려찍기 범위
## 레이드 보스 표: kind -> 원격 설정 칸 이름. 새 보스는 여기와 BOSS_NAMES, 3D 모델만 더하면 돼요.
const RAID_BOSSES := {
	"mutant": {"hp": "raid_boss_hp", "dmg": "raid_boss_dmg", "interval": "raid_attack_interval", "grade": "raid_reward_grade", "rings": 1, "ring_r": 300.0},
	"octo": {"hp": "raid2_boss_hp", "dmg": "raid2_boss_dmg", "interval": "raid2_attack_interval", "grade": "raid2_reward_grade", "rings": 5, "ring_r": 150.0},
}
static var raid_pick := "mutant"    # 레이드 창에서 고른 보스 (한 판 시작할 때 읽어요)
var raid_kind := "mutant"
var raid_rings: Array = []         # 지금 예고 중인 동그라미 자리들
static var from_raid := false      # 레이드 창에서 캐릭터 고르기로 들어왔으면 true (시작·뒤로 누르면 레이드 창으로 돌아가요)
static var raid_mode := false      # 레이드 창이 켜 두면 서바이버 화면이 레이드로 시작해요 (한 번 쓰고 꺼요)
var raid := false
var raid_won := false
var raid_slams := 0
var raid_warn_left := 0.0
var raid_warn_pos := Vector2.ZERO
var _raid_next := 0.0
var _raid_started := false


# ------------------------------------------------------------------ 무한의 탑 (2026-12-13 주인님 "무한의 탑 같은 장르", 모두 [제안])
## 층을 하나씩 올라가요. 보통 층은 tower_floor_sec 초 버티기, 5층마다 중간 보스·10층마다 대마왕을 쓰러뜨려야 다음 층.
## 층 수는 끝이 없고(주인님 "층수는 무한이야") 오를수록 적이 계속 세져요. 10층마다 체크포인트(다음 도전은 거기서 시작).
## 숫자는 원격 설정 tower_*.
const TOWER_STAGE := 0               # 성 마당 무대를 빌려 써요 (적 세기는 층으로만 정해져요)
const TOWER_CONDS := ["", "fast", "swarm", "tough"]    # 층 조건: 보통 / 빠른 적 / 떼거리 / 단단한 적
const TOWER_COND_NAME := {"": "", "fast": "빠른 적 층", "swarm": "떼거리 층", "tough": "단단한 적 층"}
const TOWER_BOSS_KINDS := ["bat", "golem", "wyrm", "captain"]
static var tower_mode := false       # 탑 창이 켜 두면 서바이버 화면이 탑으로 시작해요 (한 번 쓰고 꺼요)
static var rank_from_tower := false    # 탑 창의 '순위표' 버튼으로 순위표에 들어왔으면 true (닫으면 탑 창으로)
static var from_tower := false       # 탑 창에서 캐릭터 고르기로 들어왔으면 true
var tower := false
var tower_floor := 1
var tower_start := 1
var tower_floor_t := 0.0
var tower_cond := ""
var tower_boss_up := false           # 이 층 보스를 이미 내보냈는지
var tower_picks: Array = []          # 이번 도전에서 고른 카드들 (체크포인트 때 스킬 세트로 저장해요)
var tower_snapshot: Dictionary = {}  # 방금 찍은 체크포인트의 스킬 세트 {floor, hero, level, picks}
var tower_checkpoint_new := 0        # 이번 판에서 새로 찍은 체크포인트(층) 중 가장 높은 것


## 시작 층(체크포인트)을 받아 탑으로 시작: 중간 보스·대마왕·룬 없이 층 규칙만. 늦게 시작해도 약하지 않게 레벨을 미리 올려 줘요.
func start_tower(first_floor: int, snap := {}) -> void:
	tower = true
	tower_floor = maxi(first_floor, 1)
	tower_start = tower_floor
	boss_spawned = true
	_mid_index = MID_BOSSES.size()
	rune_plan = []
	_tower_enter_floor()
	if not snap.is_empty() and String(snap.get("hero", "")) == hero_id and int(snap.get("floor", 0)) == tower_floor:
		_tower_restore(snap)    # 지난 체크포인트에서 저장한 스킬 세트로 바로 시작
		return
	var want := 1 + int(floorf(float(tower_floor - 1) * Remote.num("tower_catchup_lv")))
	if want > 1:
		var need := 0
		var lv := 1
		while lv < want:
			need += xp_needed_at(lv)
			lv += 1
		xp = need
		if xp >= xp_needed():
			_level_up()


## 저장해 둔 카드들을 그대로 다시 적용해요 (스킬·진화·능력치·특성, 레벨까지)
func _tower_restore(snap: Dictionary) -> void:
	for p in snap.picks:
		var id: String = String(p.id)
		match String(p.k):
			"weapon":
				weapons[id] = int(weapons.get(id, 0)) + 1
			"evolve":
				evolved[id] = true
			"passive":
				passives[id] = int(passives.get(id, 0)) + 1
				_apply_passive(id)
			"trait":
				_apply_trait(id)
		tower_picks.append({"k": p.k, "id": id})
	level = maxi(int(snap.level), level)
	xp = 0
	hp = max_hp


func xp_needed_at(lv: int) -> int:
	return int(round((5 + (lv - 1) * 6 + int(pow(lv - 1, 1.65))) * 1.1))


func tower_is_boss_floor() -> bool:
	return tower_floor % 5 == 0


func tower_big_boss() -> bool:
	return tower_floor % 10 == 0


## 층이 오를수록 끝없이 세져요: 1 + 완만한 직선 + 가속 항
func tower_power() -> float:
	var f := float(tower_floor - 1)
	return (1.0 + f * Remote.num("tower_lin") + Remote.num("tower_acc") * pow(f, 1.7)) * pow(Remote.num("tower_streak_mult"), tower_streak()) * pow(1.0 + Remote.num("tower_ramp"), minf(float(maxi(tower_floor - tower_start, 0)), 40.0))    # 가속 배수는 이번 도전에서 올라간 층만큼만 (이어하기는 0부터)


## 이번 도전에서 쓰러지지 않고 연속으로 올라간 층이 3개 늘 때마다 1단계 [제안: 2026-12-14 오빠 "3층을 올라가면 굉장히 강해지고"]
func tower_streak() -> int:
	return mini(maxi(tower_floor - tower_start, 0) / maxi(int(Remote.num("tower_streak_floors")), 1), 15)    # 숫자가 터지지 않게 15단계에서 멈춰요


func tower_pace() -> float:
	return clampf(0.5 + float(tower_floor) * 0.3, 0.5, 10.0)


func tower_spawn_mult() -> float:
	var m := 1.0 + minf(float(tower_floor) * 0.01, 0.6)
	if tower_cond == "swarm":
		m *= 1.6
	if tower_is_boss_floor():
		m *= 0.5
	return m


func tower_modify(e: Dictionary) -> void:
	if e.boss:
		return
	match tower_cond:
		"fast":
			e.speed *= 1.3
		"swarm":
			e.hp *= 0.7
		"tough":
			e.hp *= 1.5
			e.dmg *= 1.15
	e.max_hp = e.hp


func _tower_enter_floor() -> void:
	tower_floor_t = 0.0
	tower_boss_up = false
	tower_cond = "" if tower_is_boss_floor() or tower_floor <= 2 else String(TOWER_CONDS[rng.randi() % TOWER_CONDS.size()])


func tower_boss_kind() -> String:
	return "demon" if tower_big_boss() else String(TOWER_BOSS_KINDS[(tower_floor / 5 - 1) % TOWER_BOSS_KINDS.size()])


func tower_boss_alive() -> bool:
	for e in enemies:
		if e.boss and e.hp > 0.0:
			return true
	return false


func _tower_tick(delta: float, ev: Array) -> void:
	tower_floor_t += delta
	if tower_is_boss_floor():
		if not tower_boss_up:
			tower_boss_up = true
			var kind := tower_boss_kind()
			var b := spawn_enemy(kind, _edge_point())
			var line: String = String(STAGES[stage].boss_line) if kind == "demon" else String(STAGE_BOSSES[stage][kind][1])
			ev.append({"type": "boss", "enemy": b, "text": line})
		var timeout := tower_floor_t >= Remote.num("tower_boss_timeout")
		if not tower_boss_alive() or timeout:
			if timeout:
				for e in enemies.duplicate():
					if e.boss:
						enemies.erase(e)    # 못 잡은 보스는 사라져요 (보상 없음)
			_tower_clear(ev)
	elif tower_floor_t >= Remote.num("tower_floor_sec"):
		_tower_clear(ev)


func _tower_clear(ev: Array) -> void:
	var cleared := tower_floor
	var cp := cleared % 10 == 0
	if cp:
		tower_checkpoint_new = cleared + 1    # 10층을 깨면 다음 도전은 그 위층에서 시작
		tower_snapshot = {"floor": cleared + 1, "hero": hero_id, "level": level, "picks": tower_picks.duplicate(true)}
	for e in enemies:
		if not e.boss:
			e.hp = 0.0    # 졸개는 쓸려 나가요 (경험치는 그대로)
	hp = minf(max_hp, hp + max_hp * Remote.num("tower_heal"))
	var old_streak := tower_streak()
	tower_floor += 1
	_tower_enter_floor()
	ev.append({"type": "tower_floor", "cleared": cleared, "floor": tower_floor, "checkpoint": cp, "cond": tower_cond, "streak": tower_streak(), "streak_up": tower_streak() > old_streak})


func raid_time() -> float:
	return Remote.num("raid_time")


## 레이드로 시작: 중간 보스·대마왕·룬 없이 돌연변이 똥드래곤만
func start_raid(kind := "mutant") -> void:
	raid = true
	raid_kind = kind if RAID_BOSSES.has(kind) else "mutant"
	boss_spawned = true
	_mid_index = MID_BOSSES.size()
	rune_plan = []
	_raid_next = Remote.num(RAID_BOSSES[raid_kind].interval)


func raid_boss() -> Dictionary:
	for e in enemies:
		if e.kind == raid_kind:
			return e
	return {}


func _raid_tick(delta: float, ev: Array) -> void:
	if not _raid_started:
		_raid_started = true
		var m := spawn_enemy(raid_kind, hero + Vector2(0, -420))
		ev.append({"type": "boss", "enemy": m, "text": "돌연변이 똥드래곤: 부글부글! 내 거품을 건드리지 마!" if raid_kind == "mutant" else "먹물 똥문어: 먹물 비 나가신다! 빨간 동그라미를 피해라!"})
	if raid_boss().is_empty():
		return
	if raid_warn_left > 0.0:
		raid_warn_left -= delta
		if raid_warn_left <= 0.0:
			_raid_slam(ev)
		return
	_raid_next -= delta
	if _raid_next <= 0.0:
		var spec: Dictionary = RAID_BOSSES[raid_kind]
		_raid_next = Remote.num(spec.interval)
		raid_warn_left = RAID_WARN
		raid_warn_pos = hero    # 지금 서 있는 곳! 움직이면 피해요
		raid_rings = [raid_warn_pos]
		# 먹물 똥문어: 서 있는 곳 하나 + 둘레에 먹물 방울 몇 개 더 (빈 틈으로 피해요)
		for i in int(spec.rings) - 1:
			var a := TAU * (float(i) + rng.randf()) / float(int(spec.rings) - 1)
			raid_rings.append(hero + Vector2(cos(a), sin(a)) * rng.randf_range(260.0, 520.0))
		for i in raid_rings.size():
			ev.append({"type": "raid_warn", "pos": raid_rings[i], "radius": float(spec.ring_r), "add": i > 0})


func _raid_slam(ev: Array) -> void:
	raid_slams += 1
	var spec: Dictionary = RAID_BOSSES[raid_kind]
	var rr: float = spec.ring_r
	var inside := false
	if raid_rings.is_empty():
		raid_rings = [raid_warn_pos]
	for i in raid_rings.size():
		var p: Vector2 = raid_rings[i]
		ev.append({"type": "raid_slam", "pos": p, "radius": rr, "add": i > 0})
		if hero.distance_to(p) < rr + HERO_RADIUS:
			inside = true
	raid_rings = []
	if inside and invuln <= 0.0 and god_left <= 0.0 and not _charm_block(ev):
		var guard: float = bonus.armor + (0.15 if evolved.has("thorns") else 0.0) + 0.03 * lv_of("musclearmor")
		var taken: float = Remote.num(spec.dmg) * maxf(0.4, 1.0 - guard) * user_hurt * bean_def_mult() / affinity()
		hp -= taken
		invuln = HURT_INVULN
		ev.append({"type": "hurt", "dmg": taken, "pos": hero})


# ------------------------------------------------------------------ 원거리 똥 (2026-12-13 주인님 "원거리 적, 3분 뒤부터", 모두 [제안])
## 멀리(ARCHER_KEEP_MIN~MAX)서 서서 겨눠요: 예고 줄(ARCHER_WIND초)이 뜨고, 줄 방향으로 느린 탄 한 발. 줄 옆으로 비키면 안 아파요.
## 숫자는 원격 설정 archer_* (시작 시각·등장 확률·최대 수·탄 속도·피해 배수·간격). 어려움 모드도 같은 규칙이에요.
const ARCHER_KEEP_MIN := 330.0
const ARCHER_KEEP_MAX := 470.0
const ARCHER_WIND := 0.9
const MORTAR_WIND := 1.4
const ARCHER_SHOT_R := 15.0
const ARCHER_SHOT_LIFE := 4.5
var eshots: Array = []    # {id, pos, vel, dmg, life}
var _next_shot_id := 1


func _archer_ok() -> bool:
	if raid or not Remote.on("archer") or time < Remote.num("archer_start_sec"):
		return false
	var n := 0
	for e in enemies:
		if e.kind == "archer":
			n += 1
	# 처음엔 2마리, 45초마다 한 마리씩 늘어 archer_max까지
	return n < mini(int(Remote.num("archer_max")), 2 + int((time - Remote.num("archer_start_sec")) / 45.0))


## 포격 똥: 시작 mortar_start_sec 뒤부터, 처음엔 1마리, 60초마다 한 마리씩 늘어 mortar_max까지
func _mortar_ok() -> bool:
	if raid or not Remote.on("mortar") or time < Remote.num("mortar_start_sec"):
		return false
	var n := 0
	for e in enemies:
		if e.kind == "mortar":
			n += 1
	return n < mini(int(Remote.num("mortar_max")), 1 + int((time - Remote.num("mortar_start_sec")) / 60.0))


## 포격 똥 걸음: 영웅과 거리를 두고 서서, 예고(동그라미)를 띄운 뒤 터뜨려요. 예고 동안 멈춰요.
func _mortar_step(e: Dictionary, d: float, spd: float, delta: float, ev: Array) -> float:
	if float(e.get("wind", 0.0)) > 0.0:
		e.wind = float(e.wind) - delta
		if e.wind <= 0.0:
			e.wind = 0.0
			var r := Remote.num("mortar_r")
			var zone := {"shape": "circle", "pos": e.aim_pos, "r": r, "at": 0.0, "i": 0}
			ev.append({"type": "mortar_fire", "id": e.id, "zone": zone})
			if hero.distance_to(e.aim_pos) < r + HERO_RADIUS and invuln <= 0.0 and god_left <= 0.0 and not _charm_block(ev):
				var guard: float = bonus.armor + (0.15 if evolved.has("thorns") else 0.0) + 0.03 * lv_of("musclearmor")
				var taken: float = float(e.dmg) * Remote.num("mortar_dmg") * maxf(0.4, 1.0 - guard) * user_hurt * bean_def_mult()
				hp -= taken
				invuln = HURT_INVULN
				ev.append({"type": "hurt", "dmg": taken, "pos": hero})
			e.shot_cd = Remote.num("mortar_cd") * (0.85 + rng.randf() * 0.3)
		return 0.0
	e.shot_cd = float(e.get("shot_cd", 3.0)) - delta
	if e.shot_cd <= 0.0 and d < 900.0 and revive_calm <= 0.0 and god_left <= 0.0:
		e.wind = MORTAR_WIND
		e.aim_pos = hero
		var zone := {"shape": "circle", "pos": hero, "r": Remote.num("mortar_r"), "at": MORTAR_WIND, "i": 0}
		ev.append({"type": "mortar_warn", "id": e.id, "zones": [zone]})
		return 0.0
	if d < ARCHER_KEEP_MIN + 40.0:
		return -spd
	if d <= ARCHER_KEEP_MAX + 40.0:
		return 0.0
	return spd


## 걸음: 양수 = 다가감, 음수 = 뒤로 물러남(부호), 0 = 서서 겨눔. 예고 중엔 멈춰요.
func _archer_step(e: Dictionary, d: float, spd: float, delta: float, ev: Array) -> float:
	if float(e.get("wind", 0.0)) > 0.0:
		e.wind = float(e.wind) - delta
		if e.wind <= 0.0:
			e.wind = 0.0
			var dir := Vector2.from_angle(float(e.aim))
			var sh := {"id": _next_shot_id, "pos": e.pos + dir * 26.0, "vel": dir * Remote.num("archer_shot_speed"),
				"dmg": float(e.dmg) * Remote.num("archer_dmg"), "life": ARCHER_SHOT_LIFE}
			_next_shot_id += 1
			eshots.append(sh)
			e.shot_cd = Remote.num("archer_cd") * (0.85 + rng.randf() * 0.3)
			ev.append({"type": "eshot", "id": e.id, "shot": sh})
		return 0.0
	e.shot_cd = float(e.get("shot_cd", 2.0)) - delta
	if e.shot_cd <= 0.0 and d < 900.0 and revive_calm <= 0.0 and god_left <= 0.0:
		e.wind = ARCHER_WIND
		e.aim = (hero - e.pos).angle()
		ev.append({"type": "eshot_warn", "id": e.id, "pos": e.pos, "ang": e.aim, "at": ARCHER_WIND})
		return 0.0
	if d < ARCHER_KEEP_MIN:
		return -spd
	if d <= ARCHER_KEEP_MAX:
		return 0.0
	return spd


func _eshots_tick(delta: float, ev: Array) -> void:
	for sh in eshots.duplicate():
		sh.pos += sh.vel * delta
		sh.life = float(sh.life) - delta
		if sh.has("back"):    # 똥건 배에 맞고 튕겨 나간 총알: 이제 적이 맞아요
			_src = "musclearmor"
			for e in enemies:
				if e.hp > 0.0 and (e.pos as Vector2).distance_to(sh.pos) < float(e.radius) + ARCHER_SHOT_R:
					damage(e, 15.0, ev, 60.0)
					sh.life = 0.0
					break
			if float(sh.life) <= 0.0:
				eshots.erase(sh)
				ev.append({"type": "eshot_end", "sid": sh.id, "hit": false})
			continue
		var hit: bool = hero.distance_to(sh.pos) < ARCHER_SHOT_R + HERO_RADIUS
		if hit and (invuln > 0.0 or god_left > 0.0):
			continue    # 무적이면 그냥 통과
		if hit and int(muscle_lv.belly) > 0 and rng.randf() < float(MUSCLE_DEFLECT[int(muscle_lv.belly)]):
			sh.vel = ((sh.pos - hero).normalized() if sh.pos != hero else -(sh.vel as Vector2).normalized()) * (sh.vel as Vector2).length() * 1.5
			sh.life = 1.2
			sh.back = true
			_muscle_add("belly", 0.5)
			ev.append({"type": "deflect", "pos": sh.pos})
			continue
		if hit:
			if not _charm_block(ev):
				var guard: float = bonus.armor + (0.15 if evolved.has("thorns") else 0.0) + 0.03 * lv_of("musclearmor")
				var taken: float = float(sh.dmg) * maxf(0.4, 1.0 - guard) * user_hurt * bean_def_mult() / affinity()
				hp -= taken
				invuln = HURT_INVULN
				ev.append({"type": "hurt", "dmg": taken, "pos": hero})
			sh.life = 0.0
		if float(sh.life) <= 0.0:
			eshots.erase(sh)
			ev.append({"type": "eshot_end", "sid": sh.id, "hit": hit})


# ------------------------------------------------------------------ 보스 고유 스킬 (2026-12-06 주인님 "보스들 스킬 하나씩", 모두 [제안])
## 보스마다 자기만의 공격 하나. 바닥에 빨간 예고가 뜨고 warn 초 뒤에 터져요. 예고 밖으로 비키면 안 아파요.
## 피해 = 보스 몸통 피해(dmg) x 스킬별 dmg 배수 x 원격 설정 boss_skill_dmg, 쿨타임 x 원격 설정 boss_skill_cd,
## 끄기: 원격 설정 switches.boss_skill. 모양: circle(원) / donut(가운데가 안전한 띠) / lane(긴 줄).
## 표(이름·예고·피해·쿨타임)는 docs/boss-skills.md
const BOSS_SKILL_FIRST := 4.0        # 보스가 나오고 첫 스킬까지 (초)
const BOSS_SKILLS := {
	"bat": {"name": "초음파 링", "warn": 1.4, "cd": 11.0, "dmg": 1.0},
	"golem": {"name": "바위 쿵", "warn": 1.6, "cd": 13.0, "dmg": 1.4},
	"wyrm": {"name": "세 갈래 숨결", "warn": 1.4, "cd": 12.0, "dmg": 1.1},
	"captain": {"name": "돌격 베기", "warn": 1.3, "cd": 10.0, "dmg": 1.2},
	"demon": {"name": "어둠 십자 폭발", "warn": 1.5, "cd": 10.0, "dmg": 1.5},
	"dragon": {"name": "불꽃 별", "warn": 1.7, "cd": 11.0, "dmg": 1.6},    # 6·7·10번 무대 마지막 똥 드래곤
	# 2026-12-13 주인님 "중간보스들과 마지막 보스 추가스킬" [제안]: 보스마다 두 번째 스킬 (첫 스킬과 번갈아 써요)
	"bat_b": {"name": "박쥐 떼 급강하", "warn": 1.2, "cd": 11.0, "dmg": 0.9},
	"golem_b": {"name": "지진 줄기", "warn": 1.7, "cd": 13.0, "dmg": 1.2},
	"wyrm_b": {"name": "불덩이 비", "warn": 1.3, "cd": 12.0, "dmg": 1.0},
	"captain_b": {"name": "회오리 베기", "warn": 1.4, "cd": 10.0, "dmg": 1.2},
	"demon_b": {"name": "암흑 구슬 소나기", "warn": 1.3, "cd": 10.0, "dmg": 1.2},
	"dragon_b": {"name": "포효 파동", "warn": 1.5, "cd": 11.0, "dmg": 1.4},
}


## 이 보스의 스킬 표 키 (마지막 보스가 똥 드래곤인 무대는 dragon)
func boss_skill_key(kind: String) -> String:
	if kind == "demon" and is_dragon_stage():
		return "dragon"
	return kind


## 예고 모양들. pos 기준: circle/donut = 가운데, lane = 시작점. at = 예고가 뜨고 터지기까지 (초)
func boss_skill_zones(key: String, e: Dictionary) -> Array:
	var w: float = BOSS_SKILLS[key].warn
	var to: Vector2 = hero - e.pos
	var a := to.angle() if to.length() > 1.0 else 0.0
	var z: Array = []
	match key:
		"bat":    # 영웅 둘레 띠: 가운데(150)는 안전, 그 밖 340까지가 위험
			z.append({"shape": "donut", "pos": hero, "rin": 150.0, "r": 340.0, "at": w})
		"golem":
			z.append({"shape": "circle", "pos": hero, "r": 190.0, "at": w})
		"wyrm":    # 보스에서 영웅 쪽으로 세 갈래
			for k in [-0.5, 0.0, 0.5]:
				z.append({"shape": "lane", "pos": e.pos, "ang": a + k, "len": 950.0, "r": 55.0, "at": w})
		"captain":
			z.append({"shape": "lane", "pos": e.pos, "ang": a, "len": 1100.0, "r": 90.0, "at": w})
		"demon":    # 영웅 자리 십자, 뒤이어 비스듬한 십자 (더 화려하게)
			for k in 2:
				z.append({"shape": "lane", "pos": hero - Vector2.from_angle(k * PI / 2.0) * 700.0, "ang": k * PI / 2.0, "len": 1400.0, "r": 70.0, "at": w})
			for k in 2:
				var ang := PI / 4.0 + k * PI / 2.0
				z.append({"shape": "lane", "pos": hero - Vector2.from_angle(ang) * 700.0, "ang": ang, "len": 1400.0, "r": 70.0, "at": w + 0.8})
		"dragon":    # 보스에서 여섯 방향 불줄기, 뒤이어 영웅 둘레 띠
			for k in 6:
				z.append({"shape": "lane", "pos": e.pos, "ang": a + k * PI / 3.0, "len": 1000.0, "r": 42.0, "at": w})
			z.append({"shape": "donut", "pos": hero, "rin": 170.0, "r": 380.0, "at": w + 0.9})
		"bat_b":    # 영웅 둘레에 작은 원 다섯 개가 차례로 (가만히 서 있지 말기)
			for k in 5:
				z.append({"shape": "circle", "pos": hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 380.0), "r": 95.0, "at": w + k * 0.22})
		"golem_b":    # 영웅 양옆을 지나는 두 줄 (가운데는 안전), 가로 또는 세로
			var ang := 0.0 if rng.randf() < 0.5 else PI / 2.0
			for sgn in [-1.0, 1.0]:
				var off: Vector2 = Vector2.from_angle(ang + PI / 2.0) * 190.0 * float(sgn)
				z.append({"shape": "lane", "pos": hero + off - Vector2.from_angle(ang) * 800.0, "ang": ang, "len": 1600.0, "r": 75.0, "at": w})
		"wyrm_b":    # 불덩이 여섯 개가 하늘에서 쿵쿵쿵
			for k in 6:
				z.append({"shape": "circle", "pos": hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40.0, 480.0), "r": 105.0, "at": w + k * 0.3})
		"captain_b":    # 보스 둘레가 위험(멀리 비켜요), 뒤이어 영웅 쪽 베기 줄
			z.append({"shape": "circle", "pos": e.pos, "r": 300.0, "at": w})
			z.append({"shape": "lane", "pos": e.pos, "ang": a, "len": 1000.0, "r": 80.0, "at": w + 0.9})
		"demon_b":    # 어둠 구슬 여덟 개 → 마지막에 영웅 서 있던 자리 큰 폭발
			for k in 8:
				z.append({"shape": "circle", "pos": hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60.0, 440.0), "r": 110.0, "at": w + k * 0.18})
			z.append({"shape": "circle", "pos": hero, "r": 240.0, "at": w + 1.9})
		"dragon_b":    # 보스 둘레 두 겹 파동: 가운데 안전 → 바깥 띠 사이 틈으로 피해요
			z.append({"shape": "donut", "pos": e.pos, "rin": 220.0, "r": 440.0, "at": w})
			z.append({"shape": "donut", "pos": e.pos, "rin": 500.0, "r": 760.0, "at": w + 0.9})
	for i in z.size():
		z[i]["i"] = i
	return z


func _zone_hits_hero(z: Dictionary) -> bool:
	var p: Vector2 = z.pos
	match String(z.shape):
		"circle":
			return hero.distance_to(p) < float(z.r) + HERO_RADIUS
		"donut":
			var d := hero.distance_to(p)
			return d + HERO_RADIUS > float(z.rin) and d - HERO_RADIUS < float(z.r)
		_:
			var dir := Vector2.from_angle(float(z.ang))
			var t := clampf((hero - p).dot(dir), 0.0, float(z.len))
			return hero.distance_to(p + dir * t) < float(z.r) + HERO_RADIUS
	return false


func _boss_skill_tick(delta: float, ev: Array) -> void:
	if not Remote.on("boss_skill"):
		return
	for e in enemies:
		if not e.boss or not e.has("hp"):
			continue
		var key := boss_skill_key(String(e.kind))
		if not BOSS_SKILLS.has(key):
			continue
		if not e.has("skill_cd"):
			e.skill_cd = BOSS_SKILL_FIRST
		if not e.has("skill_zones"):
			# 두 번째 스킬이 있으면 첫 스킬과 번갈아 써요 (원격 switches.boss_skill_extra)
			e.skill_key = key + "_b" if (int(e.get("skill_n", 0)) % 2 == 1 and Remote.on("boss_skill_extra") and BOSS_SKILLS.has(key + "_b")) else key
		key = String(e.get("skill_key", key))
		var spec: Dictionary = BOSS_SKILLS[key]
		if e.has("skill_zones"):
			e.skill_t += delta
			var left := 0
			for z in e.skill_zones:
				if z.get("done", false):
					continue
				if e.skill_t < float(z.at):
					left += 1
					continue
				z.done = true
				ev.append({"type": "bskill_fire", "id": e.id, "zone": z})
				if _zone_hits_hero(z) and invuln <= 0.0 and god_left <= 0.0 and not _charm_block(ev):
					var guard: float = bonus.armor + (0.15 if evolved.has("thorns") else 0.0) + 0.03 * lv_of("musclearmor")
					var taken: float = maxf(float(e.dmg), 1.0) * float(spec.dmg) * Remote.num("boss_skill_dmg") * maxf(0.4, 1.0 - guard) * user_hurt * bean_def_mult() / affinity()
					hp -= taken
					invuln = HURT_INVULN
					ev.append({"type": "hurt", "dmg": taken, "pos": hero})
			if left == 0:
				e.erase("skill_zones")
				e.skill_t = -1.0
		else:
			if revive_calm > 0.0 or god_left > 0.0:
				continue
			e.skill_cd -= delta
			if e.skill_cd <= 0.0:
				var phase := 0.75 if float(e.hp) < float(e.max_hp) * 0.5 else 1.0    # 체력 반 아래면 더 자주
				e.skill_cd = float(spec.cd) * phase * Remote.num("boss_skill_cd") * (Remote.num("boss_skill_extra_cd") if key.ends_with("_b") else 1.0)
				e.skill_n = int(e.get("skill_n", 0)) + 1
				e.skill_zones = boss_skill_zones(key, e)
				e.skill_t = 0.0
				ev.append({"type": "bskill_warn", "id": e.id, "name": String(spec.name), "zones": e.skill_zones, "key": key})



## 서바이버 무대 (2026-11-28 사용자: "서바이버 챕터도 늘려주고", "챕터마다 배경음악도 다르게").
## 앞 무대에서 대마왕을 물리치면 다음 무대가 열려요. mult: 적 체력·공격·똥전 배수.
## 영웅 해금에 필요한 무대 ([제안] 2026-12-06): 무대 N의 대마왕을 물리쳐야 해요.
## 원격 설정 switches.hero_stage_lock 이 켜져 있을 때만 적용(오픈 때 켬). 값은 원격 설정 hero_stage 로 바꿀 수 있어요.
## 이미 연 영웅(저장 기록)은 그대로 열려 있어요.
static func hero_need_stage(id: String) -> int:
	if not Remote.on("hero_stage_lock"):
		return 0
	var d := int(HEROES[id].get("stage", 0))
	return maxi(0, Remote.hero_stage(id, d))


## 무대 조건을 채웠는지 (stages_open = 열린 무대 수, 무대 N 클리어 = 열린 무대가 N+1 이상)
static func hero_stage_ok(id: String, stages_open: int, already_open := false) -> bool:
	return already_open or stages_open - 1 >= hero_need_stage(id)


const STAGES := [
	{"name": "성 안 마당", "mult": 1.0, "coin": 0.86, "tip": "처음 가는 기본 무대", "ground": Color(0.3, 0.26, 0.29), "wall": Color(0.4, 0.36, 0.4), "fog": Color(0.14, 0.07, 0.12),
		"tint": Color(1, 1, 1), "props": "yard", "bricks": 1.0, "music": "happy", "boss_line": "똥 대마왕: 내 황금 변기를 지켜라!"},
	{"name": "방귀 숲", "mult": 1.35, "coin": 1.12, "tip": "적이 조금 세요", "ground": Color(0.27, 0.34, 0.17), "wall": Color(0.33, 0.22, 0.13), "fog": Color(0.07, 0.12, 0.05),
		"tint": Color(0.75, 1.05, 0.7), "props": "forest", "bricks": 0.0, "music": "forest", "boss_line": "똥 대마왕: 숲속 화장실은 내 거다!"},
	{"name": "꽁꽁 얼음 동굴", "mult": 1.7, "coin": 1.42, "tip": "적도 세고 똥전도 더 많아요", "ground": Color(0.45, 0.58, 0.7), "wall": Color(0.55, 0.68, 0.78), "fog": Color(0.1, 0.14, 0.22),
		"tint": Color(0.8, 0.92, 1.2), "props": "ice", "bricks": 0.5, "music": "icecave", "boss_line": "똥 대마왕: 에취! 엉덩이가 꽁꽁 얼었다!"},
	{"name": "부글부글 똥 화산", "mult": 2.1, "coin": 1.76, "tip": "더 세지고 똥전도 더 많아요", "ground": Color(0.22, 0.13, 0.11), "wall": Color(0.24, 0.14, 0.12), "fog": Color(0.22, 0.07, 0.03),
		"tint": Color(1.2, 0.82, 0.7), "props": "lava", "bricks": 0.0, "music": "volcano", "boss_line": "똥 대마왕: 앗 뜨거! 내 엉덩이 불났다!"},
	# 2026-11-29 사용자 "5장도 만들어두고"(서바이버 다섯 번째 무대, 제안): 원작의 드래곤 본거지. 화산보다 한 단계 세요.
	{"name": "드래곤 본거지", "mult": 2.6, "coin": 2.15, "tip": "보라 드래곤의 보물 동굴, 제일 세요", "ground": Color(0.22, 0.15, 0.28), "wall": Color(0.28, 0.18, 0.36), "fog": Color(0.14, 0.05, 0.2),
		"tint": Color(1.0, 0.85, 1.2), "props": "lair", "bricks": 0.0, "music": "lair", "boss_line": "똥 대마왕: 드래곤아! 내 황금 똥 보물을 지켜라!"},
	# 2026-11-30 주인님 "7장까지 추가 작업 해둬"(비공개 테스트에서 해 보기). 무대 6·7은 원작 6장(재도전)·7장(각성과 결말).
	# final: 5분 보스가 대마왕 대신 똥 드래곤이에요 (원작 6·7장 2차 보스). 둥지·제단 장식은 제안.
	{"name": "드래곤 재도전 둥지", "mult": 3.1, "coin": 2.58, "tip": "일주일 뒤, 더 세진 똥 드래곤이 기다려요", "ground": Color(0.34, 0.25, 0.19), "wall": Color(0.36, 0.24, 0.16), "fog": Color(0.18, 0.08, 0.14),
		"tint": Color(1.1, 0.9, 1.05), "props": "nest", "bricks": 0.0, "music": "nest", "final": "dragon", "boss_line": "똥 드래곤: 일주일 기다렸다! 이번엔 안 진다!"},
	{"name": "똥의 신 제단", "mult": 3.7, "coin": 3.07, "tip": "똥 드래곤을 물리치고 똥의 신으로 각성해요", "ground": Color(0.5, 0.42, 0.3), "wall": Color(0.62, 0.5, 0.28), "fog": Color(0.24, 0.17, 0.06),
		"tint": Color(1.15, 1.05, 0.8), "props": "altar", "bricks": 0.6, "music": "altar", "final": "dragon_final", "god": 1.3,
		"boss_line": "똥 드래곤: 마지막 싸움이다! 크아아앙!"},
	# 2026-12-01 주인님 "10장까지 만들어줘"(이야기책에서 벗어나도 됨). 무대 8·9·10은 모두 제안.
	# 7번보다 조금씩만 세져요 (x3.7 → 4.1 → 4.5 → 5.0). 10번 5분 보스는 그림자 똥 드래곤.
	{"name": "뭉게뭉게 구름 왕국", "mult": 4.1, "coin": 3.65, "tip": "하늘 위 구름 나라, 천둥 방귀 대마왕", "ground": Color(0.42, 0.54, 0.76), "wall": Color(0.8, 0.84, 0.94), "fog": Color(0.16, 0.28, 0.5),
		"tint": Color(0.95, 1.0, 1.08), "props": "cloud", "bricks": 0.0, "music": "cloud", "boss_line": "천둥 방귀 대마왕: 우르르 쾅! 구름 위 변기는 내 거다!"},
	{"name": "반짝반짝 우주 똥별", "mult": 4.5, "coin": 4.3, "tip": "별이 반짝이는 우주, 외계 똥들이 와요", "ground": Color(0.3, 0.28, 0.38), "wall": Color(0.2, 0.2, 0.32), "fog": Color(0.04, 0.03, 0.12),
		"tint": Color(0.9, 0.95, 1.2), "props": "space", "bricks": 0.0, "music": "space", "boss_line": "외계 똥 대마왕: 삐빅! 똥 제국 변기는 이제 우주 거다!"},
	{"name": "거꾸로 그림자 제국", "mult": 5.0, "coin": 5.16, "tip": "가장 센 무대, 그림자 똥 드래곤", "ground": Color(0.22, 0.2, 0.26), "wall": Color(0.16, 0.13, 0.2), "fog": Color(0.1, 0.04, 0.14),
		"tint": Color(0.95, 0.85, 1.15), "props": "shadow", "bricks": 1.0, "music": "shadow", "final": "dragon_shadow",
		"boss_line": "그림자 똥 드래곤: 빛이 있으면 그림자도 있지! 크르르!"},
]
static var current_stage := 0
var stage := 0


## 어려움 난이도 (2026-12-06): 일반 위에 적이 더 세고 똥전·드랍이 더 좋아요. 수치는 원격 설정 hard_*
var hard := false
var hell := false    # 지옥 (2026-12-13): 어려움 위 세 번째 난이도. hard도 같이 true예요 (어려움 전용 옷·룬·무대 구조를 같이 써요)


## 난이도 번호: 0 일반, 1 어려움, 2 지옥 (순위표 서버에 보내는 값)
func diff() -> int:
	return 2 if hell else (1 if hard else 0)


func set_hard(on: bool, on_hell := false) -> void:
	hard = on and not raid
	hell = hard and on_hell


func hard_mult(key: String) -> float:
	if hell:    # 지옥은 hard_* 대신 같은 이름의 hell_* 값을 써요 (hard_hp_mult → hell_hp_mult)
		return Remote.num(key.replace("hard_", "hell_"))
	return Remote.num(key) if hard else 1.0


## 일반 난이도에서만 곱하는 배수 (2026-12-14 오빠 "일반 0.9만큼 난이도 내려"): 어려움·지옥·탑·레이드는 그대로예요
func _normal_late_off() -> bool:
	return Remote.num("normal_late_off") > 0.5 and not (hard or tower or raid)


func normal_mult(key: String) -> float:
	return 1.0 if (hard or tower or raid) else Remote.num(key)


func set_stage(i: int) -> void:
	stage = clampi(i, 0, STAGES.size() - 1)
	current_stage = stage


## 6·7·10번 무대처럼 마지막 보스가 대마왕 대신 똥 드래곤인지
func is_dragon_stage() -> bool:
	return String(STAGES[stage].get("final", "")) != ""


## 마지막 무대인지
func is_last_stage() -> bool:
	return stage == STAGES.size() - 1


## 똥의 신 제단(7번)인지: 드래곤을 물리치면 똥의 신으로 각성 (무대 8~10이 생겨서 마지막 무대와 따로 봐요)
func is_god_stage() -> bool:
	return String(STAGES[stage].get("final", "")) == "dragon_final"


func stage_mult() -> float:
	if raid:
		return RAID_MINION_MULT
	return float(STAGES[stage].mult)


## 마당 장애물: 나무통, 깃대, 돌기둥, 우물. 왕자도 적도 지나가지 못해요 (2026-11-28 사용자: "우물 안 걸리고 통과").
## 3D 화면(view3d_survivor)도 이 목록을 보고 같은 자리에 그려요. kind: 0 나무통, 1 깃대, 2 돌기둥, 3 우물
const OBSTACLE_R := [40.0, 10.0, 52.0, 92.0]
static var _obstacles_by_stage := {}


static func obstacles() -> Array:
	if _obstacles_by_stage.has(current_stage):
		return _obstacles_by_stage[current_stage]
	var _obstacles: Array = []
	_obstacles_by_stage[current_stage] = _obstacles
	var r := RandomNumberGenerator.new()
	r.seed = 55 + current_stage * 101
	var half := ARENA / 2.0 - 150.0
	for i in 46:
		var p := Vector2(r.randf_range(-half, half), r.randf_range(-half, half))
		if p.length() < 300.0:
			continue
		var o := {"kind": i % 4, "pos": p, "r": OBSTACLE_R[i % 4], "red": i % 8 == 1, "rot": 0.0}
		if i % 4 == 1:
			o.rot = r.randf() * TAU
		_obstacles.append(o)
	return _obstacles


## 장애물 칸 목록 (2026-12-29 성능): 적 150마리가 장애물 46개를 전부 훑던 것을 256 크기 칸으로 나눠
## 내 칸 둘레 3x3 안의 장애물만 훑어요. 장애물 반지름(92)+적 반지름(80*0.8)이 칸보다 작아서 빠지는 게 없어요.
const OBST_CELL := 256.0
static var _obst_grid := {}    # 무대 번호 -> {칸 키 -> 장애물 목록}

static func obstacles_near(pos: Vector2) -> Array:
	var grid: Dictionary
	if _obst_grid.has(current_stage):
		grid = _obst_grid[current_stage]
	else:
		grid = {}
		_obst_grid[current_stage] = grid
		for o in obstacles():
			var cx := int(floor(o.pos.x / OBST_CELL))
			var cy := int(floor(o.pos.y / OBST_CELL))
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var k := (cx + dx) * 4096 + (cy + dy)
					if not grid.has(k):
						grid[k] = []
					grid[k].append(o)
	return grid.get(int(floor(pos.x / OBST_CELL)) * 4096 + int(floor(pos.y / OBST_CELL)), [])


## 장애물 안에 들어갔으면 밖으로 밀어내요
static func push_out(pos: Vector2, radius: float) -> Vector2:
	for o in obstacles():
		var d: Vector2 = pos - o.pos
		var minimum: float = o.r + radius
		var l := d.length()
		if l < minimum:
			pos = o.pos + (d / l if l > 0.01 else Vector2.RIGHT) * minimum
	return pos


## 화면 바로 밖: 왕자 둘레의 네모 테두리 (세로 화면 3D 카메라가 보는 곳보다 조금 넓어요.
## 카메라가 비스듬해서 위쪽이 더 멀리 보여요)
const SPAWN_MIN := Vector2(-760.0, -1500.0)
const SPAWN_MAX := Vector2(680.0, 640.0)

## 긴 폰은 세로로 더 보여요 (1.0 = 16:9). 적이 화면 안에서 갑자기 생기지 않게 위아래 테두리를 넓혀요.
var view_stretch := 1.0

func _edge_point() -> Vector2:
	var t := rng.randf()
	var p: Vector2
	var lo := Vector2(SPAWN_MIN.x, SPAWN_MIN.y * view_stretch)
	var hi := Vector2(SPAWN_MAX.x, SPAWN_MAX.y * view_stretch)
	match rng.randi() % 4:
		0:
			p = Vector2(lerpf(lo.x, hi.x, t), lo.y)
		1:
			p = Vector2(lerpf(lo.x, hi.x, t), hi.y)
		2:
			p = Vector2(lo.x, lerpf(lo.y, hi.y, t))
		_:
			p = Vector2(hi.x, lerpf(lo.y, hi.y, t))
	# 성벽 밖이면 반대쪽으로 (적이 벽을 뚫고 오지 않게)
	var half := ARENA / 2.0 - 60.0
	var q := hero + p
	if absf(q.x) > half:
		q.x = hero.x - p.x
	if absf(q.y) > half:
		q.y = hero.y - p.y
	return q.clamp(Vector2(-half, -half), Vector2(half, half))


const BOSS_CATCHUP_DIST := 800.0    # 이보다 멀면 보스가 왕자보다 빨리 따라와요
const TRIP_TIME := 0.7   # 바나나에 꽈당 넘어져 버둥거리는 시간
const DOT_TIME := 3.0    # 설사가 묻어 있는 시간
const DOT_TICK := 0.5    # 0.5초마다 아파요


func _move_enemies(delta: float, ev: Array) -> void:
	for e in enemies:
		e.flash = maxf(float(e.flash) - delta, 0.0)
		e.trip_t = maxf(float(e.get("trip_t", 0.0)) - delta, 0.0)
		e.bump_t = maxf(float(e.get("bump_t", 0.0)) - delta, 0.0)
		if e.has("spin_t"):
			e.spin_t = maxf(float(e.spin_t) - delta, 0.0)
		var kv: Vector2 = e.get("kv", Vector2.ZERO)
		if kv.length_squared() > 100.0:
			e.pos += kv * delta
			e.kv = kv * exp(-KNOCK_DECAY * delta)
		elif kv != Vector2.ZERO:
			e.kv = Vector2.ZERO
		if e.trip_t <= 0.0 and float(e.get("trip_dmg", 0.0)) > 0.0:    # 바나나: 버둥거림이 끝나면 쿵 아파요
			var keep_src := _src
			_src = "banana"
			var td := float(e.trip_dmg)
			e.trip_dmg = 0.0
			damage(e, td, ev)
			_src = keep_src
		if e.has("soaks") and e.hp > 0.0:    # 묻은 설사: 스킬마다 따로 조금씩 계속 아파요
			e.dot_t = float(e.get("dot_t", 0.0)) - delta
			if e.dot_t <= 0.0:
				e.dot_t = DOT_TICK
				var keep := _src
				var any := false
				_in_dot = true
				for src in e.soaks.keys():
					var sk: Array = e.soaks[src]
					if time >= float(sk[1]):
						e.soaks.erase(src)
						continue
					_src = String(src)
					damage(e, float(sk[0]) * DOT_TICK, ev)
					any = true
				_in_dot = false
				_src = keep
				if any:
					ev.append({"type": "dot", "pos": e.pos})
				if e.soaks.is_empty():
					e.erase("soaks")
		var to: Vector2 = hero - e.pos
		var d := to.length()
		var spd: float = e.speed
		if time < float(e.get("slow_until", 0.0)):
			spd *= float(e.get("slow", 1.0))
		# 꼬마 드래곤: 가끔 확 돌진해요
		if e.has("dash"):
			e.dash -= delta
			if e.dash < 0.0:
				spd *= 3.2
				if e.dash < -0.6:
					e.dash = 3.0
					ev.append({"type": "dash", "enemy": e})
		elif e.kind == "bat":
			to = to.rotated(sin(time * 3.0 + e.id) * 0.9)
		if e.kind == "archer":
			spd = _archer_step(e, d, spd, delta, ev)
			if spd < 0.0:
				to = -to
				spd = -spd
		if e.kind == "mortar":
			spd = _mortar_step(e, d, spd, delta, ev)
			if spd < 0.0:
				to = -to
				spd = -spd
		if flee_left > 0.0 and not e.boss:
			to = -to    # 코를 쥐고 도망!
			spd *= 1.3
		# 화면 밖 멀리 있는 보스는 빨리 쫓아와요. 느린 골렘(50)이 왕자(240)를 못 따라와
		# 체력 막대만 뜨고 몸은 안 보이던 버그 (2026-11-30 테스터: "바위 똥 골렘이 안보여")
		if e.boss and d > BOSS_CATCHUP_DIST:
			spd = maxf(spd, HERO_SPEED * 1.3)
		if d > 1.0:
			e.pos += to / d * spd * delta
			# 장애물에 막히면 옆으로 미끄러져 돌아가요
			for o in obstacles_near(e.pos):
				var od: Vector2 = e.pos - o.pos
				var mn: float = o.r + e.radius * 0.8
				if od.length_squared() < mn * mn:
					var l := od.length()
					var n := od / l if l > 0.01 else Vector2.RIGHT
					e.pos = o.pos + n * mn + n.orthogonal() * signf(n.orthogonal().dot(to)) * spd * delta
		# 너무 멀리 떨어진 적은 앞쪽으로 다시 데려와요
		if d > 1500.0:
			e.pos = _edge_point()    # 보스도: 너무 멀어지면 화면 가장자리로 다시 와요
		# 돌 똥은 단단해서 부딪힌 적이 퉁! 튕겨 나가요 (2026-11-29 사용자: "돌똥 적이 부딪치면 튕겨 나가는게 안보이네")
		if hero_id == "rock" and not e.boss and d < e.radius + HERO_RADIUS + 4.0 and _hit_once(e, "bonk", 0.6):
			_push(e, (e.pos - hero).normalized() * 90.0)
			ev.append({"type": "bonk", "pos": e.pos})
		if d < e.radius + HERO_RADIUS and invuln <= 0.0 and god_left <= 0.0 and float(e.dmg) > 0.0 and not _charm_block(ev):
			var guard: float = (bonus.armor + (0.15 if evolved.has("thorns") else 0.0) + 0.03 * lv_of("musclearmor")) / (1.0 + overtime() * 0.5)    # 무한 모드에선 갑옷이 점점 덜 막아요
			var taken: float = e.dmg * maxf(0.4, 1.0 - guard) * user_hurt * bean_def_mult() / affinity()
			hp -= taken
			if hero_id == "ddonggun":
				_muscle_hit()
			invuln = HURT_INVULN / (1.0 + overtime() * 0.4)
			ev.append({"type": "hurt", "dmg": taken, "pos": hero})
			_thorn_burst(ev)
			if trait_lv("trait_rock") > 0:
				_src = "trait"
				damage(e, 20.0 * trait_lv("trait_rock"), ev, 120.0)
	# 적끼리 살짝 밀어내기 (겹쳐 뭉치지 않게, 가까운 몇 마리만)
	var n := enemies.size()
	for i in n:
		var a: Dictionary = enemies[i]
		for j in range(i + 1, mini(i + 6, n)):
			var b: Dictionary = enemies[j]
			var dv: Vector2 = a.pos - b.pos
			var dist := dv.length()
			var minimum: float = a.radius + b.radius
			if dist > 0.01 and dist < minimum:
				var push := dv / dist * (minimum - dist) * 0.5
				if not a.boss:
					a.pos += push
				if not b.boss:
					b.pos -= push


## 스킬마다 준 피해 합계 (결과 창에서 보여줘요. 2026-11-29 사용자: "어느 스킬 데미지를 얼마나 줬는지")
var dmg_by := {}
var _src := ""


## 지금 피해를 주는 것(스킬 id, god, fart, trait, item)
func _stamp() -> void:
	for list in [shots, puddles, bombs]:
		for o in list:
			if not o.has("src"):
				o["src"] = _src
	if not rune_fx.is_empty():
		_rune_shots()


## 쌩쌩이: 스킬로 때리면 설사가 묻어 SOAK_TIME 동안 계속 아파요. 스킬마다 따로 묻어서 여러 스킬이면 겹쳐 쌓여요.
const SOAK_TIME := 4.0
const SOAK_FRAC := 0.3    # 1초에 때린 피해의 30%씩 (4초면 120%)
## 뿌웅이: 스킬로 때리면 냄새가 배요. 한 겹마다 모든 공격에 +STINK_PER, 최대 STINK_MAX겹
const STINK_PER := 0.06
const STINK_MAX := 10
const STINK_TIME := 4.0
var _in_dot := false


func _soak(e: Dictionary, src: String, dps: float, dur := SOAK_TIME) -> void:
	if not e.has("soaks"):
		e.soaks = {}
	var cur: Array = e.soaks.get(src, [0.0, 0.0, 0.0])
	e.soaks[src] = [maxf(float(cur[0]) if time < float(cur[1]) else 0.0, dps), maxf(float(cur[1]), time + dur), float(cur[2])]


func _stink(e: Dictionary, n: int) -> void:
	if time > float(e.get("stink_until", 0.0)):
		e.stink = 0
	e.stink = mini(int(e.get("stink", 0)) + n, STINK_MAX)
	e.stink_until = time + STINK_TIME


func stink_of(e: Dictionary) -> int:
	return int(e.get("stink", 0)) if time < float(e.get("stink_until", 0.0)) else 0


func damage(e: Dictionary, amount: float, ev: Array, knock := 0.0) -> void:
	if e.hp <= 0.0:
		return
	var dmg := amount * damage_mult() * (1.0 + STINK_PER * stink_of(e))
	if _echo_now:
		dmg *= ECHO_DMG
	if not _in_dot and HERO_KITS.has(hero_id) and HERO_KITS[hero_id].has(_src):
		if hero_id == "runny":
			_soak(e, _src, amount * SOAK_FRAC * (1.0 + 0.25 * trait_lv("trait_runny")))
		elif hero_id == "gassy":
			_stink(e, 2 if _src == "stink" or _src == "twister" else 1)
	# 크리티컬: 가끔 2.5배로 아프게! (행운, 매운 똥 특성이면 더 자주)
	var crit := rng.randf() < crit_chance()
	if crit:
		dmg *= CRIT_MULT
		knock = maxf(knock, 30.0)
	var key := _src if _src != "" else "etc"
	dmg *= 1.0 + SKILL_DMG_PER * int(skill_up.get(key, 0))    # 스킬 강화
	dmg *= 1.0 + Remote.num("star_dmg") * int(skill_star.get(key, 0))    # 스킬 초월 ★ (단계마다 +4%)
	dmg *= 1.0 + _rune(key, "dmg")    # 전설 룬 피해
	dmg *= Remote.num("hero_dmg_mult")    # 영웅 전체 피해 배수(원격)
	dmg *= affinity()    # 무대 궁합
	if e.boss:
		dmg = _boss_awaken_limit(e, dmg, key)
	dmg_by[key] = float(dmg_by.get(key, 0.0)) + minf(dmg, float(e.hp))
	if raid and e.boss and hero_id == "ddonggun":    # 레이드: 졸개가 적어서 보스를 때려도 게이지가 차요 (체력 20%마다 한 번)
		_muscle_fill(muscle_need() * minf(dmg, float(e.hp)) / maxf(float(e.max_hp), 1.0) * MUSCLE_RAID, ev)
	e.hp -= dmg
	e.flash = 0.12
	if not e.boss:
		match hero_id:
			"runny":
				_slow(e, 0.75, 0.4)
			"gassy":
				if rng.randf() < 0.2:
					_slow(e, 0.4, 0.6)
			"icy":
				_slow(e, 0.7, 0.6)
			"rock":
				knock += 22.0
	if trait_lv("trait_icy") > 0 and not e.boss:
		_slow(e, maxf(0.65 - 0.1 * trait_lv("trait_icy"), 0.35), 0.8)
	if knock > 0.0 and not e.boss:
		var org: Vector2 = hero if _knock_org == Vector2.INF or e.pos.distance_to(_knock_org) < 2.0 else _knock_org
		_push(e, (e.pos - org).normalized() * knock)
	ev.append({"type": "hit", "enemy": e, "dmg": dmg, "boss": e.boss, "crit": crit})
	if rune_fx.has(key) and not _rune_busy:
		_rune_on_hit(e, amount, ev, key)


const CRIT_MULT := 2.5


## 각성이 보스를 한 방에 죽이지 못하게 (2026-12-06 주인님 "각성 누르자마자 죽어"). 졸개는 그대로 강해요.
## ① 각성 중 보스에겐 각성 공격력 배수(1.5·2배)를 빼고 awaken_boss_dmg 배만 곱해요.
## ② 각성이 직접 만든 피해(시작 충격파·각성 특별 공격, 출처 "god")는 한 번의 각성에 보스 최대 체력의 awaken_boss_cap 만큼까지만 들어가요.
func _boss_awaken_limit(e: Dictionary, dmg: float, key: String) -> float:
	if key != "god":
		if god_left > 0.0:
			dmg *= Remote.num("awaken_boss_dmg") / god_dmg()
		return dmg
	if int(e.get("god_n", 0)) != awaken_n:
		e.god_n = awaken_n
		e.god_dealt = 0.0
	var room := maxf(float(e.max_hp) * Remote.num("awaken_boss_cap") - float(e.god_dealt), 0.0)
	dmg = minf(dmg, room)
	e.god_dealt = float(e.god_dealt) + dmg
	return dmg


## 가끔 나오는 장난 방귀 "뿡!": 가까운 적을 살짝 아프게 하고 밀어내요 (방귀 똥은 더 세고 넓게)
## 장난 방귀가 닿는 거리 (2026-11-29 사용자 두 번째: "방구 사거리 그대로 같음" → 110 → 180, 방귀 똥 150 → 240)
## 2026-12-13 [제안] 공격 범위 능력치(bonus.area)만큼 넓어져요 (최대 ×fart_area_cap). 방귀 똥 특화는 피해 ×fart_gassy_mult
func fart_radius() -> float:
	var a := minf(bonus.area * (1.0 + muscle * 0.5), Remote.num("fart_area_cap") * (1.8 if odd == "kingfart" else 1.0))
	return (240.0 if hero_id == "gassy" else 180.0) * a


func fart_blast() -> Array:
	var ev: Array = []
	var r := fart_radius()
	var amount := Remote.num("fart_dmg") * (Remote.num("fart_gassy_mult") if hero_id == "gassy" else 1.0) * (1.0 + 0.5 * trait_lv("trait_gassy"))
	_src = "fart"
	for e in enemies:
		if e.hp > 0.0 and e.pos.distance_to(hero) < r + float(e.radius):
			damage(e, amount, ev, 130.0)
			if e.hp > 0.0 and not e.boss and Gags.on():
				# 졸개 개그: 방귀에 맞으면 뱅글(짝수 번호)이나 미끄덩(홀수 번호), 가끔 모자가 휙 (그림만, 계산엔 영향 없음)
				e.spin_t = SPIN_TIME
				if not e.has("hat_off") and randf() < 0.18:
					e.hat_off = true
					e.hat_pop = true
	return ev


func crit_chance() -> float:
	return 0.08 + crit_bonus + (bonus.luck - 1.0) * 0.1 + (trait_lv("trait_atk") + trait_lv("trait_icy")) * 0.03


func _on_kill(e: Dictionary, ev: Array) -> void:
	enemies.erase(e)
	if e.kind == "archer" and float(e.get("wind", 0.0)) > 0.0:
		ev.append({"type": "eshot_cancel", "id": e.id})
	if e.kind == "mortar" and float(e.get("wind", 0.0)) > 0.0:
		ev.append({"type": "eshot_cancel", "id": e.id + 1000000})
	kills += 1
	codex_seen[codex_id(String(e.kind))] = 2
	if e.kind == "archer" or e.kind == "mortar":
		ranged_kills += 1
	if hero_id == "ddonggun":
		_muscle_fill(1.0, ev)
		if kills % 100 == 0:    # 2026-12-06 주인님 "똥건 근육회복 줄여줘": 50마리 → 100마리마다 (회복량 2% 그대로)
			hp = minf(hp + max_hp * 0.02, max_hp)
	if god_left <= 0.0:    # 각성 중에 물리친 적은 게이지에 안 쳐요
		god_gauge = minf(god_gauge + (8.0 if e.boss else 1.0) * god_rate * float(STAGES[stage].get("god", 1.0)) / god_need(), 1.0)
	var value := 1
	match e.kind:
		"brute":
			value = 5
		"captain", "bat", "golem", "wyrm":
			value = 40
		"demon", "mutant", "octo":
			value = 0
	if value > 0:
		gems.append({"pos": e.pos, "value": value})
	if not e.boss and value == 1 and rng.randf() < 0.03 * (bonus.luck - 1.0):
		gems[gems.size() - 1].value = 5
	# 아주 가끔 아이템 똥이 떨어져요. 행운을 올리면 살짝 더 자주 (2026-11-28 사용자: "아이템 잘 안 나오게, 행운 늘리면 확률 살짝")
	var lf: float = (1.0 + (bonus.luck - 1.0) * 0.5) * ITEM_RATE
	if e.boss or rng.randf() < 0.0018 * lf:
		drop_item("heal", e.pos + Vector2(18, 0))
	if (e.boss and e.kind != "bat") or rng.randf() < 0.0006 * lf:
		drop_item("magnet", e.pos + Vector2(-18, 0))
	# 방귀 아이템(썩은 빵·방귀 로켓)과 공격력·방어력 콩은 더 자주 (2026-11-29 사용자: "방구와 관련된 템은 더 나와도 됨", 약 2.5배)
	if rng.randf() < 0.0018 * lf:
		drop_item("bread", e.pos + Vector2(0, 18))
	if rng.randf() < 0.0015 * lf:
		drop_item("rocket", e.pos + Vector2(0, -18))
	if rng.randf() < 0.0015 * lf:
		drop_item("atkbean" if rng.randf() < 0.5 else "defbean", e.pos + Vector2(-18, -18))
	_rune_drop(e)
	_outfit_drop(e)
	if e.boss:
		coins += 150 if e.kind == "demon" else 30
		if e.kind != "demon" and e.kind != "mutant" and e.kind != "octo":
			pending_traits += 1
	if e.kind == "mutant" or e.kind == "octo":
		raid_won = true
	if e.kind == "demon" and not boss_defeated and not tower:
		boss_defeated = true
		endless = true
		coins_before_endless = _coin_base()    # 대마왕 똥전까지 여기서 묶어 둬요 (2026-11-30 주인님: "대마왕까지 번건 그대로주자")
		ev.append({"type": "endless"})
		if is_god_stage():    # 원작 7장: 드래곤을 완전히 물리치고 똥의 신으로 각성! 게이지를 꽉 채워 줘요
			god_gauge = 1.0
			ev.append({"type": "god_ending"})
	ev.append({"type": "kill", "enemy": e})


# ------------------------------------------------------------------ 무기

func _cool(base: float) -> float:
	return base * bonus.cool * ((GOD_COOL if hero_id == "prince" else 0.85) if god_left > 0.0 else 1.0) / charm_dmg()


## 쌍둥이 메아리: 개수를 늘릴 수 없는 범위·근접 스킬(원 모양으로 터지는 것)은 금왕관(쌍둥이 똥)이 있으면
## 0.3초 뒤 한 번 더 터져요(피해 70%). 계속 켜져 있는 몸 둘레 스킬(구름·가시·근육 갑옷)과 사슬 철퇴는 제외 (2026-12-06)
const ECHO_WEAPONS := ["sword", "fist", "rope", "flush", "slide", "stink", "frost", "iceway", "stomp", "headbutt", "tackle", "pushup", "mob", "psychic", "gravity", "spikes"]
const ECHO_GAP := 0.3
const ECHO_DMG := 0.7
var _echo := {}          # 무기 이름 -> [남은 횟수, 남은 시간]
var _echo_now := false


## 진화 표시: 무기마다 새로 생긴 터짐·고리·떨어짐 이벤트에 evo를 붙여요 (화면이 진화 모양으로 그려요)
var _evo_ev = null
var _evo_mark := 0
var _evo_on := false


func _evo_flush() -> void:
	if _evo_ev == null:
		return
	if _evo_on:
		for i in range(_evo_mark, _evo_ev.size()):
			var t: String = _evo_ev[i].get("type", "")
			if t == "pop" or t == "ring" or t == "drop":
				_evo_ev[i].evo = true
	_evo_mark = _evo_ev.size()


func _ready_weapon(id: String, base: float, delta: float) -> bool:
	_stamp()
	_evo_flush()
	_evo_on = evolved.has(id)
	_src = id
	_echo_now = false
	if _echo.has(id):
		var st: Array = _echo[id]
		st[1] = float(st[1]) - delta
		if st[1] <= 0.0:
			st[0] = int(st[0]) - 1
			st[1] = ECHO_GAP
			if int(st[0]) <= 0:
				_echo.erase(id)
			_echo_now = true
			return true
	_cd[id] = float(_cd.get(id, 0.0)) - delta
	if _cd[id] > 0.0:
		return false
	_cd[id] = _cool(maxf(base, 0.15)) / maxf(1.0 + _rune(id, "cool"), 0.5) / (1.0 + STAR3_COOL if int(skill_star.get(id, 0)) >= 3 else 1.0)    # 룬: 더 빨리(또는 느리게) 쏴요
	if hero_id == "ddonggun" and id != "musclearmor" and MUSCLE_USE.has(id):    # 근육 갑옷은 실제로 튕겨 냈을 때만 쳐요
		_muscle_add(MUSCLE_USE[id][0], float(MUSCLE_USE[id][1]) * (0.6 + 0.2 * lv_of(id)))
	if bonus.amount > 0 and ECHO_WEAPONS.has(id):
		_echo[id] = [int(bonus.amount), ECHO_GAP]
	if evolved.has(id):
		evo_fx.append({"id": id, "pos": hero})    # 진화 무기는 전용 연출
	return true


func lv_of(id: String) -> int:
	return int(weapons.get(id, 0))


func _slow(e: Dictionary, factor: float, t: float) -> void:
	if e.boss:
		factor = lerpf(factor, 1.0, 0.5)
	e.slow = factor
	e.slow_until = time + t


func _hit_once(e: Dictionary, key: String, gap: float) -> bool:
	var cd: float = e.hit_cd.get(key, 0.0)
	if time < cd:
		return false
	e.hit_cd[key] = time + gap
	return true


func _weapons(delta: float, ev: Array) -> void:
	var lv: int
	var amount: int = bonus.amount
	# 검: 앞을 반달 모양으로 베기 (3레벨부터 뒤도). 진화: 사방 + 번개
	lv = lv_of("sword")
	if lv > 0 and _ready_weapon("sword", (1.15 - lv * 0.07) * (0.75 if evolved.has("sword") else 1.0), delta):
		var evo := evolved.has("sword")
		var reach := (120.0 + lv * 12.0) * _ar() * (1.4 if evo else 1.0)
		var dirs := [facing] if lv < 3 else [facing, -facing]
		if evo:
			dirs = [facing, -facing, facing.orthogonal(), -facing.orthogonal()]
		for dir in dirs:
			for e in enemies:
				var to: Vector2 = e.pos - hero
				if to.length() < reach + e.radius and (to.length() < 30.0 or to.normalized().dot(dir) > 0.1):
					damage(e, (10.0 + lv * 5.0) * (1.8 if evo else 1.0), ev, 18.0)
		ev.append({"type": "swing", "dirs": dirs, "reach": reach, "evolved": evo})
		if evo:
			var t := _nearest(500.0, rng.randi() % 4)
			if not t.is_empty():
				_strike(t.pos, 60.0, 30.0, ev)
	# 사슬 철퇴: 둘레를 도는 철퇴
	lv = lv_of("chain")
	if lv > 0:
		var evo := evolved.has("chain")
		chain_angle += delta * (2.6 + lv * 0.3) * (1.6 if evo else 1.0)
		_src = "chain"    # 피해 기록에 '사슬 철퇴'로 남기기 (없으면 앞 무기 이름으로 잘못 남아요)
		for b in chain_balls():
			for e in enemies:
				if (e.pos - b).length() < e.radius + 26.0 * _ar() and _hit_once(e, "chain", 0.45 / maxf(1.0 + _rune("chain", "cool"), 0.5)):    # 룬: 더 빨리 때려요 (2026-12-06)
					damage(e, (7.0 + lv * 4.0) * (1.5 if evo else 1.0), ev, 12.0)
	# 근육 주먹: 땅을 쾅! 진화: 더 넓고 적이 멈춰요
	lv = lv_of("fist")
	if lv > 0 and _ready_weapon("fist", (4.2 - lv * 0.35) * (0.7 if evolved.has("fist") else 1.0), delta):
		var evo := evolved.has("fist")
		var r := (150.0 + lv * 18.0) * _ar() * (1.5 if evo else 1.0)
		for e in enemies:
			if (e.pos - hero).length() < r + e.radius:
				damage(e, (20.0 + lv * 10.0) * (2.0 if evo else 1.0), ev, 70.0)
				if evo:
					_slow(e, 0.0, 1.0)
		ev.append({"type": "slam", "radius": r, "evolved": evo})
	# 똥폭탄: 가까운 적에게 던지면 0.5초 뒤 펑. 진화: 폭탄 비
	lv = lv_of("bomb")
	if lv > 0 and _ready_weapon("bomb", (2.1 - lv * 0.18) * (0.6 if evolved.has("bomb") else 1.0), delta):
		var count := (1 if lv < 4 else 2) + amount + (3 if evolved.has("bomb") else 0)
		for k in count:
			var t := _nearest(420.0, k)
			var at: Vector2 = t.pos if not t.is_empty() else hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(120, 300)
			if t.is_empty() and k > 0:
				continue
			if not t.is_empty() or evolved.has("bomb"):
				bombs.append({"from": hero, "pos": at + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20)), "t": 0.5, "lv": lv})
	for b in bombs.duplicate():
		b.t -= delta
		if b.t <= 0.0:
			bombs.erase(b)
			_src = String(b.get("src", "bomb"))
			var br: float = (80.0 + b.lv * 10.0) * _ar() * (1.4 if evolved.has("bomb") else 1.0)
			# 똥마다 폭탄 맛이 달라요: 물풍선은 넓게 첨벙(느려짐), 방귀 풍선은 냄새 늪이 남고, 바위는 멀리 날려요
			var bdmg: float = (16.0 + b.lv * 7.0) * (1.5 if evolved.has("bomb") else 1.0)
			var bknock := 30.0
			match hero_id:
				"kid":
					br *= 1.3
					bdmg *= 0.85
				"rock":
					bknock = 110.0
					bdmg *= 1.15
				"gassy":
					bknock = 120.0
					puddles.append({"pos": b.pos, "r": br * 0.8, "life": 3.0, "dmg": 5.0 + b.lv * 2.0, "follow": false, "color": Color(0.55, 0.85, 0.3, 0.5), "push": 80.0})
			_knock_org = b.pos
			for e in enemies:
				if (e.pos - b.pos).length() < br + e.radius:
					damage(e, bdmg, ev, bknock)
			_knock_org = Vector2.INF
			for e in enemies:
				if (e.pos - b.pos).length() < br + e.radius:
					if hero_id == "kid":
						_slow(e, 0.6, 1.0)
			ev.append({"type": "boom", "pos": b.pos, "radius": br})
	# 똥파리 떼: 레벨만큼 파리가 날아가 물어요. 진화: 말벌 16마리
	var fkey := "dungfly" if hero_id == "ddonggun" else ("satellite" if hero_id == "ddongyeon" else "flies")
	lv = lv_of(fkey)
	if lv > 0:
		_src = fkey    # 피해 기록·스킬 강화·룬·설사 묻히기가 파리 떼로 잡히게
	var orbit_flies := hero_id == "ddonggun" or hero_id == "ddongyeon"    # 똥건의 똥파리는 쫓아가지 않고 몸 둘레를 돌아요
	var fly_count := 0 if lv == 0 else (16 if evolved.has(fkey) else lv * 2 + amount * 2)
	if orbit_flies and lv > 0:
		fly_count = 8 if evolved.has(fkey) else 2 + lv + amount
	while flies.size() < fly_count:
		flies.append({"pos": hero, "target": -1, "bite": 0.0, "phase": flies.size() * 1.7})
	for f in flies:
		if orbit_flies:
			var oa: float = time * 3.0 + float(f.phase) * 2.0
			f.pos = hero + Vector2(cos(oa), sin(oa)) * (90.0 + 10.0 * lv) * _ar() * (1.5 if evolved.has(fkey) else 1.0)
			f.bite -= delta
			if f.bite <= 0.0:
				for e in enemies:
					if e.hp > 0.0 and (f.pos - e.pos).length() < e.radius + 14.0 * _ar():
						f.bite = _cool(0.5) / maxf(1.0 + _rune(fkey, "cool"), 0.5)    # 룬: 더 빨리 물어요 (2026-12-06)
						damage(e, (4.0 + lv * 2.0) * (2.0 if evolved.has(fkey) else 1.0), ev)
						if evolved.has(fkey):
							_slow(e, 0.0, 0.5)
						break
			continue
		var target := _enemy_by_id(int(f.target))
		if target.is_empty():
			var near := _nearest(500.0, rng.randi() % 3)
			f.target = near.get("id", -1)
			target = near
		var goal: Vector2 = target.pos if not target.is_empty() else hero + Vector2(cos(time * 3.0 + f.phase), sin(time * 3.0 + f.phase)) * 60.0
		f.pos = (f.pos as Vector2).move_toward(goal, (330.0 if not evolved.has("flies") else 450.0) * delta)
		f.bite -= delta
		if not target.is_empty() and (f.pos - target.pos).length() < target.radius + 8.0 * _ar() and f.bite <= 0.0:    # 거대 룬: 무는 범위도 커져요 (2026-12-06)
			f.bite = _cool(0.6) / maxf(1.0 + _rune("flies", "cool"), 0.5)    # 공격 속도·룬도 무는 빠르기에 쳐요
			damage(target, (4.0 + lv * 2.0) * (2.0 if evolved.has("flies") else 1.0), ev)
	# 보라 광선: 가까운 적 쪽으로 쭉, 줄 위의 적 모두. 진화: 빙글 도는 무지개 광선
	lv = lv_of("beam")
	if lv > 0 and _ready_weapon("beam", (3.0 - lv * 0.25) * (0.5 if evolved.has("beam") else 1.0), delta):
		var evo := evolved.has("beam")
		var length := (650.0 + lv * 30.0) * _ar()
		var width := (26.0 + lv * 3.0) * _ar() * (1.5 if evo else 1.0)
		var dirs: Array = []
		var n := 1 + amount + (1 if lv >= 4 else 0)
		if evo:
			for i in 6:
				dirs.append(Vector2.from_angle(time * 1.5 + TAU * i / 6.0))
		else:
			for k in n:
				var t := _nearest(length, k)
				if not t.is_empty():
					dirs.append((t.pos - hero).normalized())
		for dir in dirs:
			var hits: Array = []
			for e in enemies:
				var to: Vector2 = e.pos - hero
				var along := to.dot(dir)
				if along > -10.0 and along < length and absf(to.cross(dir)) < width + e.radius:
					damage(e, (15.0 + lv * 8.0) * (1.4 if evo else 1.0), ev, 26.0)
					hits.append(e.pos)
			ev.append({"type": "beam", "from": hero, "dir": dir, "length": length, "width": width, "evolved": evo, "hits": hits})
	# 똥 부메랑: 앞으로 던지면 돌아와요
	lv = lv_of("boomerang")
	if lv > 0 and _ready_weapon("boomerang", 2.3 - lv * 0.15, delta):
		var evo := evolved.has("boomerang")
		var n := 1 + amount + (1 if lv >= 4 else 0) + (2 if evo else 0) + (1 if hero_id == "kid" else 0)    # 종이 부메랑은 하나 더
		for k in n:
			var dir := facing.rotated((k - (n - 1) / 2.0) * 0.45)
			_next_id += 1
			shots.append({"kind": "boomerang", "sid": _next_id, "dir": dir, "t": 0.0, "T": 1.4, "reach": (300.0 + lv * 25.0) * _ar(),
				"pos": hero, "r": (44.0 if not evo else 70.0) * _ar(), "dmg": (12.0 + lv * 6.0) * (1.6 if evo else 1.0), "pierce": 999, "hit": {}})
	# 방귀 구름: 둘레에 계속
	lv = lv_of("cloud")
	if lv > 0 and _ready_weapon("cloud", 0.5, delta):
		var evo := evolved.has("cloud")
		var r := cloud_radius()
		for e in enemies:
			if (e.pos - hero).length() < r + e.radius:
				damage(e, (3.0 + lv * 2.0) * (2.2 if evo else 1.0), ev, 0.0 if e.boss else 50.0)    # 방귀 구름도 살짝 밀어요 (2026-11-29 사용자: "방구 범위공격에 약간 밀려났으면")
				_slow(e, 0.7 if not evo else 0.45, 0.6)
	# 번개 똥: 아무 적에게나 번개
	lv = lv_of("lightning")
	if lv > 0 and _ready_weapon("lightning", 2.6 - lv * 0.2, delta):
		var evo := evolved.has("lightning")
		var n := 1 + lv / 2 + amount + (4 if evo else 0)
		var near: Array = []
		for e in enemies:
			if (e.pos - hero).length() < 650.0:
				near.append(e)
		for k in mini(n, near.size()):
			var e: Dictionary = near.pop_at(rng.randi() % near.size())
			_strike(e.pos, (50.0 if not evo else 90.0) * _ar(), (25.0 + lv * 10.0) * (1.4 if evo else 1.0), ev)
	# 가시 갑옷: 부딪힌 적을 찔러요
	lv = lv_of("musclearmor")
	if lv > 0 and _ready_weapon("musclearmor", 0.8, delta):
		_src = "musclearmor"
		var guard_hits: Array = []    # 튕겨 낸 쪽마다 근육 방패를 보여 줘요 (화면용)
		for e in enemies:
			if (e.pos - hero).length() < HERO_RADIUS + e.radius + 30.0 * _ar():
				guard_hits.append(e.pos)
				damage(e, 6.0 + lv * 3.0, ev, 70.0 * (2.0 if evolved.has("musclearmor") else 1.0))
		if not guard_hits.is_empty():
			if hero_id == "ddonggun":
				_muscle_add("belly", float(MUSCLE_USE.musclearmor[1]) * (0.6 + 0.2 * lv))
			ev.append({"type": "guard", "hits": guard_hits, "evolved": evolved.has("musclearmor")})
	lv = lv_of("thorns")
	if lv > 0 and _ready_weapon("thorns", 0.8, delta):
		for e in enemies:
			if (e.pos - hero).length() < HERO_RADIUS + e.radius + 30.0 * _ar():
				damage(e, (4.0 + lv * 3.0) * (2.0 if evolved.has("thorns") else 1.0), ev, 25.0)
	# 똥 웅덩이: 근처에 웅덩이. 진화: 큰 늪이 따라와요
	lv = lv_of("puddle")
	if lv > 0 and _ready_weapon("puddle", 3.0 - lv * 0.2, delta):
		var evo := evolved.has("puddle")
		for k in (1 + (amount + 1) / 2):
			var at := hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60.0, 240.0)
			puddles.append({"pos": at, "r": (70.0 + lv * 8.0) * _ar(), "life": 3.0 + lv * 0.4, "dmg": 4.0 + lv * 3.0, "follow": false})
		if evo and not puddles.any(func(pd): return pd.follow):
			puddles.append({"pos": hero, "r": 200.0 * _ar(), "life": 9999.0, "dmg": 10.0 + lv * 3.0, "follow": true})
	_stamp()
	for pd in puddles.duplicate():
		_src = String(pd.get("src", "puddle"))
		pd.life -= delta
		if pd.follow:
			pd.pos = (pd.pos as Vector2).move_toward(hero, 150.0 * delta)
			if not evolved.has("puddle"):
				pd.life = 0.0
		if pd.life <= 0.0:
			puddles.erase(pd)
			continue
		if pd.has("mine"):
			for e in enemies:
				if (e.pos - pd.pos).length() < pd.r + e.radius:
					_strike_pop_col(pd.pos, pd.mine, pd.dmg, ev, Color(0.55, 0.8, 0.3), "뻥!", "fartpop")
					puddles.erase(pd)
					break
			continue
		if pd.get("trip", false):
			if float(pd.get("arm", 0.0)) > 0.0:
				pd.arm = float(pd.arm) - delta
				continue
			for e in enemies:
				if not e.boss and (e.pos - pd.pos).length() < pd.r + e.radius * 0.5:
					# 꽈당! 뒤로 날아가 넘어져 버둥거린 뒤에 아파요 (2026-11-29 사용자: "바나나 맞고 바로 사라지지 말고 좀 움찔거리자")
					if not e.boss:
						e.pos += (e.pos - hero).normalized() * float(pd.get("knock", 0.0))
					_slow(e, 0.0, 1.2)
					e.flash = 0.4    # 맞은 적이 번쩍
					e.trip_t = TRIP_TIME    # 넘어진 동안 뱅글뱅글 버둥버둥 (view에서 보여요)
					e.trip_dmg = float(e.get("trip_dmg", 0.0)) + float(pd.dmg)
					if pd.get("splash", false):    # 바나나 폭풍: 날아간 적이 옆 적과 쾅
						for o in enemies:
							if o != e and o.pos.distance_to(e.pos) < 90.0:
								damage(o, pd.dmg * 0.6, ev, 80.0)
					ev.append({"type": "trip", "pos": e.pos})
					puddles.erase(pd)
					break
			continue
		if pd.has("pull"):    # 중력 구슬: 둘레 적이 가운데로 끌려와요 (보스는 안 끌려요)
			for e in enemies:
				var dd: float = (e.pos - pd.pos).length()
				if not e.boss and dd < pd.r * 1.7 and dd > 6.0:
					e.pos += (pd.pos - e.pos).normalized() * minf(float(pd.pull) * delta, dd)
		if pd.has("dot"):
			for e in enemies:
				if (e.pos - pd.pos).length() < pd.r + e.radius * 0.5:
					_soak(e, String(pd.get("src", "slide")), float(pd.dot) * (1.0 + 0.25 * trait_lv("trait_runny")), DOT_TIME)
			continue
		for e in enemies:
			if (e.pos - pd.pos).length() < pd.r + e.radius * 0.5:
				_slow(e, float(pd.get("freeze", 0.5)), 0.3)
				if _hit_once(e, "puddle", 0.4):
					damage(e, pd.dmg, ev, 0.0 if e.boss else float(pd.get("push", 0.0)))    # 방귀 웅덩이는 살짝 밀어내요
	# 얼음 똥: 사방으로 얼음 조각
	lv = lv_of("ice")
	if lv > 0 and _ready_weapon("ice", 2.4 - lv * 0.15, delta):
		var evo := evolved.has("ice")
		var n := 4 + lv + amount * 2 + (6 if evo else 0)
		var off := rng.randf() * TAU
		for k in n:
			var dir := Vector2.from_angle(off + TAU * k / n)
			shots.append({"kind": "ice", "pos": hero, "vel": dir * 460.0, "life": 1.1 * _ar(), "r": 18.0 * _ar(),
				"dmg": (8.0 + lv * 4.0) * (1.5 if evo else 1.0), "pierce": 3 if evo else 1, "hit": {}, "freeze": 0.0 if evo else 0.35,
				"look": "shard", "color": Color(0.45, 0.8, 1.0), "evo": evo})
		ev.append({"type": "ice"})
	_new_weapons(delta, ev, bonus.area, amount)
	_land_drops(delta, ev)
	_move_shots(delta, ev)


## 똥마다 하나뿐인 새 스킬들
func _shoot(kind: String, from: Vector2, dir: Vector2, speed: float, life: float, r: float, dmg: float, pierce: int, color: Color, extra := {}) -> void:
	var sh := {"kind": kind, "pos": from, "vel": dir * speed, "life": life, "r": r, "dmg": dmg, "pierce": pierce, "hit": {}, "freeze": 1.0, "color": color}
	sh.merge(extra, true)
	if int(skill_star.get(_src, 0)) >= SKILL_STAR_MAX:    # ★5: 스킬이 금빛으로 빛나요 (2026-12-13)
		sh.color = Color(sh.color).lerp(Color(1.0, 0.82, 0.25), 0.65)
		sh.gold = true
	if evolved.has(_src):    # 진화한 스킬: 화면에서 진화 전과 다른 모양으로 그려요 (2026-12-15 오빠)
		sh.evo = true
	shots.append(sh)


func _new_weapons(delta: float, ev: Array, _area: float, amount: int) -> void:
	var lv: int
	# 알록달록 구슬: 사방으로 튕기는 구슬
	lv = lv_of("marbles")
	if lv > 0 and _ready_weapon("marbles", 1.6 - lv * 0.1, delta):
		var evo := evolved.has("marbles")
		var n := (3 + lv / 2 + amount) * (2 if evo else 1)
		for k in n:
			var c := Color.from_hsv(rng.randf(), 0.75, 1.0)
			_shoot("marble", hero, Vector2.from_angle(rng.randf() * TAU), 420.0, 1.0 * _ar(), 12.0 * _ar(), (7.0 + lv * 3.0) * (1.4 if evo else 1.0), 3, c, {"knock": 20.0, "word": "통!"})
		ev.append({"type": "ice"})
	# 똥 새총: 가까운 적을 세게
	lv = lv_of("slingshot")
	if lv > 0 and _ready_weapon("slingshot", 1.0 - lv * 0.06, delta):
		var evo := evolved.has("slingshot")
		for k in (1 + amount + (2 if evo else 0)):
			var t := _nearest(650.0, k)
			if t.is_empty():
				break
			_shoot("pebble", hero, (t.pos - hero).normalized(), 760.0, 0.9, 14.0 * _ar(), 22.0 + lv * 9.0, 1, Color(0.55, 0.33, 0.15), {"knock": 40.0, "pop": evo, "word": "딱!", "look": "poopshot"})
	# 바나나 껍질: 지나간 자리에, 밟으면 꽈당
	lv = lv_of("banana")
	if lv > 0 and _ready_weapon("banana", 1.4 - lv * 0.12, delta):
		var evo := evolved.has("banana")
		# 2026-11-29 사용자 "바나나랑 미끌 설사 비슷해" → 바나나는 적 발밑에 던져 꽈당 날려 보내요
		for k in (1 + (amount + 1) / 2 + (2 if evo else 0)):
			var t := _nearest(420.0, k)
			var at: Vector2 = (t.pos + (hero - t.pos).normalized() * 75.0) if not t.is_empty() else hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60.0, 160.0)
			puddles.append({"pos": at, "r": 34.0 * _ar(), "life": 6.0, "dmg": (16.0 + lv * 7.0) * (1.6 if evo else 1.0), "follow": false, "color": Color(1.0, 0.88, 0.2, 0.95), "trip": true, "knock": 300.0, "splash": evo, "arm": 0.4, "from": hero})    # arm: 날아가는 동안은 안 밟혀요 (2026-11-29 사용자 "바나나 껍질 뭔가 버그" → 껍질이 보이기도 전에 밟혀 사라졌어요)
	# 설사 분수: 뒤로 뿜어요 (진화: 사방)
	lv = lv_of("spray")
	if lv > 0 and _ready_weapon("spray", 0.9 - lv * 0.05, delta):
		var evo := evolved.has("spray")
		var back := -facing
		var n := 5 + lv + amount * 2 + (8 if evo else 0)
		for k in n:
			var dir := Vector2.from_angle(back.angle() + rng.randf_range(-0.6, 0.6)) if not evo else Vector2.from_angle(TAU * k / n)
			_shoot("drop", hero, dir, rng.randf_range(300.0, 420.0), 0.55 * _ar(), 13.0 * _ar(), 6.0 + lv * 3.0, 2, Color(0.6, 0.4, 0.12), {"freeze": 0.6, "word": "찰싹!", "look": "drop"})
		ev.append({"type": "spray"})
	# 방귀 폭발: 몸에서 뿌웅!
	lv = lv_of("stink")
	if lv > 0 and _ready_weapon("stink", (3.2 - lv * 0.25) * (0.7 if evolved.has("stink") else 1.0), delta):
		var evo := evolved.has("stink")
		var r := (200.0 + lv * 20.0) * _ar() * (1.4 if evo else 1.0)    # 2026-11-29 사용자 "방구 사거리가 좀 짧은 거 같아" (150+15 → 200+20)
		for e in enemies:
			if e.pos.distance_to(hero) < r + e.radius:
				damage(e, (14.0 + lv * 7.0) * (1.5 if evo else 1.0), ev, 0.0 if e.boss else (240.0 if evo else 210.0))
				_slow(e, 0.5, 1.0)
		ev.append({"type": "ring", "r": r, "color": Color(0.6, 0.9, 0.3), "word": "뿌웅!", "fart": true, "fx": "stink"})
	# 냄새 지뢰: 밟으면 뻥
	lv = lv_of("mine")
	if lv > 0 and _ready_weapon("mine", 1.8 - lv * 0.15, delta):
		var evo := evolved.has("mine")
		for k in (1 + (amount + 1) / 2 + (2 if evo else 0)):
			# 다가오는 적이 밟게 적과 나 사이에 놓아요
			var t := _nearest(400.0, k)
			var at := hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 60.0)
			if not t.is_empty():
				at = hero.lerp(t.pos, 0.5)
			puddles.append({"pos": at, "r": 26.0, "life": 10.0, "dmg": (30.0 + lv * 12.0) * (1.5 if evo else 1.0), "follow": false, "color": Color(0.45, 0.75, 0.2, 0.95), "mine": (110.0 + lv * 10.0) * _ar() * (1.3 if evo else 1.0)})
	# 눈덩이 굴리기: 굴러가며 커져요
	lv = lv_of("snowball")
	if lv > 0 and _ready_weapon("snowball", 2.0 - lv * 0.12, delta):
		var evo := evolved.has("snowball")
		for k in (1 + amount + (2 if evo else 0)):
			var dir := facing.rotated((k - (amount + (2 if evo else 0)) * 0.5) * 0.5)
			_shoot("snow", hero, dir, 260.0, 2.2, 18.0 * _ar(), 14.0 + lv * 6.0, 99, Color(0.95, 0.98, 1.0), {"grow": 12.0 * _ar(), "freeze": 0.5, "knock": 30.0, "word": "퍽!"})
	# 꽁꽁 파동: 둘레를 얼려요
	lv = lv_of("frost")
	if lv > 0 and _ready_weapon("frost", 4.0 - lv * 0.3, delta):
		var evo := evolved.has("frost")
		var r := (170.0 + lv * 15.0) * _ar() * (1.4 if evo else 1.0)
		for e in enemies:
			if e.pos.distance_to(hero) < r + e.radius:
				damage(e, 8.0 + lv * 4.0, ev)
				_slow(e, 0.0, (1.2 + lv * 0.15) * (1.5 if evo else 1.0))
		ev.append({"type": "ring", "r": r, "color": Color(0.6, 0.9, 1.0), "word": "꽁꽁!", "fx": "frost"})
	# 굴러가는 바위: 크고 느리게, 다 밀어요
	lv = lv_of("boulder")
	if lv > 0 and _ready_weapon("boulder", 2.6 - lv * 0.15, delta):
		var evo := evolved.has("boulder")
		var n := 1 + amount + (2 if evo else 0)
		for k in n:
			var dir := facing.rotated((k - (n - 1) * 0.5) * 0.6)
			_shoot("boulder", hero, dir, 230.0, 2.6, 28.0 * _ar(), 24.0 + lv * 9.0, 99, Color(0.4, 0.32, 0.26), {"knock": 90.0, "word": "쿵!"})
	# 쿵쿵 지진: 적 밑에서 땅이 솟아요
	lv = lv_of("quake")
	if lv > 0 and _ready_weapon("quake", 2.2 - lv * 0.15, delta):
		var evo := evolved.has("quake")
		for k in (2 + lv / 2 + amount + (3 if evo else 0)):
			var t := _nearest(550.0, rng.randi() % 8)
			if t.is_empty():
				break
			var r := (60.0 + lv * 6.0) * _ar()
			for e in enemies:
				if (e.pos - t.pos).length() < r + e.radius:
					damage(e, (20.0 + lv * 8.0) * (1.4 if evo else 1.0), ev)
					_slow(e, 0.2, 0.5)
			ev.append({"type": "pop", "pos": t.pos, "radius": r, "color": Color(0.6, 0.45, 0.3), "word": "쿵!", "fx": "quake"})

	_unique_weapons(delta, ev, bonus.area, amount)


## 똥마다 하나뿐인 스킬 4개씩 더 (2026-11-29)
func _unique_weapons(delta: float, ev: Array, _area: float, amount: int) -> void:
	var lv: int
	var evo: bool
	# --- 꼬마 똥
	lv = lv_of("plane")
	if lv > 0 and _ready_weapon("plane", 1.3 - lv * 0.08, delta):
		evo = evolved.has("plane")
		for k in (2 + lv / 2 + amount + (3 if evo else 0)):
			var t := _nearest(700.0, k)
			var dir: Vector2 = facing.rotated(rng.randf_range(-0.5, 0.5)) if t.is_empty() else (t.pos - hero).normalized()
			_shoot("pebble", hero, dir, 520.0, 1.4, 13.0 * _ar(), 12.0 + lv * 5.0, 3 if evo else 1, Color(1, 1, 1), {"knock": 15.0, "word": "슝!", "look": "plane"})
	lv = lv_of("squirt")
	if lv > 0 and _ready_weapon("squirt", 0.35 - lv * 0.02, delta):
		evo = evolved.has("squirt")
		for k in (1 + (amount + 1) / 2 + (1 if evo else 0)):
			_shoot("drop", hero, facing.rotated(rng.randf_range(-0.12, 0.12)), 620.0, 0.6 * (1.6 if evo else 1.0), (11.0 if not evo else 17.0) * _ar(), 6.0 + lv * 2.5, 2, Color(0.3, 0.65, 1.0), {"knock": 25.0, "word": "철썩!", "look": "drop"})
	lv = lv_of("candy")
	if lv > 0 and _ready_weapon("candy", 1.6 - lv * 0.1, delta):
		evo = evolved.has("candy")
		for k in (1 + lv / 2 + amount + (3 if evo else 0)):
			var t := _nearest(600.0, rng.randi() % 6)
			if t.is_empty():
				break
			# 알록달록 사탕이 날아가서 맞으면 팡! 터져요 (2026-11-29 사용자: "사탕 스킬이 안 보여")
			var cc := Color.from_hsv(rng.randf(), 0.6, 1.0)
			_shoot("candy", hero, (t.pos - hero).normalized(), 480.0, 1.2, 14.0 * _ar(), 6.0 + lv * 2.0, 1, cc, {"look": "candy", "word": "팡!", "candy_r": (95.0 + lv * 8.0) * _ar(), "candy_dmg": 20.0 + lv * 8.0})    # 뭉친 적을 잘 잡게 넓게 (2026-11-29 사용자: "적들이 뭉쳐서 잘 안 죽네")
	lv = lv_of("rope")
	if lv > 0 and _ready_weapon("rope", (1.8 - lv * 0.1) * (0.6 if evolved.has("rope") else 1.0), delta):
		evo = evolved.has("rope")
		var rr := (150.0 + lv * 14.0) * _ar() * (1.3 if evo else 1.0)
		for e in enemies:
			if e.pos.distance_to(hero) < rr + e.radius:
				damage(e, 10.0 + lv * 5.0, ev, 70.0)
		ev.append({"type": "ring", "r": rr, "color": Color(1, 0.45, 0.7), "word": "휙휙!", "fx": "rope"})
	# --- 설사 똥
	lv = lv_of("flush")
	if lv > 0 and _ready_weapon("flush", 3.0 - lv * 0.2, delta):
		evo = evolved.has("flush")
		var t := _nearest(500.0, 0)
		if not t.is_empty():
			var c: Vector2 = t.pos
			var rr := (130.0 + lv * 12.0) * _ar() * (1.4 if evo else 1.0)
			for e in enemies:
				var d: Vector2 = c - e.pos
				if d.length() < rr + e.radius:
					if not e.boss:
						e.pos += d * 0.7    # 소용돌이 가운데로 쏙
					damage(e, (12.0 + lv * 6.0) * (1.5 if evo else 1.0), ev)
			ev.append({"type": "pop", "pos": c, "radius": rr * 0.7, "color": Color(0.35, 0.7, 1.0), "word": "쏴아!", "fx": "flush"})
	lv = lv_of("slide")
	if lv > 0 and _ready_weapon("slide", 0.35, delta):
		evo = evolved.has("slide")
		# 부글 설사길: 밟은 적에게 설사가 묻어 3초 동안 조금씩 아파요 (도트 피해, 2026-11-29 사용자)
		puddles.append({"pos": hero, "r": (30.0 + lv * 3.0) * _ar() * (1.5 if evo else 1.0), "life": 2.5 + lv * 0.4 + (3.0 if evo else 0.0), "dmg": 0.0, "follow": false, "color": Color(0.5, 0.36, 0.1, 0.9), "dot": (7.0 + lv * 4.0) * (1.6 if evo else 1.0)})
	lv = lv_of("plunger")
	if lv > 0 and _ready_weapon("plunger", 1.5 - lv * 0.1, delta):
		evo = evolved.has("plunger")
		for k in (1 + amount + (2 if evo else 0)):
			var t := _nearest(600.0, k)
			if t.is_empty():
				break
			_shoot("plunger", hero, (t.pos - hero).normalized(), 640.0, 1.0, 16.0 * _ar(), 20.0 + lv * 8.0, 1, Color(0.85, 0.15, 0.15), {"knock": -120.0, "pop": evo, "word": "뽁!", "look": "plunger"})
	lv = lv_of("geyser")
	if lv > 0 and _ready_weapon("geyser", 2.0 - lv * 0.12, delta):
		evo = evolved.has("geyser")
		for k in (1 + lv / 2 + amount + (3 if evo else 0)):
			var t := _nearest(550.0, rng.randi() % 8)
			if t.is_empty():
				break
			for e in enemies:
				if (e.pos - t.pos).length() < 55.0 * _ar() + e.radius:
					damage(e, 16.0 + lv * 7.0, ev)
					_slow(e, 0.3, 0.8)
			ev.append({"type": "pop", "pos": t.pos, "radius": 55.0 * _ar(), "color": Color(0.65, 0.45, 0.15), "word": "철퍽!", "fx": "geyser"})
	# --- 방귀 똥
	lv = lv_of("gasball")
	if lv > 0 and _ready_weapon("gasball", 1.8 - lv * 0.12, delta):
		evo = evolved.has("gasball")
		for k in (1 + amount + (2 if evo else 0)):
			_shoot("marble", hero, Vector2.from_angle(rng.randf() * TAU), 120.0, 4.0, (18.0 if not evo else 26.0) * _ar(), 25.0 + lv * 9.0, 1, Color(0.55, 0.85, 0.3), {"pop": true, "word": "푸슉!", "look": "balloon", "src": "gasball"})
	lv = lv_of("twister")
	if lv > 0 and _ready_weapon("twister", 3.0 - lv * 0.2, delta):
		evo = evolved.has("twister")
		for k in (1 + (amount + 1) / 2 + (1 if evo else 0)):
			_shoot("twist", hero, facing.rotated(k * 0.8 - 0.4 * ((amount + 1) / 2 + (1 if evo else 0))), 150.0, 3.5, (30.0 if not evo else 42.0) * _ar(), 12.0 + lv * 5.0, 99, Color(0.6, 0.8, 0.35), {"knock": 100.0, "freeze": 0.6, "word": "휘잉!", "src": "twister", "look": "tornado"})
	lv = lv_of("bombard")
	if lv > 0 and _ready_weapon("bombard", 1.5 - lv * 0.1, delta):
		evo = evolved.has("bombard")
		for k in (2 + lv / 2 + amount + (3 if evo else 0)):
			var at := hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(80.0, 380.0)
			_drop(at, 0.45 + k * 0.06, 60.0 * _ar(), 15.0 + lv * 6.0, ev, Color(0.7, 0.85, 0.25), "뿡!", "bombard")
	lv = lv_of("beans")
	if lv > 0 and _ready_weapon("beans", 1.1 - lv * 0.07, delta):
		evo = evolved.has("beans")
		var n := (5 + lv + amount * 2) * (2 if evo else 1)
		for k in n:
			_shoot("pebble", hero, facing.rotated((k - (n - 1) * 0.5) * 0.12), 560.0, 0.7, 9.0 * _ar(), 7.0 + lv * 2.5, 1, Color(0.45, 0.7, 0.2), {"knock": 20.0, "word": "따닥!", "look": "bean"})
	# --- 얼음 똥
	lv = lv_of("icicle")
	if lv > 0 and _ready_weapon("icicle", 1.4 - lv * 0.08, delta):
		evo = evolved.has("icicle")
		for k in (2 + lv / 2 + amount + (3 if evo else 0)):
			var t := _nearest(550.0, rng.randi() % 8)
			var at: Vector2 = hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(80.0, 300.0) if t.is_empty() else t.pos
			drops.append({"pos": at, "t": 0.3 + k * 0.05, "r": 40.0 * _ar(), "dmg": 14.0 + lv * 6.0, "color": Color(0.7, 0.92, 1.0), "word": "쨍!", "fx": "icicle", "freeze": 0.6 if not evo else 1.2})
			ev.append({"type": "drop", "pos": at, "t": 0.3 + k * 0.05, "r": 40.0 * _ar(), "color": Color(0.7, 0.92, 1.0), "fx": "icicle"})
	lv = lv_of("shard")
	if lv > 0 and _ready_weapon("shard", 1.2 - lv * 0.07, delta):
		evo = evolved.has("shard")
		var n := (8 if evo else 4) + amount
		var spin := time * 0.7
		for k in n:
			_shoot("pebble", hero, Vector2.from_angle(spin + TAU * k / n), 700.0, 0.9, 11.0 * _ar(), 13.0 + lv * 6.0, 4, Color(0.6, 0.9, 1.0), {"freeze": 0.4, "word": "쨍!", "look": "shard"})
	lv = lv_of("blizzard")
	if lv > 0 and _ready_weapon("blizzard", 1.6 - lv * 0.1, delta):
		evo = evolved.has("blizzard")
		var n := (8 + lv * 2 + amount * 2) * (2 if evo else 1)
		for k in n:
			_shoot("drop", hero, Vector2.from_angle(time * 2.0 + TAU * k / n), 260.0, 1.4, 10.0 * _ar(), 5.0 + lv * 2.5, 2, Color(0.95, 0.98, 1.0), {"freeze": 0.5, "word": "사각!", "look": "flake"})
	lv = lv_of("iceway")
	if lv > 0 and _ready_weapon("iceway", 0.4, delta):
		evo = evolved.has("iceway")
		puddles.append({"pos": hero, "r": (30.0 + lv * 3.0) * _ar() * (1.5 if evo else 1.0), "life": 3.0 + lv * 0.4 + (3.0 if evo else 0.0), "dmg": 4.0 + lv * 2.5, "follow": false, "color": Color(0.7, 0.92, 1.0, 0.95), "freeze": 0.2})
	# --- 돌 똥
	lv = lv_of("gravel")
	if lv > 0 and _ready_weapon("gravel", 0.9 - lv * 0.05, delta):
		evo = evolved.has("gravel")
		for k in ((5 if evo else 2) + amount):
			var t := _nearest(600.0, k)
			if t.is_empty():
				break
			_shoot("pebble", hero, (t.pos - hero).normalized().rotated(rng.randf_range(-0.1, 0.1)), 600.0, 0.9, 12.0 * _ar(), 12.0 + lv * 5.0, 1, Color(0.5, 0.48, 0.45), {"knock": 50.0, "word": "퍽!", "look": "pebble"})
	lv = lv_of("stomp")
	if lv > 0 and _ready_weapon("stomp", 3.0 - lv * 0.2, delta):
		evo = evolved.has("stomp")
		var rr := (160.0 + lv * 14.0) * _ar() * (1.3 if evo else 1.0)
		for e in enemies:
			if e.pos.distance_to(hero) < rr + e.radius:
				damage(e, 14.0 + lv * 6.0, ev, 0.0 if e.boss else 200.0)
				if evo:
					_slow(e, 0.0, 0.8)
		ev.append({"type": "ring", "r": rr, "color": Color(0.6, 0.5, 0.4), "word": "쿵쾅!", "fx": "stomp"})
	# 똥건 [제안]: 아령 던지기(원거리, 시작 무기) + 몸으로 부딪치는 근접 스킬
	lv = lv_of("barbell")
	if lv > 0 and _ready_weapon("barbell", 1.3 - lv * 0.06, delta):
		evo = evolved.has("barbell")
		for k in (1 + amount + (3 if evo else 0)):
			var t := _nearest(620.0, k)
			if t.is_empty():
				break
			_shoot("barbell", hero, (t.pos - hero).normalized(), 520.0, 1.2, 16.0 * _ar() * (1.0 + MUSCLE_BARBELL * int(muscle_lv.arm)), 24.0 + lv * 10.0, 2, Color(0.55, 0.58, 0.68), {"knock": 70.0, "pop": evo, "word": "쾅!", "look": "barbell", "big": 1.0 + MUSCLE_BARBELL * int(muscle_lv.arm)})
	lv = lv_of("headbutt")
	if lv > 0 and _ready_weapon("headbutt", (2.6 - lv * 0.2) * (0.8 if evolved.has("headbutt") else 1.0), delta):
		var evo2 := evolved.has("headbutt")
		var hl := int(muscle_lv.head)    # 머리 근육이 크면 더 넓고 세게
		var rr := (92.0 + 11.0 * lv) * _ar() * (1.35 if evo2 else 1.0) * (1.0 + MUSCLE_HEAD_R * hl)    # 12-03 범위 줄임 (몸 바로 앞~둘레)
		for e in enemies:
			if e.pos.distance_to(hero) < rr + e.radius:
				damage(e, (18.0 + lv * 9.0) * (1.8 if evo2 else 1.0) * (1.0 + MUSCLE_HEAD_DMG * hl), ev, 0.0 if e.boss else 170.0)
		ev.append({"type": "headbutt", "radius": rr, "evolved": evo2})
	lv = lv_of("tackle")
	if lv > 0 and _ready_weapon("tackle", (2.8 - lv * 0.2) * (0.8 if evolved.has("tackle") else 1.0), delta):
		var evo2 := evolved.has("tackle")
		var reach := (150.0 + lv * 16.0) * _ar()
		var half := (38.0 + lv * 3.0) * _ar()
		var dirs := [facing, -facing, facing.orthogonal(), -facing.orthogonal()] if evo2 else [facing]
		for dir in dirs:
			for e in enemies:
				var to: Vector2 = e.pos - hero
				var along := to.dot(dir)
				if along > -e.radius and along < reach and absf(to.dot(dir.orthogonal())) < half + e.radius:
					damage(e, 14.0 + lv * 6.0, ev, 0.0 if e.boss else 130.0)
		ev.append({"type": "shoulder", "dirs": dirs, "reach": reach, "evolved": evo2})
	lv = lv_of("pushup")
	if lv > 0 and _ready_weapon("pushup", 3.2 - lv * 0.2, delta):
		var evo2 := evolved.has("pushup")
		var rr := (84.0 + 9.0 * lv) * _ar() * (1.3 if evo2 else 1.0)
		for e in enemies:
			var d: float = e.pos.distance_to(hero)
			if d < rr * 1.45 + e.radius:
				damage(e, (16.0 + lv * 7.0) * (1.0 if d < rr + e.radius else 0.6), ev, 0.0 if e.boss else 180.0)
				if evo2:
					_slow(e, 0.0, 0.8)
		ev.append({"type": "ring", "r": rr * 1.45, "color": Color(0.9, 0.65, 0.45), "word": "쿵!", "fx": "pushup"})
	lv = lv_of("mob")
	if lv > 0 and _ready_weapon("mob", 3.4 - lv * 0.2, delta):
		var evo2 := evolved.has("mob")
		puddles.append({"pos": hero, "r": (80.0 + lv * 10.0) * _ar() * (1.6 if evo2 else 1.0), "life": 2.4 + lv * 0.3, "dmg": 5.0 + lv * 3.0, "follow": evo2, "color": Color(0.62, 0.4, 0.2, 0.5)})
	# 똥연 [제안]: 광선검·UFO·별가루·염력·중력 (위성은 위 파리 블록에서 몸 둘레를 돌아요)
	lv = lv_of("saber")
	if lv > 0 and _ready_weapon("saber", (1.5 - lv * 0.08) * (0.8 if evolved.has("saber") else 1.0), delta):
		var evo2 := evolved.has("saber")
		var t := _nearest(600.0)
		var dir0: Vector2 = facing if t.is_empty() else (t.pos - hero).normalized()
		var angs: Array = [-0.35, 0.0, 0.35] if evo2 else [0.0]
		for k in amount:
			angs.append(0.18 + 0.2 * k)
		for a in angs:
			_shoot("pebble", hero + dir0 * 40.0, dir0.rotated(a), 560.0, 0.55, (24.0 if not evo2 else 36.0) * _ar(), (17.0 + lv * 8.0) * (1.3 if evo2 else 1.0), 5 if evo2 else 4, Color(1.0, 0.45, 0.95), {"knock": 25.0, "word": "챙!", "look": "saberwave", "src": "saber"})
		ev.append({"type": "saber", "dir": dir0, "evolved": evo2})
	lv = lv_of("ufo")
	if lv > 0 and _ready_weapon("ufo", 2.2 - lv * 0.12, delta):
		var evo2 := evolved.has("ufo")
		for k in (1 + lv / 3 + amount + (2 if evo2 else 0)):
			var t := _nearest(700.0, rng.randi() % 5)
			var at: Vector2 = hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(100.0, 260.0) if t.is_empty() else t.pos
			var rr := (70.0 + lv * 5.0) * _ar() * (1.4 if evo2 else 1.0)
			var dmg := (19.0 + lv * 8.0) * (1.4 if evo2 else 1.0)
			drops.append({"pos": at, "t": 0.55 + k * 0.12, "r": rr, "dmg": dmg, "color": Color(1.0, 0.45, 0.9), "word": "슈웅!", "fx": "ufo", "src": "ufo"})
			if evo2:
				drops[drops.size() - 1]["freeze"] = 0.8
			ev.append({"type": "drop", "pos": at, "t": 0.55 + k * 0.12, "r": rr, "color": Color(1.0, 0.45, 0.9), "fx": "ufo"})
	lv = lv_of("stardust")
	if lv > 0 and _ready_weapon("stardust", 1.4 - lv * 0.08, delta):
		var evo2 := evolved.has("stardust")
		var n := (3 + lv / 3 + amount) * (2 if evo2 else 1)
		var t := _nearest(600.0)
		var dir0: Vector2 = facing if t.is_empty() else (t.pos - hero).normalized()
		for k in n:
			var a := (float(k) / maxf(n - 1, 1) - 0.5) * 1.0
			_shoot("pebble", hero, dir0.rotated(a), 520.0, 0.85, 13.0 * _ar(), (10.0 + lv * 4.0), 2 if evo2 else 1, Color(1.0, 0.9, 0.4), {"knock": 12.0, "word": "반짝!", "look": "star", "src": "stardust"})
	lv = lv_of("psychic")
	if lv > 0 and _ready_weapon("psychic", 3.6 - lv * 0.2, delta):
		var evo2 := evolved.has("psychic")
		var rr := (120.0 + lv * 12.0) * _ar() * (1.3 if evo2 else 1.0)
		for e in enemies:
			if e.pos.distance_to(hero) < rr + e.radius:
				damage(e, 10.0 + lv * 5.0, ev, 0.0)
				_slow(e, 0.0, 1.6 if evo2 else 0.9)
		ev.append({"type": "ring", "r": rr, "color": Color(0.75, 0.55, 1.0), "word": "찌릿!", "fx": "psychic"})
	lv = lv_of("gravity")
	if lv > 0 and _ready_weapon("gravity", 4.0 - lv * 0.22, delta):
		var evo2 := evolved.has("gravity")
		var t := _nearest(600.0, rng.randi() % 3)
		var at: Vector2 = hero + facing * 200.0 if t.is_empty() else t.pos
		puddles.append({"pos": at, "r": (70.0 + lv * 6.0) * _ar() * (1.5 if evo2 else 1.0), "life": 2.6 + lv * 0.2, "dmg": 5.0 + lv * 4.0, "follow": false, "color": Color(0.5, 0.3, 0.9, 0.9), "src": "gravity", "pull": 260.0 if evo2 else 170.0, "freeze": 0.7, "gravity": true})
	lv = lv_of("spikes")
	if lv > 0 and _ready_weapon("spikes", 2.0 - lv * 0.12, delta):
		evo = evolved.has("spikes")
		for line in ([-0.5, 0.0, 0.5] if evo else [0.0]):
			var d := facing.rotated(line)
			for k in (4 + lv / 2):
				var at := hero + d * (70.0 + k * 70.0)
				_strike_pop_col(at, 42.0 * _ar(), 14.0 + lv * 6.0, ev, Color(0.55, 0.5, 0.45), "뾰족!", "spike")
	lv = lv_of("meteor")
	if lv > 0 and _ready_weapon("meteor", 4.5 - lv * 0.3, delta):
		evo = evolved.has("meteor")
		for k in ((3 if evo else 1) + (amount + 1) / 2):
			var t := _nearest(700.0, rng.randi() % 5)
			var at: Vector2 = hero + Vector2.from_angle(rng.randf() * TAU) * 250.0 if t.is_empty() else t.pos
			_drop(at, 0.6 + k * 0.15, (120.0 + lv * 10.0) * _ar(), 45.0 + lv * 18.0, ev, Color(1, 0.5, 0.15), "콰광!", "meteor")


## 한 곳에 펑! (색과 글자를 골라요)
func _strike_pop_col(at: Vector2, r: float, dmg: float, ev: Array, col: Color, word: String, fx := "") -> void:
	# 방귀 폭발(풍선·지뢰·폭격)은 터진 곳에서 바깥으로 크게 밀어요 (2026-12-06)
	var kb := 130.0 if fx == "fartpop" or fx == "bombard" else 30.0
	if kb > 30.0:
		_knock_org = at
	for e in enemies.duplicate():
		if e.hp > 0.0 and (e.pos - at).length() < r + e.radius:
			damage(e, dmg, ev, 0.0 if e.boss and kb > 30.0 else kb)
	_knock_org = Vector2.INF
	ev.append({"type": "pop", "pos": at, "radius": r, "color": col, "word": word, "fx": fx})


## 하늘에서 떨어뜨려요: 떨어지는 모습이 보이고, 땅에 닿는 순간 아파요 (2026-11-29 사용자: "투사체가 확실히 보였으면")
func _drop(at: Vector2, fall: float, r: float, dmg: float, ev: Array, col: Color, word: String, fx: String) -> void:
	var evo := evolved.has(_src)
	drops.append({"pos": at, "t": fall, "r": r, "dmg": dmg, "color": col, "word": word, "fx": fx, "evo": evo})
	ev.append({"type": "drop", "pos": at, "t": fall, "r": r, "color": col, "fx": fx, "evo": evo})


func _land_drops(delta: float, ev: Array) -> void:
	for d in drops.duplicate():
		d.t -= delta
		if d.t <= 0.0:
			drops.erase(d)
			if d.has("src"):
				_src = String(d.src)
			if d.has("freeze"):
				for e in enemies:
					if (e.pos - d.pos).length() < d.r + e.radius:
						_slow(e, 0.0, float(d.freeze))
			var n0 := ev.size()
			_strike_pop_col(d.pos, d.r, d.dmg, ev, d.color, d.word, d.fx)
			if d.get("evo", false):
				for i in range(n0, ev.size()):
					if ev[i].type == "pop":
						ev[i].evo = true


## 날아가는 것들 (부메랑, 얼음 조각)
func _move_shots(delta: float, ev: Array) -> void:
	_stamp()
	_from_shot = true    # 날아가는 것에 맞은 피해 (갈래 룬은 이미 여러 갈래로 날아가서, 맞을 때 또 갈라지지 않아요)
	for sh in shots.duplicate():
		_src = String(sh.get("src", sh.kind))
		if sh.kind == "boomerang":
			sh.t += delta
			var k: float = sh.t / sh.T
			sh.pos = hero + sh.dir * sh.reach * 4.0 * k * (1.0 - k)
			if k >= 1.0:
				shots.erase(sh)
				continue
		else:
			sh.life -= delta
			sh.pos += sh.vel * delta
			if sh.has("grow"):
				sh.r += float(sh.grow) * delta
			if sh.life <= 0.0:
				shots.erase(sh)
				continue
		for e in enemies:
			if (e.pos - sh.pos).length() < e.radius + sh.r:
				if sh.kind == "boomerang":
					if not _hit_once(e, "b%d" % sh.sid, 0.4):
						continue
					damage(e, sh.dmg, ev, 45.0)
					ev.append({"type": "bhit", "pos": e.pos, "evolved": evolved.has("boomerang")})
				elif not sh.hit.has(e.id):
					sh.hit[e.id] = true
					damage(e, sh.dmg * (1.0 + (sh.r / 18.0 - 1.0) * 0.5 if sh.kind == "snow" else 1.0), ev, float(sh.get("knock", 0.0)))
					if float(sh.freeze) < 1.0:
						_slow(e, sh.freeze, 1.5)
					if sh.kind == "ice":
						ev.append({"type": "ice_hit", "pos": e.pos, "evo": evolved.has("ice")})
					elif sh.has("candy_r"):
						_strike_pop_col(e.pos, float(sh.candy_r), float(sh.candy_dmg), ev, sh.color, "팡!", "candy")
					elif sh.get("pop", false):
						if String(sh.get("src", "")) == "gasball":
							_strike_pop_col(e.pos, 70.0, sh.dmg * 0.6, ev, sh.color, String(sh.get("word", "푸슉!")), "fartpop")
						else:
							_strike_pop(e.pos, 70.0, sh.dmg * 0.6, ev)
					if sh.kind != "ice":
						ev.append({"type": "shot_hit", "pos": e.pos, "color": sh.color, "word": String(sh.get("word", "")), "big": sh.kind == "plunger" or sh.kind == "boulder", "src": String(sh.get("src", ""))})
					sh.pierce -= 1
					if sh.pierce <= 0:
						shots.erase(sh)
						break


	_from_shot = false


func _strike_pop(at: Vector2, r: float, dmg: float, ev: Array) -> void:
	for e in enemies:
		if (e.pos - at).length() < r + e.radius:
			damage(e, dmg, ev)
	ev.append({"type": "boom", "pos": at, "radius": r})


func _strike(at: Vector2, r: float, dmg: float, ev: Array) -> void:
	for e in enemies:
		if (e.pos - at).length() < r + e.radius:
			damage(e, dmg, ev)
	ev.append({"type": "bolt", "pos": at, "radius": r})


## 가시 갑옷: 맞으면 가시가 사방으로 튀어요
func _thorn_burst(ev: Array) -> void:
	var lv := lv_of("thorns")
	if lv <= 0:
		return
	_src = "thorns"
	var r: float = 130.0 * bonus.area
	for e in enemies:
		if (e.pos - hero).length() < r + e.radius:
			damage(e, (20.0 + lv * 12.0) * (2.0 if evolved.has("thorns") else 1.0), ev, 80.0)
	ev.append({"type": "thorns", "radius": r})


func cloud_radius() -> float:
	var lv := lv_of("cloud")
	if lv <= 0:
		return 0.0
	return (90.0 + lv * 15.0) * bonus.area * float(rune_fx.get("cloud", {}).get("giant", 1.0)) * (1.6 if evolved.has("cloud") else 1.0)


## 사슬 철퇴 공들의 자리
## 사슬 철퇴 강화 설명 (2026-11-29 사용자: "빙글빙글 돌아요? 자세히, 피해가 얼마나 오르는지")
func chain_text(lv: int) -> String:
	var n := 1 + int(lv >= 2) + int(lv >= 4) + int(passives.get("crown", 0))
	return "철퇴 %d개가 왕자 둘레를 빙글빙글 돌아요 (레벨 %d)\n닿은 적에게 피해 %d씩 (레벨마다 +4)\n레벨 2, 4에서 철퇴가 1개씩 늘어요. 금왕관이 있으면 1개 더" % [n, lv, 7 + lv * 4]


## 무기별 피해 (코드의 피해식과 같아요): [기본 피해, 레벨마다 늘어나는 피해]
const DMG_LINE := {
	"sword": [10, 5], "chain": [7, 4], "fist": [20, 10], "bomb": [16, 7], "flies": [4, 2],
	"beam": [15, 8], "boomerang": [12, 6], "cloud": [3, 2], "lightning": [25, 10], "thorns": [4, 3],
	"puddle": [4, 3], "ice": [8, 4], "marbles": [7, 3], "slingshot": [22, 9], "banana": [16, 7],
	"spray": [6, 3], "stink": [14, 7], "mine": [30, 12], "snowball": [14, 6], "frost": [8, 4],
	"boulder": [24, 9], "quake": [20, 8], "plane": [12, 5], "squirt": [6, 2], "candy": [6, 2],
	"rope": [10, 5], "plunger": [20, 8], "flush": [12, 6], "slide": [7, 4], "geyser": [16, 7],
	"twister": [12, 5], "bombard": [15, 6], "beans": [7, 2], "icicle": [14, 6], "shard": [13, 6],
	"blizzard": [5, 2], "iceway": [4, 2], "stomp": [14, 6], "meteor": [45, 18],
	"gasball": [25, 9], "gravel": [12, 5], "spikes": [14, 6],
	"barbell": [24, 10], "headbutt": [18, 9], "tackle": [14, 6], "pushup": [16, 7], "dungfly": [4, 2], "mob": [5, 3], "musclearmor": [6, 3],
	"saber": [17, 8], "ufo": [19, 8], "satellite": [4, 2], "stardust": [10, 4], "psychic": [10, 5], "gravity": [5, 4],
}


## 업그레이드 카드 설명: 레벨에 따라 피해가 얼마나 오르는지 적어요 (2026-11-29 사용자: "자세히, 피해가 얼마나 오르는지")
## 강화창 전투력: 판 기록이 없어도 보이게, 스킬 피해 공식으로 계산해요 (2026-11-29 사용자: "데미지를 만들어서 스킬창에 두라니깐")
## = 판에서 최고 레벨일 때 한 방 피해 × 강화 보너스 × 10
static func skill_power(id: String, up_lv: int, star := 0) -> int:
	var d: Array = DMG_LINE.get(id, [10, 4])
	var hit := float(d[0]) + float(d[1]) * MAX_LEVEL
	return int(round(hit * (1.0 + SKILL_DMG_PER * up_lv) * (1.0 + Remote.num("star_dmg") * star) * 10.0))


static func skill_hit(id: String, up_lv: int) -> int:
	var d: Array = DMG_LINE.get(id, [10, 4])
	return int(round((float(d[0]) + float(d[1]) * MAX_LEVEL) * (1.0 + SKILL_DMG_PER * up_lv)))


func upgrade_text(id: String, lv: int) -> String:
	if id == "chain":
		return chain_text(lv)
	var base := weapon_desc(id)
	if not DMG_LINE.has(id):
		return base + "\n레벨이 오를수록 더 세게 아파요"
	var d: Array = DMG_LINE[id]
	return "%s\n피해 %d (레벨 %d), 레벨마다 +%d" % [base, int(d[0]) + int(d[1]) * lv, lv, int(d[1])]


func chain_balls() -> Array:
	var lv := int(weapons.get("chain", 0))
	var out: Array = []
	if lv <= 0:
		return out
	var count := 1 + int(lv >= 2) + int(lv >= 4)
	if evolved.has("chain"):
		count = 5
	# 금왕관(개수 +1)을 고르면 철퇴도 한 개씩 늘어나요 (2026-11-29 사용자: "왕관 늘릴때 철퇴는 안늘어")
	count += int(passives.get("crown", 0))
	var r: float = (110.0 + lv * 8.0) * bonus.area
	for i in count:
		var a := chain_angle + TAU * i / count
		out.append(hero + Vector2(cos(a), sin(a)) * r)
	return out


func _nearest(max_dist: float, skip := 0) -> Dictionary:
	var sorted: Array = []
	for e in enemies:
		var d: float = (e.pos - hero).length()
		if d < max_dist:
			sorted.append([d, e])
	if sorted.is_empty():
		return {}
	sorted.sort_custom(func(a, b): return a[0] < b[0])
	return sorted[mini(skip, sorted.size() - 1)][1]


func _enemy_by_id(id: int) -> Dictionary:
	if id < 0:
		return {}
	for e in enemies:
		if e.id == id:
			return e
	return {}


# ------------------------------------------------------------------ 구슬과 레벨업

## 똥 특성 (중간 보스를 물리치면 둘 중 하나): 체력형 "튼튼한 똥", 공격형 "매운 똥". 겹쳐서 쌓여요.
const TRAITS := {
	"trait_hp": {"name": "튼튼한 똥", "desc": "최대 체력 +5%, 방어력 +4%, 체력 회복 UP"},
	"trait_atk": {"name": "매운 똥", "desc": "공격력 +15%, 크리티컬 +3%, 공격 속도 +5%"},
	"trait_kid": {"name": "쑥쑥 똥", "desc": "경험치 +12%, 구슬 줍는 거리 +20%, 체력 +3%"},
	"trait_runny": {"name": "주르륵 똥", "desc": "이동 속도 +8%, 지나간 자리에 설사 웅덩이"},
	"trait_gassy": {"name": "독가스 똥", "desc": "뿡! 방귀가 더 자주, 1.5배 세게 (한 번 더 고를 때마다 한 칸씩 더)"},
	"trait_icy": {"name": "냉동 똥", "desc": "때린 적이 꽁꽁 느려져요, 크리티컬 +3%"},
	"trait_rock": {"name": "바위 똥", "desc": "방어력 +6%, 부딪힌 적이 아파하고 튕겨 나가요"},
	"trait_prince": {"name": "황금 똥", "desc": "공격력 +10%, 각성 게이지 1.3배 빨리"},
	"trait_ddonggun": {"name": "근육 똥", "desc": "근육이 커질 때마다 공격력 +2.4% 더 (최대 +12%), 방어력 +3%"},
	"trait_ddongyeon": {"name": "외계 똥", "desc": "크리티컬 +4%, 이동 속도 +5%, 공격 속도 +4%"},
}
var traits := {}
var pending_traits := 0


## 중간 보스 뒤 특성: 튼튼한 똥, 매운 똥, 그리고 캐릭터마다 다른 특성 하나 (2026-11-28 사용자: "각 똥들의 특성")
func trait_choices() -> Array:
	var out: Array = []
	for id in ["trait_hp", "trait_atk", "trait_" + hero_id]:
		if not TRAITS.has(id):
			continue
		var n := int(traits.get(id, 0)) + 1
		out.append({"kind": "trait", "id": id, "name": TRAITS[id].name, "level": n,
			"title": TRAITS[id].name + ("" if n == 1 else " ×%d" % n), "desc": TRAITS[id].desc})
	return out


func trait_lv(id: String) -> int:
	return int(traits.get(id, 0))


func _apply_trait(id: String) -> void:
	traits[id] = int(traits.get(id, 0)) + 1
	match id:
		"trait_kid":
			bonus.xp += 0.12
			bonus.magnet += 0.2
			max_hp += hp_base() * 0.03
			hp += hp_base() * 0.03
			return
		"trait_runny":
			bonus.speed += 0.08
			return
		"trait_gassy", "trait_icy":
			return
		"trait_rock":
			bonus.armor += 0.06
			return
		"trait_prince":
			bonus.dmg += 0.10
			god_rate *= 1.3
			return
		"trait_ddonggun":
			bonus.armor += 0.03
			muscle_max_add += 0.12
			return
		"trait_ddongyeon":
			crit_bonus += 0.04
			bonus.speed += 0.05
			bonus.cool = maxf(bonus.cool - 0.04, 0.45)
			return
	if id == "trait_hp":
		max_hp += hp_base() * 0.05
		hp += hp_base() * 0.05
		bonus.armor += 0.04
		bonus.regen += 0.2
	else:
		bonus.dmg += 0.15
		bonus.cool = maxf(bonus.cool - 0.05, 0.45)
		bonus.area += 0.05


## 캐릭터 강화 (2026-11-29 사용자: "똥대장간은 빼고 각 캐릭 강하게, 각 캐릭마다 별도로 렙업").
## 똥전으로 캐릭터마다 따로 Lv을 올려요. 한 Lv마다 그 똥에 맞는 능력이 조금씩 올라요.
const HERO_LV_MAX := 100    # 2026-12-13 주인님 "초월 케릭은 100렙까지": 50 → 100 (비용은 기존 곡선 이어서). 이전: 20 → 30 → 50
## 2026-12-14 주인님 "레벨당 증가체력 전체적으로 늘려줘" → 레벨당 체력 2배
const HERO_GROWTH := {
	"kid": {"hp": 8.0, "dmg": 0.03, "xp": 0.02},
	"runny": {"hp": 8.0, "dmg": 0.03, "speed": 0.015},
	"gassy": {"hp": 10.0, "dmg": 0.025, "area": 0.015},
	"icy": {"hp": 8.0, "dmg": 0.025, "crit": 0.006},
	"rock": {"hp": 14.0, "dmg": 0.02, "armor": 0.01},
	"prince": {"hp": 10.0, "dmg": 0.03, "cool": 0.01},
	"ddonggun": {"hp": 12.0, "dmg": 0.025, "area": 0.01},
	"ddongyeon": {"hp": 10.0, "dmg": 0.03, "crit": 0.005},
}
const GROWTH_NAMES := {"hp": "체력", "dmg": "공격력", "xp": "경험치", "speed": "이동 속도", "area": "공격 범위", "crit": "크리티컬", "armor": "방어력", "cool": "공격 속도"}


## Lv을 lv에서 lv+1로 올리는 값
## Lv1→2는 100 똥전 고정 (2026-12-06 주인님), 그다음부터 한 단계에 +40 × 원격 upgrade_cost_mult
static func _lv_cost(lv: int) -> int:
	if lv < 1:
		return roundi(40.0 * Remote.num("upgrade_cost_mult"))
	return 100 + roundi(40.0 * float(lv - 1) * Remote.num("upgrade_cost_mult"))


static func hero_lv_cost(lv: int) -> int:
	# 2026-12-13 주인님 "50 이후부터는 똥전 사용량 많이 늘려": Lv50부터 기존 곡선 x (3 + 0.1 x (Lv-50)) (원격 high_cost_mult/high_cost_step)
	var c := _lv_cost(lv)
	if lv >= 50:
		c = roundi(float(c) * (Remote.num("high_cost_mult") + Remote.num("high_cost_step") * float(lv - 50)))
	return c    # 2026-12-06 주인님 "강화 똥전 1.2배"


## "체력 +4, 공격력 +3%" 처럼 한 Lv에 오르는 것
static func growth_text(hid: String, n := 1) -> String:
	var out: Array = []
	var g: Dictionary = HERO_GROWTH.get(hid, {})
	for k in g:
		var v: float = float(g[k]) * n
		out.append("%s +%s" % [GROWTH_NAMES[k], str(int(round(v))) if k == "hp" else ("%s%%" % _pct(v * 100.0))])
	return ", ".join(out)


static func _pct(v: float) -> String:
	return str(int(round(v))) if absf(v - round(v)) < 0.05 else "%.1f" % v


## 캐릭터 Lv 효과 (Lv 1은 그대로, Lv 2부터 한 단계씩)
## 스킬별 강화 (2026-11-29 사용자: "캐릭터 강하게에서 스킬별 강화도"): 캐릭터마다, 스킬마다 Lv 0~5, Lv마다 그 스킬 피해 +5%
const SKILL_LV_MAX := 50    # 2026-12-13 주인님 "스킬도 50렙까지": 30 → 50 (Lv31~50 비용은 기존 곡선 그대로 이어서). 이전 2026-12-06: 20 → 30
const SKILL_DMG_PER := 0.05    # 2026-11-29 사용자 "15%면 너무 높아 5%로"
var skill_up: Dictionary = {}    # {스킬 id: 강화 Lv}


static func skill_lv_cost(lv: int) -> int:
	# 2026-12-13 주인님 "스킬은 30 이후 사용량 더 늘려": Lv30부터 기존 곡선 x (2 + 0.1 x (Lv-30)) (원격 skill_high_cost_mult/step)
	var c := _lv_cost(lv)
	if lv >= 30:
		c = roundi(float(c) * (Remote.num("skill_high_cost_mult") + Remote.num("skill_high_cost_step") * float(lv - 30)))
	return c    # 2026-12-06 강화 똥전 ×1.2 (원격). 이전 2026-11-29 사용자 "스킬강화 똥전 소모 더": 20+20lv → 40+40lv 


## 캐릭터마다 무기 수는 같고(6개) 스타일만 달라요. 강화 비용도 같아요.
static func skill_cost_of(_hid: String, lv: int) -> int:
	return skill_lv_cost(lv)


static func kit_of(hid: String) -> Array:
	return HERO_KITS.get(hid, WEAPONS.keys())


func apply_skill_levels(levels: Dictionary, stars := {}) -> void:
	skill_up = levels.duplicate()
	skill_star = stars.duplicate()


## 초월 (2026-12-13 [제안]): 스킬 Lv50 다음 ★1~5, 캐릭터 Lv100 다음 ★1~3. 수치는 원격 star_* 로 조절
const SKILL_STAR_MAX := 5
const HERO_STAR_MAX := 3
const STAR3_AREA := 0.15    # ★3: 그 스킬 범위 +15%
const STAR3_COOL := 0.14    # ★3: 그 스킬 더 자주 쏴요 (+14%)
var skill_star: Dictionary = {}    # {스킬 id: 초월 ★}
var hero_star := 0
var hero_star_atk := 1.0


static func skill_star_cost(star: int) -> int:
	return int(Remote.num("star_skill_cost")) * (star + 1)    # ★1 5,000 → ★5 25,000


static func hero_star_cost(star: int) -> int:
	return [30000, 50000, 80000][clampi(star, 0, 2)]


## 캐릭터 초월: 체력·공격 +3%씩 (★3은 몸에 빛)
func apply_hero_star(n: int) -> void:
	hero_star = n
	var m := 1.0 + Remote.num("star_hero") * n
	max_hp *= m
	hp = max_hp
	hero_star_atk = m


func apply_hero_level(lv: int) -> void:
	var n := maxi(lv - 1, 0)
	var g: Dictionary = HERO_GROWTH.get(hero_id, {})
	for k in g:
		var v: float = float(g[k]) * n
		match k:
			"hp":
				max_hp += v
				hp = max_hp
			"crit":
				crit_bonus += v
			"cool":
				bonus.cool = maxf(bonus.cool - v, 0.5)
			_:
				bonus[k] += v


## (옛) 똥 대장간 영구 강화 — 이제 메뉴에서 빠졌고, 산 강화는 똥전으로 돌려줘요 (Save.refund_forge)
const FORGE := {
	"heart": {"name": "튼튼 심장", "per": "최대 체력 +12", "max": 5, "cost": 60},
	"power": {"name": "단단한 주먹", "per": "공격력 +6%", "max": 5, "cost": 80},
	"armor": {"name": "똥 갑옷", "per": "방어력 +4%", "max": 5, "cost": 80},
	"swift": {"name": "빠른 신발", "per": "이동 속도 +5%", "max": 5, "cost": 60},
	"magnet": {"name": "자석 반지", "per": "줍는 거리 +15%", "max": 5, "cost": 40},
	"luck": {"name": "행운 네잎", "per": "행운 +10% (아이템·크리티컬)", "max": 5, "cost": 90},
	"book": {"name": "공부 책", "per": "경험치 +6%", "max": 5, "cost": 70},
	"dumbbell": {"name": "아령 연습", "per": "공격 속도 +4%", "max": 5, "cost": 100},
}


static func forge_cost(id: String, lv: int) -> int:
	return int(FORGE[id].cost) * (lv + 1)


## 똥 옷장: 똥전으로 사서 끼우는 장비 (2026-11-28 사용자: "똥전을 모아서 아이템도 착용할 수 있으면").
## 모자·신발·장신구 한 칸에 하나씩. 끼운 장비는 몸에 보이고 판 시작부터 힘이 돼요.
const EQUIP_SLOTS := {"hat": "모자", "glove": "장갑", "shoe": "신발", "armor": "갑옷", "acc": "목걸이"}
## 장비 (2026-11-28 사용자: "똥전 아이템 능력치 낮추고 아이템 더 늘려줘", "장비들도 각 캐릭터에 맞춰서 다 다르게").
## hero가 ""이면 모두 낄 수 있고, 이름이 있으면 그 똥만 끼워요. fx: 더해 주는 능력치 (조금씩만).
const EQUIP := {
	"hat_straw": {"slot": "hat", "hero": "", "retired": true, "name": "밀짚모자", "desc": "최대 체력 +2%", "cost": 120, "fx": {"hp": 2.0}},
	"hat_pirate": {"slot": "hat", "hero": "", "retired": true, "name": "해적 모자", "desc": "크리티컬 +3%", "cost": 300, "fx": {"crit": 0.03}},
	"hat_propeller": {"slot": "hat", "hero": "", "retired": true, "name": "프로펠러 모자", "desc": "이동 속도 +5%", "cost": 450, "fx": {"speed": 0.05}},
	"hat_toilet": {"slot": "hat", "hero": "", "retired": true, "name": "변기 뚜껑 투구", "desc": "방어력 +5%", "cost": 700, "fx": {"armor": 0.05}},
	"hat_cap": {"slot": "hat", "hero": "kid", "name": "꼬마 야구 모자", "desc": "경험치 +6%", "cost": 250, "fx": {"xp": 0.06}},
	"hat_bucket": {"slot": "hat", "hero": "runny", "name": "졸졸 양동이", "desc": "공격 범위 +5%", "cost": 300, "fx": {"area": 0.05}},
	"hat_gasmask": {"slot": "hat", "hero": "gassy", "name": "뿡뿡 방독면", "desc": "방어력 +4%, 체력 +1%", "cost": 350, "fx": {"armor": 0.04, "hp": 1.0}},
	"hat_beanie": {"slot": "hat", "hero": "icy", "name": "꽁꽁 털방울", "desc": "크리티컬 +4%", "cost": 350, "fx": {"crit": 0.04}},
	"hat_miner": {"slot": "hat", "hero": "rock", "name": "돌 광부 헬멧", "desc": "방어력 +6%", "cost": 450, "fx": {"armor": 0.06}},
	"hat_tiara": {"slot": "hat", "hero": "prince", "name": "왕관 깃털", "desc": "공격력 +5%", "cost": 600, "fx": {"dmg": 0.05}},
	"shoe_slipper": {"slot": "shoe", "hero": "", "retired": true, "name": "삼선 슬리퍼", "desc": "이동 속도 +3%", "cost": 100, "fx": {"speed": 0.03}},
	"shoe_sneaker": {"slot": "shoe", "hero": "", "retired": true, "name": "번쩍 운동화", "desc": "이동 +4%, 줍는 거리 +8%", "cost": 300, "fx": {"speed": 0.04, "magnet": 0.08}},
	"shoe_spring": {"slot": "shoe", "hero": "", "retired": true, "name": "스프링 신발", "desc": "이동 +3%, 공격 속도 +3%", "cost": 600, "fx": {"speed": 0.03, "cool": 0.03}},
	"shoe_rain": {"slot": "shoe", "hero": "kid", "name": "풍덩 장화", "desc": "이동 +4%, 체력 +5", "cost": 250, "fx": {"speed": 0.04, "hp_flat": 5.0}},
	"shoe_flipper": {"slot": "shoe", "hero": "runny", "name": "첨벙 오리발", "desc": "이동 속도 +6%", "cost": 300, "fx": {"speed": 0.06}},
	"shoe_cork": {"slot": "shoe", "hero": "gassy", "name": "뿡뿡 고무신", "desc": "공격 속도 +4%", "cost": 350, "fx": {"cool": 0.04}},
	"shoe_skate": {"slot": "shoe", "hero": "icy", "name": "쌩쌩 스케이트", "desc": "이동 속도 +7%", "cost": 400, "fx": {"speed": 0.07}},
	"shoe_boot": {"slot": "shoe", "hero": "rock", "name": "쿵쿵 쇠 장화", "desc": "체력 +12", "cost": 400, "fx": {"hp_flat": 12.0}},
	"shoe_royal": {"slot": "shoe", "hero": "prince", "name": "반짝 금장화", "desc": "이동 +4%, 공격 속도 +3%", "cost": 600, "fx": {"speed": 0.04, "cool": 0.03}},
	"acc_duck": {"slot": "acc", "hero": "", "retired": true, "name": "고무 오리", "desc": "행운 +10%", "cost": 150, "fx": {"luck": 0.1}},
	"acc_scarf": {"slot": "acc", "hero": "", "retired": true, "name": "휴지 목도리", "desc": "체력 회복 +0.2/초", "cost": 350, "fx": {"regen": 0.2}},
	"acc_plunger": {"slot": "acc", "hero": "", "retired": true, "name": "황금 뚫어뻥", "desc": "공격력 +6%", "cost": 900, "fx": {"dmg": 0.06}},
	"acc_lollipop": {"slot": "acc", "hero": "kid", "name": "무지개 사탕", "desc": "체력 회복 +0.25/초", "cost": 250, "fx": {"regen": 0.25}},
	"acc_tissue": {"slot": "acc", "hero": "runny", "name": "줄줄 휴지", "desc": "행운 +12%", "cost": 300, "fx": {"luck": 0.12}},
	"acc_balloon": {"slot": "acc", "hero": "gassy", "name": "빵빵 풍선", "desc": "공격 범위 +6%", "cost": 350, "fx": {"area": 0.06}},
	"acc_icicle": {"slot": "acc", "hero": "icy", "name": "반짝 고드름", "desc": "공격력 +5%", "cost": 450, "fx": {"dmg": 0.05}},
	"acc_pickaxe": {"slot": "acc", "hero": "rock", "name": "쩍쩍 곡괭이", "desc": "공격력 +6%", "cost": 450, "fx": {"dmg": 0.06}},
	"acc_medal": {"slot": "acc", "hero": "prince", "name": "황금 훈장", "desc": "크리티컬 +4%", "cost": 700, "fx": {"crit": 0.04}},
	"hat_headband": {"slot": "hat", "hero": "ddonggun", "name": "땀 머리띠", "desc": "공격력 +5%", "cost": 450, "fx": {"dmg": 0.05}},
	"shoe_gym": {"slot": "shoe", "hero": "ddonggun", "name": "쿵쿵 헬스화", "desc": "체력 +12", "cost": 400, "fx": {"hp_flat": 12.0}},
	"acc_shaker": {"slot": "acc", "hero": "ddonggun", "name": "단백질 쉐이커", "desc": "체력 회복 +0.25/초", "cost": 450, "fx": {"regen": 0.25}},
	"hat_antenna": {"slot": "hat", "hero": "ddongyeon", "name": "반짝 안테나", "desc": "행운 +12%", "cost": 450, "fx": {"luck": 0.12}},
	"shoe_ufo": {"slot": "shoe", "hero": "ddongyeon", "name": "둥실 UFO 신발", "desc": "이동 속도 +6%", "cost": 400, "fx": {"speed": 0.06}},
	"acc_orb": {"slot": "acc", "hero": "ddongyeon", "name": "별빛 구슬", "desc": "공격 범위 +6%", "cost": 450, "fx": {"area": 0.06}},
	# 2026-12-04 주인님 "옷장 옷 더, 캐릭 특성에 맞게": 영웅마다 칸(모자·신발·장신구)에 하나씩 더 → 6벌
	"hat_flower": {"slot": "hat", "hero": "kid", "name": "새싹 꽃 화관", "desc": "최대 체력 +2%", "cost": 300, "fx": {"hp": 2.0}},
	"shoe_frog": {"slot": "shoe", "hero": "kid", "name": "폴짝 개구리 신발", "desc": "이동 +3%, 줍는 거리 +10%", "cost": 300, "fx": {"speed": 0.03, "magnet": 0.1}},
	"acc_sling": {"slot": "acc", "hero": "kid", "name": "꼬마 새총", "desc": "공격력 +4%", "cost": 350, "fx": {"dmg": 0.04}},
	"hat_goggles": {"slot": "hat", "hero": "runny", "name": "첨벙 물안경", "desc": "크리티컬 +4%", "cost": 350, "fx": {"crit": 0.04}},
	"shoe_jet": {"slot": "shoe", "hero": "runny", "name": "로켓 분사 신발", "desc": "이동 속도 +7%", "cost": 450, "fx": {"speed": 0.07}},
	"acc_tube": {"slot": "acc", "hero": "runny", "name": "빙글 튜브", "desc": "최대 체력 +10", "cost": 350, "fx": {"hp_flat": 10.0}},
	"hat_cloud": {"slot": "hat", "hero": "gassy", "name": "뭉게 방귀 구름", "desc": "공격 범위 +6%", "cost": 400, "fx": {"area": 0.06}},
	"shoe_smoke": {"slot": "shoe", "hero": "gassy", "name": "퐁퐁 연기 신발", "desc": "이동 +4%, 줍는 거리 +8%", "cost": 400, "fx": {"speed": 0.04, "magnet": 0.08}},
	"acc_beans": {"slot": "acc", "hero": "gassy", "name": "콩 주머니", "desc": "공격력 +5%", "cost": 400, "fx": {"dmg": 0.05}},
	"hat_snowman": {"slot": "hat", "hero": "icy", "name": "눈사람 높은 모자", "desc": "방어력 +5%", "cost": 400, "fx": {"armor": 0.05}},
	"shoe_snowshoe": {"slot": "shoe", "hero": "icy", "name": "뽀드득 눈신", "desc": "최대 체력 +10", "cost": 400, "fx": {"hp_flat": 10.0}},
	"acc_frost": {"slot": "acc", "hero": "icy", "name": "눈꽃 목걸이", "desc": "공격 속도 +4%", "cost": 500, "fx": {"cool": 0.04}},
	"hat_horn": {"slot": "hat", "hero": "rock", "name": "뿔 달린 바위 투구", "desc": "공격력 +5%", "cost": 500, "fx": {"dmg": 0.05}},
	"shoe_rubble": {"slot": "shoe", "hero": "rock", "name": "자갈 덩이 신발", "desc": "방어력 +5%", "cost": 450, "fx": {"armor": 0.05}},
	"acc_shield": {"slot": "acc", "hero": "rock", "name": "이끼 돌 방패", "desc": "방어력 +6%", "cost": 550, "fx": {"armor": 0.06}},
	"hat_laurel": {"slot": "hat", "hero": "prince", "name": "금빛 월계관", "desc": "경험치 +8%", "cost": 650, "fx": {"xp": 0.08}},
	"shoe_velvet": {"slot": "shoe", "hero": "prince", "name": "벨벳 왕실 신발", "desc": "줍는 거리 +10%, 체력 +8", "cost": 650, "fx": {"magnet": 0.1, "hp_flat": 8.0}},
	"acc_scepter": {"slot": "acc", "hero": "prince", "name": "보석 왕홀", "desc": "공격력 +6%", "cost": 800, "fx": {"dmg": 0.06}},
	"hat_barbell": {"slot": "hat", "hero": "ddonggun", "name": "머리 위 바벨", "desc": "방어력 +5%", "cost": 500, "fx": {"armor": 0.05}},
	"shoe_weight": {"slot": "shoe", "hero": "ddonggun", "name": "발목 모래주머니", "desc": "방어력 +4%, 체력 +6", "cost": 450, "fx": {"armor": 0.04, "hp_flat": 6.0}},
	"acc_dumbbell": {"slot": "acc", "hero": "ddonggun", "name": "쇠 아령", "desc": "공격력 +6%", "cost": 500, "fx": {"dmg": 0.06}},
	"hat_saturn": {"slot": "hat", "hero": "ddongyeon", "name": "토성 고리 왕관", "desc": "크리티컬 +4%", "cost": 500, "fx": {"crit": 0.04}},
	"shoe_jetboot": {"slot": "shoe", "hero": "ddongyeon", "name": "푸른 제트 부츠", "desc": "공격 속도 +4%", "cost": 500, "fx": {"cool": 0.04}},
	"acc_raygun": {"slot": "acc", "hero": "ddongyeon", "name": "별빛 광선총", "desc": "공격력 +5%", "cost": 550, "fx": {"dmg": 0.05}},
	# 2026-12-06 주인님 "옷장 옷도 캐릭 특성에 맞춰서 더": 영웅마다 칸에 하나씩 더 → 9벌
	"hat_graduate": {"slot": "hat", "hero": "kid", "name": "졸업 사각모", "desc": "경험치 +7%", "cost": 400, "fx": {"xp": 0.07}},
	"shoe_growth": {"slot": "shoe", "hero": "kid", "name": "쑥쑥 키높이 신발", "desc": "최대 체력 +10", "cost": 350, "fx": {"hp_flat": 10.0}},
	"acc_backpack": {"slot": "acc", "hero": "kid", "name": "꼬마 책가방", "desc": "줍는 거리 +12%", "cost": 400, "fx": {"magnet": 0.12}},
	"hat_shower": {"slot": "hat", "hero": "runny", "name": "보송 샤워 캡", "desc": "최대 체력 +2%", "cost": 400, "fx": {"hp": 2.0}},
	"shoe_surf": {"slot": "shoe", "hero": "runny", "name": "파도타기 서핑 신발", "desc": "이동 +5%, 공격 속도 +3%", "cost": 500, "fx": {"speed": 0.05, "cool": 0.03}},
	"acc_watergun": {"slot": "acc", "hero": "runny", "name": "콸콸 물총", "desc": "공격력 +5%", "cost": 450, "fx": {"dmg": 0.05}},
	"hat_stinkfly": {"slot": "hat", "hero": "gassy", "name": "고약한 파리 모자", "desc": "크리티컬 +4%", "cost": 450, "fx": {"crit": 0.04}},
	"shoe_bubble": {"slot": "shoe", "hero": "gassy", "name": "뽀글 방귀 버블 신발", "desc": "이동 +4%, 공격 속도 +3%", "cost": 450, "fx": {"speed": 0.04, "cool": 0.03}},
	"acc_trumpet": {"slot": "acc", "hero": "gassy", "name": "뿌우 방귀 나팔", "desc": "공격 속도 +5%", "cost": 500, "fx": {"cool": 0.05}},
	"hat_icecrown": {"slot": "hat", "hero": "icy", "name": "얼음 성 왕관", "desc": "공격력 +5%", "cost": 500, "fx": {"dmg": 0.05}},
	"shoe_iceblock": {"slot": "shoe", "hero": "icy", "name": "꽁꽁 얼음 블록 신발", "desc": "방어력 +5%", "cost": 450, "fx": {"armor": 0.05}},
	"acc_snowglobe": {"slot": "acc", "hero": "icy", "name": "눈보라 스노볼", "desc": "공격 범위 +6%", "cost": 500, "fx": {"area": 0.06}},
	"hat_crystal": {"slot": "hat", "hero": "rock", "name": "반짝 수정 투구", "desc": "크리티컬 +4%", "cost": 550, "fx": {"crit": 0.04}},
	"shoe_moss": {"slot": "shoe", "hero": "rock", "name": "이끼 낀 바위 신발", "desc": "최대 체력 +12", "cost": 500, "fx": {"hp_flat": 12.0}},
	"acc_hammer": {"slot": "acc", "hero": "rock", "name": "묵직 돌 망치", "desc": "공격력 +6%", "cost": 550, "fx": {"dmg": 0.06}},
	"hat_royalcrown": {"slot": "hat", "hero": "prince", "name": "금빛 큰 왕관", "desc": "공격 속도 +4%", "cost": 700, "fx": {"cool": 0.04}},
	"shoe_gemboot": {"slot": "shoe", "hero": "prince", "name": "보석 박힌 장화", "desc": "크리티컬 +4%", "cost": 700, "fx": {"crit": 0.04}},
	"acc_cape": {"slot": "acc", "hero": "prince", "name": "붉은 망토 브로치", "desc": "체력 회복 +0.3/초", "cost": 750, "fx": {"regen": 0.3}},
	"hat_towel": {"slot": "hat", "hero": "ddonggun", "name": "땀 닦는 목수건 두건", "desc": "체력 회복 +0.25/초", "cost": 500, "fx": {"regen": 0.25}},
	"shoe_rope": {"slot": "shoe", "hero": "ddonggun", "name": "줄넘기 운동화", "desc": "이동 +4%, 공격 속도 +3%", "cost": 500, "fx": {"speed": 0.04, "cool": 0.03}},
	"acc_belt": {"slot": "acc", "hero": "ddonggun", "name": "챔피언 벨트", "desc": "최대 체력 +12, 방어력 +3%", "cost": 600, "fx": {"hp_flat": 12.0, "armor": 0.03}},
	"hat_spacehelm": {"slot": "hat", "hero": "ddongyeon", "name": "별빛 우주 헬멧", "desc": "방어력 +5%", "cost": 550, "fx": {"armor": 0.05}},
	"shoe_float": {"slot": "shoe", "hero": "ddongyeon", "name": "둥실 무중력 신발", "desc": "이동 +5%, 줍는 거리 +8%", "cost": 550, "fx": {"speed": 0.05, "magnet": 0.08}},
	"acc_drone": {"slot": "acc", "hero": "ddongyeon", "name": "꼬마 UFO 드론", "desc": "줍는 거리 +12%, 행운 +6%", "cost": 600, "fx": {"magnet": 0.12, "luck": 0.06}},
	# 2026-12-06 주인님 "모자 장갑 신발 갑옷 목걸이": 장갑·갑옷 칸 추가 (영웅마다 2벌씩, 등급은 옷값으로: 일반 350↓ 고급 450↓ 희귀 600↓ 영웅 800↓ 전설 801↑)
	"glove_kid_a": {"slot": "glove", "hero": "kid", "name": "꼬마 털장갑", "desc": "경험치 +6%", "cost": 420, "col": Color(0.9, 0.6, 0.3), "fx": {"xp": 0.06}},
	"glove_kid_b": {"slot": "glove", "hero": "kid", "name": "무지개 장갑", "desc": "공격력 +5%", "cost": 700, "col": Color(0.95, 0.5, 0.8), "fx": {"dmg": 0.05}},
	"armor_kid_a": {"slot": "armor", "hero": "kid", "name": "쑥쑥 새싹 조끼", "desc": "최대 체력 +2%", "cost": 520, "col": Color(0.4, 0.75, 0.35), "fx": {"hp": 2.0}},
	"armor_kid_b": {"slot": "armor", "hero": "kid", "name": "왕똥 황금 갑옷", "desc": "공격력 +6%, 체력 +2%", "cost": 900, "col": Color(1.0, 0.8, 0.25), "fx": {"dmg": 0.06, "hp": 2.0}},
	"glove_runny_a": {"slot": "glove", "hero": "runny", "name": "첨벙 고무장갑", "desc": "이동 속도 +5%", "cost": 420, "col": Color(1.0, 0.85, 0.2), "fx": {"speed": 0.05}},
	"glove_runny_b": {"slot": "glove", "hero": "runny", "name": "폭포 물살 장갑", "desc": "공격 범위 +6%", "cost": 700, "col": Color(0.4, 0.75, 1.0), "fx": {"area": 0.06}},
	"armor_runny_a": {"slot": "armor", "hero": "runny", "name": "물방울 비옷", "desc": "최대 체력 +2%", "cost": 520, "col": Color(0.95, 0.8, 0.2), "fx": {"hp": 2.0}},
	"armor_runny_b": {"slot": "armor", "hero": "runny", "name": "쌩쌩 수영복 갑옷", "desc": "이동 +5%, 공격 속도 +4%", "cost": 900, "col": Color(0.3, 0.7, 0.95), "fx": {"speed": 0.05, "cool": 0.04}},
	"glove_gassy_a": {"slot": "glove", "hero": "gassy", "name": "뿡뿡 고무장갑", "desc": "공격력 +4%", "cost": 420, "col": Color(0.7, 0.85, 0.4), "fx": {"dmg": 0.04}},
	"glove_gassy_b": {"slot": "glove", "hero": "gassy", "name": "방귀 폭탄 장갑", "desc": "공격 범위 +6%", "cost": 700, "col": Color(0.8, 0.9, 0.35), "fx": {"area": 0.06}},
	"armor_gassy_a": {"slot": "armor", "hero": "gassy", "name": "구름 쿠션 조끼", "desc": "방어력 +5%", "cost": 520, "col": Color(0.8, 0.88, 0.6), "fx": {"armor": 0.05}},
	"armor_gassy_b": {"slot": "armor", "hero": "gassy", "name": "방독 방귀 갑옷", "desc": "방어력 +6%, 공격 속도 +4%", "cost": 900, "col": Color(0.45, 0.55, 0.3), "fx": {"armor": 0.06, "cool": 0.04}},
	"glove_icy_a": {"slot": "glove", "hero": "icy", "name": "꽁꽁 벙어리장갑", "desc": "방어력 +4%", "cost": 420, "col": Color(0.95, 0.4, 0.5), "fx": {"armor": 0.04}},
	"glove_icy_b": {"slot": "glove", "hero": "icy", "name": "눈꽃 수정 장갑", "desc": "크리티컬 +5%", "cost": 700, "col": Color(0.7, 0.9, 1.0), "fx": {"crit": 0.05}},
	"armor_icy_a": {"slot": "armor", "hero": "icy", "name": "얼음 비늘 조끼", "desc": "최대 체력 +2%", "cost": 520, "col": Color(0.65, 0.88, 1.0), "fx": {"hp": 2.0}},
	"armor_icy_b": {"slot": "armor", "hero": "icy", "name": "빙하 수정 갑옷", "desc": "방어력 +6%, 크리티컬 +4%", "cost": 900, "col": Color(0.5, 0.8, 1.0), "fx": {"armor": 0.06, "crit": 0.04}},
	"glove_rock_a": {"slot": "glove", "hero": "rock", "name": "자갈 장갑", "desc": "공격력 +5%", "cost": 420, "col": Color(0.55, 0.5, 0.45), "fx": {"dmg": 0.05}},
	"glove_rock_b": {"slot": "glove", "hero": "rock", "name": "묵직 바위 주먹", "desc": "공격력 +7%", "cost": 700, "col": Color(0.45, 0.4, 0.38), "fx": {"dmg": 0.07}},
	"armor_rock_a": {"slot": "armor", "hero": "rock", "name": "돌 조각 흉갑", "desc": "방어력 +6%", "cost": 520, "col": Color(0.5, 0.48, 0.5), "fx": {"armor": 0.06}},
	"armor_rock_b": {"slot": "armor", "hero": "rock", "name": "화강암 대갑옷", "desc": "방어력 +8%, 체력 +3%", "cost": 900, "col": Color(0.38, 0.38, 0.42), "fx": {"armor": 0.08, "hp": 3.0}},
	"glove_prince_a": {"slot": "glove", "hero": "prince", "name": "금실 하얀 장갑", "desc": "크리티컬 +4%", "cost": 420, "col": Color(1.0, 1.0, 0.95), "fx": {"crit": 0.04}},
	"glove_prince_b": {"slot": "glove", "hero": "prince", "name": "보석 왕실 장갑", "desc": "공격력 +6%", "cost": 700, "col": Color(0.9, 0.2, 0.3), "fx": {"dmg": 0.06}},
	"armor_prince_a": {"slot": "armor", "hero": "prince", "name": "붉은 왕실 조끼", "desc": "최대 체력 +3%", "cost": 520, "col": Color(0.85, 0.15, 0.25), "fx": {"hp": 3.0}},
	"armor_prince_b": {"slot": "armor", "hero": "prince", "name": "황금 왕의 갑옷", "desc": "공격력 +7%, 방어력 +6%", "cost": 900, "col": Color(1.0, 0.82, 0.2), "fx": {"dmg": 0.07, "armor": 0.06}},
	"glove_ddonggun_a": {"slot": "glove", "hero": "ddonggun", "name": "근육 보호 장갑", "desc": "공격력 +5%", "cost": 420, "col": Color(0.15, 0.15, 0.18), "fx": {"dmg": 0.05}},
	"glove_ddonggun_b": {"slot": "glove", "hero": "ddonggun", "name": "챔피언 복싱 글러브", "desc": "공격력 +7%", "cost": 700, "col": Color(0.9, 0.15, 0.15), "fx": {"dmg": 0.07}},
	"armor_ddonggun_a": {"slot": "armor", "hero": "ddonggun", "name": "땀복 조끼", "desc": "체력 회복 +0.25/초", "cost": 520, "col": Color(0.5, 0.5, 0.55), "fx": {"regen": 0.25}},
	"armor_ddonggun_b": {"slot": "armor", "hero": "ddonggun", "name": "철벽 근육 갑옷", "desc": "방어력 +7%, 체력 +3%", "cost": 900, "col": Color(0.6, 0.62, 0.7), "fx": {"armor": 0.07, "hp": 3.0}},
	"glove_ddongyeon_a": {"slot": "glove", "hero": "ddongyeon", "name": "은하 광택 장갑", "desc": "행운 +10%", "cost": 420, "col": Color(0.7, 0.55, 1.0), "fx": {"luck": 0.10}},
	"glove_ddongyeon_b": {"slot": "glove", "hero": "ddongyeon", "name": "별빛 파워 글러브", "desc": "공격 범위 +7%", "cost": 700, "col": Color(0.4, 0.95, 0.9), "fx": {"area": 0.07}},
	# 어려움 전용 옷 (2026-12-06 주인님 "옷장옷 어려움난이도에서 구하는 것들도 넣어줘") [제안]: 영웅당 5벌(칸마다 1벌), 어려움에서만 보스가 줘요. 모자·장갑·신발=영웅급, 갑옷·목걸이=전설급
	# 2026-12-13 수집: 무대 전용 옷 [제안] — 그 무대 마지막 보스가 가끔 떨어뜨려요 (영웅당 10벌, 칸마다 2벌, 모양은 hero_models _theme_gear)
	"hat_t1_kid": {"slot": "hat", "hero": "kid", "tstage": 1, "theme": "moss", "name": "이끼 쪼꼬미 모자", "desc": "최대 체력 +2%", "cost": 700, "col": Color(0.45, 0.75, 0.3), "fx": {"hp": 2.0}},
	"hat_t2_kid": {"slot": "hat", "hero": "kid", "tstage": 2, "theme": "ice", "name": "눈꽃 쪼꼬미 모자", "desc": "공격 범위 +6%", "cost": 800, "col": Color(0.7, 0.9, 1.0), "fx": {"area": 0.06}},
	"glove_t3_kid": {"slot": "glove", "hero": "kid", "tstage": 3, "theme": "ember", "name": "불똥 쪼꼬미 장갑", "desc": "공격력 +5%", "cost": 700, "col": Color(1.0, 0.6, 0.2), "fx": {"dmg": 0.05}},
	"glove_t4_kid": {"slot": "glove", "hero": "kid", "tstage": 4, "theme": "thorn", "name": "가시 쪼꼬미 장갑", "desc": "공격력 +5%, 크리티컬 +2%", "cost": 800, "col": Color(0.6, 0.3, 0.85), "fx": {"dmg": 0.05, "crit": 0.02}},
	"shoe_t5_kid": {"slot": "shoe", "hero": "kid", "tstage": 5, "theme": "nest", "name": "둥지 쪼꼬미 신발", "desc": "이동 속도 +5%", "cost": 700, "col": Color(0.7, 0.5, 0.3), "fx": {"speed": 0.05}},
	"shoe_t7_kid": {"slot": "shoe", "hero": "kid", "tstage": 7, "theme": "cloud", "name": "구름 쪼꼬미 신발", "desc": "이동 속도 +4%, 줍는 거리 +10%", "cost": 800, "col": Color(0.9, 0.95, 1.0), "fx": {"speed": 0.04, "magnet": 0.1}},
	"armor_t6_kid": {"slot": "armor", "hero": "kid", "tstage": 6, "theme": "gold", "name": "황금 쪼꼬미 갑옷", "desc": "방어력 +7%, 최대 체력 +2%", "cost": 900, "col": Color(1.0, 0.82, 0.3), "fx": {"armor": 0.07, "hp": 2.0}},
	"armor_t8_kid": {"slot": "armor", "hero": "kid", "tstage": 8, "theme": "star", "name": "별빛 쪼꼬미 갑옷", "desc": "방어력 +6%, 최대 체력 +3%", "cost": 1000, "col": Color(0.45, 0.4, 0.9), "fx": {"armor": 0.06, "hp": 3.0}},
	"acc_t0_kid": {"slot": "acc", "hero": "kid", "tstage": 0, "theme": "gate", "name": "성문 쪼꼬미 목걸이", "desc": "체력 회복 +0.25/초", "cost": 700, "col": Color(0.8, 0.8, 0.85), "fx": {"regen": 0.25}},
	"acc_t9_kid": {"slot": "acc", "hero": "kid", "tstage": 9, "theme": "shadow", "name": "그림자 쪼꼬미 목걸이", "desc": "체력 회복 +0.30/초", "cost": 1000, "col": Color(0.35, 0.25, 0.5), "fx": {"regen": 0.3}},
	"hat_t1_runny": {"slot": "hat", "hero": "runny", "tstage": 1, "theme": "moss", "name": "이끼 쌩쌩이 모자", "desc": "경험치 +7%", "cost": 700, "col": Color(0.45, 0.75, 0.3), "fx": {"xp": 0.07}},
	"hat_t2_runny": {"slot": "hat", "hero": "runny", "tstage": 2, "theme": "ice", "name": "눈꽃 쌩쌩이 모자", "desc": "행운 +12%", "cost": 800, "col": Color(0.7, 0.9, 1.0), "fx": {"luck": 0.12}},
	"glove_t3_runny": {"slot": "glove", "hero": "runny", "tstage": 3, "theme": "ember", "name": "불똥 쌩쌩이 장갑", "desc": "공격력 +4%, 크리티컬 +2%", "cost": 700, "col": Color(1.0, 0.6, 0.2), "fx": {"dmg": 0.04, "crit": 0.02}},
	"glove_t4_runny": {"slot": "glove", "hero": "runny", "tstage": 4, "theme": "thorn", "name": "가시 쌩쌩이 장갑", "desc": "공격력 +6%", "cost": 800, "col": Color(0.6, 0.3, 0.85), "fx": {"dmg": 0.06}},
	"shoe_t5_runny": {"slot": "shoe", "hero": "runny", "tstage": 5, "theme": "nest", "name": "둥지 쌩쌩이 신발", "desc": "최대 체력 +12", "cost": 700, "col": Color(0.7, 0.5, 0.3), "fx": {"hp_flat": 12.0}},
	"shoe_t7_runny": {"slot": "shoe", "hero": "runny", "tstage": 7, "theme": "cloud", "name": "구름 쌩쌩이 신발", "desc": "이동 속도 +6%", "cost": 800, "col": Color(0.9, 0.95, 1.0), "fx": {"speed": 0.06}},
	"armor_t6_runny": {"slot": "armor", "hero": "runny", "tstage": 6, "theme": "gold", "name": "황금 쌩쌩이 갑옷", "desc": "방어력 +6%, 최대 체력 +3%", "cost": 900, "col": Color(1.0, 0.82, 0.3), "fx": {"armor": 0.06, "hp": 3.0}},
	"armor_t8_runny": {"slot": "armor", "hero": "runny", "tstage": 8, "theme": "star", "name": "별빛 쌩쌩이 갑옷", "desc": "방어력 +7%, 최대 체력 +2%", "cost": 1000, "col": Color(0.45, 0.4, 0.9), "fx": {"armor": 0.07, "hp": 2.0}},
	"acc_t0_runny": {"slot": "acc", "hero": "runny", "tstage": 0, "theme": "gate", "name": "성문 쌩쌩이 목걸이", "desc": "행운 +10%", "cost": 700, "col": Color(0.8, 0.8, 0.85), "fx": {"luck": 0.1}},
	"acc_t9_runny": {"slot": "acc", "hero": "runny", "tstage": 9, "theme": "shadow", "name": "그림자 쌩쌩이 목걸이", "desc": "행운 +14%", "cost": 1000, "col": Color(0.35, 0.25, 0.5), "fx": {"luck": 0.14}},
	"hat_t1_gassy": {"slot": "hat", "hero": "gassy", "tstage": 1, "theme": "moss", "name": "이끼 뿌웅이 모자", "desc": "공격 범위 +5%", "cost": 700, "col": Color(0.45, 0.75, 0.3), "fx": {"area": 0.05}},
	"hat_t2_gassy": {"slot": "hat", "hero": "gassy", "tstage": 2, "theme": "ice", "name": "눈꽃 뿌웅이 모자", "desc": "크리티컬 +5%", "cost": 800, "col": Color(0.7, 0.9, 1.0), "fx": {"crit": 0.05}},
	"glove_t3_gassy": {"slot": "glove", "hero": "gassy", "tstage": 3, "theme": "ember", "name": "불똥 뿌웅이 장갑", "desc": "공격력 +5%", "cost": 700, "col": Color(1.0, 0.6, 0.2), "fx": {"dmg": 0.05}},
	"glove_t4_gassy": {"slot": "glove", "hero": "gassy", "tstage": 4, "theme": "thorn", "name": "가시 뿌웅이 장갑", "desc": "공격력 +5%, 크리티컬 +2%", "cost": 800, "col": Color(0.6, 0.3, 0.85), "fx": {"dmg": 0.05, "crit": 0.02}},
	"shoe_t5_gassy": {"slot": "shoe", "hero": "gassy", "tstage": 5, "theme": "nest", "name": "둥지 뿌웅이 신발", "desc": "이동 속도 +5%", "cost": 700, "col": Color(0.7, 0.5, 0.3), "fx": {"speed": 0.05}},
	"shoe_t7_gassy": {"slot": "shoe", "hero": "gassy", "tstage": 7, "theme": "cloud", "name": "구름 뿌웅이 신발", "desc": "이동 속도 +5%, 공격 속도 +3%", "cost": 800, "col": Color(0.9, 0.95, 1.0), "fx": {"speed": 0.05, "cool": 0.03}},
	"armor_t6_gassy": {"slot": "armor", "hero": "gassy", "tstage": 6, "theme": "gold", "name": "황금 뿌웅이 갑옷", "desc": "방어력 +7%, 최대 체력 +2%", "cost": 900, "col": Color(1.0, 0.82, 0.3), "fx": {"armor": 0.07, "hp": 2.0}},
	"armor_t8_gassy": {"slot": "armor", "hero": "gassy", "tstage": 8, "theme": "star", "name": "별빛 뿌웅이 갑옷", "desc": "방어력 +6%, 최대 체력 +3%", "cost": 1000, "col": Color(0.45, 0.4, 0.9), "fx": {"armor": 0.06, "hp": 3.0}},
	"acc_t0_gassy": {"slot": "acc", "hero": "gassy", "tstage": 0, "theme": "gate", "name": "성문 뿌웅이 목걸이", "desc": "체력 회복 +0.25/초", "cost": 700, "col": Color(0.8, 0.8, 0.85), "fx": {"regen": 0.25}},
	"acc_t9_gassy": {"slot": "acc", "hero": "gassy", "tstage": 9, "theme": "shadow", "name": "그림자 뿌웅이 목걸이", "desc": "크리티컬 +5%", "cost": 1000, "col": Color(0.35, 0.25, 0.5), "fx": {"crit": 0.05}},
	"hat_t1_icy": {"slot": "hat", "hero": "icy", "tstage": 1, "theme": "moss", "name": "이끼 꽁꽁이 모자", "desc": "최대 체력 +2%", "cost": 700, "col": Color(0.45, 0.75, 0.3), "fx": {"hp": 2.0}},
	"hat_t2_icy": {"slot": "hat", "hero": "icy", "tstage": 2, "theme": "ice", "name": "눈꽃 꽁꽁이 모자", "desc": "공격 범위 +6%", "cost": 800, "col": Color(0.7, 0.9, 1.0), "fx": {"area": 0.06}},
	"glove_t3_icy": {"slot": "glove", "hero": "icy", "tstage": 3, "theme": "ember", "name": "불똥 꽁꽁이 장갑", "desc": "공격력 +4%, 크리티컬 +2%", "cost": 700, "col": Color(1.0, 0.6, 0.2), "fx": {"dmg": 0.04, "crit": 0.02}},
	"glove_t4_icy": {"slot": "glove", "hero": "icy", "tstage": 4, "theme": "thorn", "name": "가시 꽁꽁이 장갑", "desc": "공격력 +6%", "cost": 800, "col": Color(0.6, 0.3, 0.85), "fx": {"dmg": 0.06}},
	"shoe_t5_icy": {"slot": "shoe", "hero": "icy", "tstage": 5, "theme": "nest", "name": "둥지 꽁꽁이 신발", "desc": "최대 체력 +12", "cost": 700, "col": Color(0.7, 0.5, 0.3), "fx": {"hp_flat": 12.0}},
	"shoe_t7_icy": {"slot": "shoe", "hero": "icy", "tstage": 7, "theme": "cloud", "name": "구름 꽁꽁이 신발", "desc": "이동 속도 +4%, 줍는 거리 +10%", "cost": 800, "col": Color(0.9, 0.95, 1.0), "fx": {"speed": 0.04, "magnet": 0.1}},
	"armor_t6_icy": {"slot": "armor", "hero": "icy", "tstage": 6, "theme": "gold", "name": "황금 꽁꽁이 갑옷", "desc": "방어력 +6%, 최대 체력 +3%", "cost": 900, "col": Color(1.0, 0.82, 0.3), "fx": {"armor": 0.06, "hp": 3.0}},
	"armor_t8_icy": {"slot": "armor", "hero": "icy", "tstage": 8, "theme": "star", "name": "별빛 꽁꽁이 갑옷", "desc": "방어력 +7%, 최대 체력 +2%", "cost": 1000, "col": Color(0.45, 0.4, 0.9), "fx": {"armor": 0.07, "hp": 2.0}},
	"acc_t0_icy": {"slot": "acc", "hero": "icy", "tstage": 0, "theme": "gate", "name": "성문 꽁꽁이 목걸이", "desc": "행운 +10%", "cost": 700, "col": Color(0.8, 0.8, 0.85), "fx": {"luck": 0.1}},
	"acc_t9_icy": {"slot": "acc", "hero": "icy", "tstage": 9, "theme": "shadow", "name": "그림자 꽁꽁이 목걸이", "desc": "공격력 +6%", "cost": 1000, "col": Color(0.35, 0.25, 0.5), "fx": {"dmg": 0.06}},
	"hat_t1_rock": {"slot": "hat", "hero": "rock", "tstage": 1, "theme": "moss", "name": "이끼 우직돌 모자", "desc": "경험치 +7%", "cost": 700, "col": Color(0.45, 0.75, 0.3), "fx": {"xp": 0.07}},
	"hat_t2_rock": {"slot": "hat", "hero": "rock", "tstage": 2, "theme": "ice", "name": "눈꽃 우직돌 모자", "desc": "행운 +12%", "cost": 800, "col": Color(0.7, 0.9, 1.0), "fx": {"luck": 0.12}},
	"glove_t3_rock": {"slot": "glove", "hero": "rock", "tstage": 3, "theme": "ember", "name": "불똥 우직돌 장갑", "desc": "공격력 +5%", "cost": 700, "col": Color(1.0, 0.6, 0.2), "fx": {"dmg": 0.05}},
	"glove_t4_rock": {"slot": "glove", "hero": "rock", "tstage": 4, "theme": "thorn", "name": "가시 우직돌 장갑", "desc": "공격력 +5%, 크리티컬 +2%", "cost": 800, "col": Color(0.6, 0.3, 0.85), "fx": {"dmg": 0.05, "crit": 0.02}},
	"shoe_t5_rock": {"slot": "shoe", "hero": "rock", "tstage": 5, "theme": "nest", "name": "둥지 우직돌 신발", "desc": "이동 속도 +5%", "cost": 700, "col": Color(0.7, 0.5, 0.3), "fx": {"speed": 0.05}},
	"shoe_t7_rock": {"slot": "shoe", "hero": "rock", "tstage": 7, "theme": "cloud", "name": "구름 우직돌 신발", "desc": "이동 속도 +6%", "cost": 800, "col": Color(0.9, 0.95, 1.0), "fx": {"speed": 0.06}},
	"armor_t6_rock": {"slot": "armor", "hero": "rock", "tstage": 6, "theme": "gold", "name": "황금 우직돌 갑옷", "desc": "방어력 +7%, 최대 체력 +2%", "cost": 900, "col": Color(1.0, 0.82, 0.3), "fx": {"armor": 0.07, "hp": 2.0}},
	"armor_t8_rock": {"slot": "armor", "hero": "rock", "tstage": 8, "theme": "star", "name": "별빛 우직돌 갑옷", "desc": "방어력 +6%, 최대 체력 +3%", "cost": 1000, "col": Color(0.45, 0.4, 0.9), "fx": {"armor": 0.06, "hp": 3.0}},
	"acc_t0_rock": {"slot": "acc", "hero": "rock", "tstage": 0, "theme": "gate", "name": "성문 우직돌 목걸이", "desc": "체력 회복 +0.25/초", "cost": 700, "col": Color(0.8, 0.8, 0.85), "fx": {"regen": 0.25}},
	"acc_t9_rock": {"slot": "acc", "hero": "rock", "tstage": 9, "theme": "shadow", "name": "그림자 우직돌 목걸이", "desc": "체력 회복 +0.30/초", "cost": 1000, "col": Color(0.35, 0.25, 0.5), "fx": {"regen": 0.3}},
	"hat_t1_prince": {"slot": "hat", "hero": "prince", "tstage": 1, "theme": "moss", "name": "이끼 금똥왕 모자", "desc": "공격 범위 +5%", "cost": 700, "col": Color(0.45, 0.75, 0.3), "fx": {"area": 0.05}},
	"hat_t2_prince": {"slot": "hat", "hero": "prince", "tstage": 2, "theme": "ice", "name": "눈꽃 금똥왕 모자", "desc": "크리티컬 +5%", "cost": 800, "col": Color(0.7, 0.9, 1.0), "fx": {"crit": 0.05}},
	"glove_t3_prince": {"slot": "glove", "hero": "prince", "tstage": 3, "theme": "ember", "name": "불똥 금똥왕 장갑", "desc": "공격력 +4%, 크리티컬 +2%", "cost": 700, "col": Color(1.0, 0.6, 0.2), "fx": {"dmg": 0.04, "crit": 0.02}},
	"glove_t4_prince": {"slot": "glove", "hero": "prince", "tstage": 4, "theme": "thorn", "name": "가시 금똥왕 장갑", "desc": "공격력 +6%", "cost": 800, "col": Color(0.6, 0.3, 0.85), "fx": {"dmg": 0.06}},
	"shoe_t5_prince": {"slot": "shoe", "hero": "prince", "tstage": 5, "theme": "nest", "name": "둥지 금똥왕 신발", "desc": "최대 체력 +12", "cost": 700, "col": Color(0.7, 0.5, 0.3), "fx": {"hp_flat": 12.0}},
	"shoe_t7_prince": {"slot": "shoe", "hero": "prince", "tstage": 7, "theme": "cloud", "name": "구름 금똥왕 신발", "desc": "이동 속도 +5%, 공격 속도 +3%", "cost": 800, "col": Color(0.9, 0.95, 1.0), "fx": {"speed": 0.05, "cool": 0.03}},
	"armor_t6_prince": {"slot": "armor", "hero": "prince", "tstage": 6, "theme": "gold", "name": "황금 금똥왕 갑옷", "desc": "방어력 +6%, 최대 체력 +3%", "cost": 900, "col": Color(1.0, 0.82, 0.3), "fx": {"armor": 0.06, "hp": 3.0}},
	"armor_t8_prince": {"slot": "armor", "hero": "prince", "tstage": 8, "theme": "star", "name": "별빛 금똥왕 갑옷", "desc": "방어력 +7%, 최대 체력 +2%", "cost": 1000, "col": Color(0.45, 0.4, 0.9), "fx": {"armor": 0.07, "hp": 2.0}},
	"acc_t0_prince": {"slot": "acc", "hero": "prince", "tstage": 0, "theme": "gate", "name": "성문 금똥왕 목걸이", "desc": "행운 +10%", "cost": 700, "col": Color(0.8, 0.8, 0.85), "fx": {"luck": 0.1}},
	"acc_t9_prince": {"slot": "acc", "hero": "prince", "tstage": 9, "theme": "shadow", "name": "그림자 금똥왕 목걸이", "desc": "행운 +14%", "cost": 1000, "col": Color(0.35, 0.25, 0.5), "fx": {"luck": 0.14}},
	"hat_t1_ddonggun": {"slot": "hat", "hero": "ddonggun", "tstage": 1, "theme": "moss", "name": "이끼 똥건 모자", "desc": "최대 체력 +2%", "cost": 700, "col": Color(0.45, 0.75, 0.3), "fx": {"hp": 2.0}},
	"hat_t2_ddonggun": {"slot": "hat", "hero": "ddonggun", "tstage": 2, "theme": "ice", "name": "눈꽃 똥건 모자", "desc": "공격 범위 +6%", "cost": 800, "col": Color(0.7, 0.9, 1.0), "fx": {"area": 0.06}},
	"glove_t3_ddonggun": {"slot": "glove", "hero": "ddonggun", "tstage": 3, "theme": "ember", "name": "불똥 똥건 장갑", "desc": "공격력 +5%", "cost": 700, "col": Color(1.0, 0.6, 0.2), "fx": {"dmg": 0.05}},
	"glove_t4_ddonggun": {"slot": "glove", "hero": "ddonggun", "tstage": 4, "theme": "thorn", "name": "가시 똥건 장갑", "desc": "공격력 +5%, 크리티컬 +2%", "cost": 800, "col": Color(0.6, 0.3, 0.85), "fx": {"dmg": 0.05, "crit": 0.02}},
	"shoe_t5_ddonggun": {"slot": "shoe", "hero": "ddonggun", "tstage": 5, "theme": "nest", "name": "둥지 똥건 신발", "desc": "이동 속도 +5%", "cost": 700, "col": Color(0.7, 0.5, 0.3), "fx": {"speed": 0.05}},
	"shoe_t7_ddonggun": {"slot": "shoe", "hero": "ddonggun", "tstage": 7, "theme": "cloud", "name": "구름 똥건 신발", "desc": "이동 속도 +4%, 줍는 거리 +10%", "cost": 800, "col": Color(0.9, 0.95, 1.0), "fx": {"speed": 0.04, "magnet": 0.1}},
	"armor_t6_ddonggun": {"slot": "armor", "hero": "ddonggun", "tstage": 6, "theme": "gold", "name": "황금 똥건 갑옷", "desc": "방어력 +7%, 최대 체력 +2%", "cost": 900, "col": Color(1.0, 0.82, 0.3), "fx": {"armor": 0.07, "hp": 2.0}},
	"armor_t8_ddonggun": {"slot": "armor", "hero": "ddonggun", "tstage": 8, "theme": "star", "name": "별빛 똥건 갑옷", "desc": "방어력 +6%, 최대 체력 +3%", "cost": 1000, "col": Color(0.45, 0.4, 0.9), "fx": {"armor": 0.06, "hp": 3.0}},
	"acc_t0_ddonggun": {"slot": "acc", "hero": "ddonggun", "tstage": 0, "theme": "gate", "name": "성문 똥건 목걸이", "desc": "체력 회복 +0.25/초", "cost": 700, "col": Color(0.8, 0.8, 0.85), "fx": {"regen": 0.25}},
	"acc_t9_ddonggun": {"slot": "acc", "hero": "ddonggun", "tstage": 9, "theme": "shadow", "name": "그림자 똥건 목걸이", "desc": "크리티컬 +5%", "cost": 1000, "col": Color(0.35, 0.25, 0.5), "fx": {"crit": 0.05}},
	"hat_t1_ddongyeon": {"slot": "hat", "hero": "ddongyeon", "tstage": 1, "theme": "moss", "name": "이끼 똥연 모자", "desc": "경험치 +7%", "cost": 700, "col": Color(0.45, 0.75, 0.3), "fx": {"xp": 0.07}},
	"hat_t2_ddongyeon": {"slot": "hat", "hero": "ddongyeon", "tstage": 2, "theme": "ice", "name": "눈꽃 똥연 모자", "desc": "행운 +12%", "cost": 800, "col": Color(0.7, 0.9, 1.0), "fx": {"luck": 0.12}},
	"glove_t3_ddongyeon": {"slot": "glove", "hero": "ddongyeon", "tstage": 3, "theme": "ember", "name": "불똥 똥연 장갑", "desc": "공격력 +4%, 크리티컬 +2%", "cost": 700, "col": Color(1.0, 0.6, 0.2), "fx": {"dmg": 0.04, "crit": 0.02}},
	"glove_t4_ddongyeon": {"slot": "glove", "hero": "ddongyeon", "tstage": 4, "theme": "thorn", "name": "가시 똥연 장갑", "desc": "공격력 +6%", "cost": 800, "col": Color(0.6, 0.3, 0.85), "fx": {"dmg": 0.06}},
	"shoe_t5_ddongyeon": {"slot": "shoe", "hero": "ddongyeon", "tstage": 5, "theme": "nest", "name": "둥지 똥연 신발", "desc": "최대 체력 +12", "cost": 700, "col": Color(0.7, 0.5, 0.3), "fx": {"hp_flat": 12.0}},
	"shoe_t7_ddongyeon": {"slot": "shoe", "hero": "ddongyeon", "tstage": 7, "theme": "cloud", "name": "구름 똥연 신발", "desc": "이동 속도 +6%", "cost": 800, "col": Color(0.9, 0.95, 1.0), "fx": {"speed": 0.06}},
	"armor_t6_ddongyeon": {"slot": "armor", "hero": "ddongyeon", "tstage": 6, "theme": "gold", "name": "황금 똥연 갑옷", "desc": "방어력 +6%, 최대 체력 +3%", "cost": 900, "col": Color(1.0, 0.82, 0.3), "fx": {"armor": 0.06, "hp": 3.0}},
	"armor_t8_ddongyeon": {"slot": "armor", "hero": "ddongyeon", "tstage": 8, "theme": "star", "name": "별빛 똥연 갑옷", "desc": "방어력 +7%, 최대 체력 +2%", "cost": 1000, "col": Color(0.45, 0.4, 0.9), "fx": {"armor": 0.07, "hp": 2.0}},
	"acc_t0_ddongyeon": {"slot": "acc", "hero": "ddongyeon", "tstage": 0, "theme": "gate", "name": "성문 똥연 목걸이", "desc": "행운 +10%", "cost": 700, "col": Color(0.8, 0.8, 0.85), "fx": {"luck": 0.1}},
	"acc_t9_ddongyeon": {"slot": "acc", "hero": "ddongyeon", "tstage": 9, "theme": "shadow", "name": "그림자 똥연 목걸이", "desc": "공격력 +6%", "cost": 1000, "col": Color(0.35, 0.25, 0.5), "fx": {"dmg": 0.06}},
	"hat_h_kid": {"slot": "hat", "hero": "kid", "hard": true, "name": "불꽃 새싹 모자", "desc": "경험치 +8%", "cost": 750, "col": Color(1, 0.45, 0.15), "fx": {"xp": 0.08}},
	"glove_h_kid": {"slot": "glove", "hero": "kid", "hard": true, "name": "용암 털장갑", "desc": "공격력 +6%", "cost": 750, "col": Color(1, 0.45, 0.15), "fx": {"dmg": 0.06}},
	"shoe_h_kid": {"slot": "shoe", "hero": "kid", "hard": true, "name": "불똥 장화", "desc": "이동 +6%, 체력 +8", "cost": 750, "col": Color(1, 0.45, 0.15), "fx": {"speed": 0.06, "hp_flat": 8.0}},
	"armor_h_kid": {"slot": "armor", "hero": "kid", "hard": true, "name": "화염 새싹 조끼", "desc": "공격력 +8%, 체력 +3%", "cost": 1000, "col": Color(1, 0.45, 0.15), "fx": {"dmg": 0.08, "hp": 3.0}},
	"acc_h_kid": {"slot": "acc", "hero": "kid", "hard": true, "name": "불씨 사탕 목걸이", "desc": "체력 회복 +0.35/초", "cost": 1000, "col": Color(1, 0.45, 0.15), "fx": {"regen": 0.35}},
	"hat_h_runny": {"slot": "hat", "hero": "runny", "hard": true, "name": "용암 양동이", "desc": "공격 범위 +7%", "cost": 750, "col": Color(0.9, 0.25, 0.15), "fx": {"area": 0.07}},
	"glove_h_runny": {"slot": "glove", "hero": "runny", "hard": true, "name": "마그마 고무장갑", "desc": "이동 속도 +6%", "cost": 750, "col": Color(0.9, 0.25, 0.15), "fx": {"speed": 0.06}},
	"shoe_h_runny": {"slot": "shoe", "hero": "runny", "hard": true, "name": "불꽃 오리발", "desc": "이동 속도 +8%", "cost": 750, "col": Color(0.9, 0.25, 0.15), "fx": {"speed": 0.08}},
	"armor_h_runny": {"slot": "armor", "hero": "runny", "hard": true, "name": "붉은 물살 비옷", "desc": "체력 +3%, 공격 속도 +5%", "cost": 1000, "col": Color(0.9, 0.25, 0.15), "fx": {"hp": 3.0, "cool": 0.05}},
	"acc_h_runny": {"slot": "acc", "hero": "runny", "hard": true, "name": "끓는 휴지 목걸이", "desc": "행운 +15%", "cost": 1000, "col": Color(0.9, 0.25, 0.15), "fx": {"luck": 0.15}},
	"hat_h_gassy": {"slot": "hat", "hero": "gassy", "hard": true, "name": "지옥 방독면", "desc": "방어력 +7%, 체력 +1%", "cost": 750, "col": Color(0.85, 0.3, 0.1), "fx": {"armor": 0.07, "hp": 1.0}},
	"glove_h_gassy": {"slot": "glove", "hero": "gassy", "hard": true, "name": "불방귀 폭탄 장갑", "desc": "공격력 +6%", "cost": 750, "col": Color(0.85, 0.3, 0.1), "fx": {"dmg": 0.06}},
	"shoe_h_gassy": {"slot": "shoe", "hero": "gassy", "hard": true, "name": "폭죽 고무신", "desc": "공격 속도 +6%", "cost": 750, "col": Color(0.85, 0.3, 0.1), "fx": {"cool": 0.06}},
	"armor_h_gassy": {"slot": "armor", "hero": "gassy", "hard": true, "name": "화염 쿠션 갑옷", "desc": "방어력 +8%, 공격 속도 +5%", "cost": 1000, "col": Color(0.85, 0.3, 0.1), "fx": {"armor": 0.08, "cool": 0.05}},
	"acc_h_gassy": {"slot": "acc", "hero": "gassy", "hard": true, "name": "불꽃 풍선 목걸이", "desc": "공격 범위 +8%", "cost": 1000, "col": Color(0.85, 0.3, 0.1), "fx": {"area": 0.08}},
	"hat_h_icy": {"slot": "hat", "hero": "icy", "hard": true, "name": "불타는 얼음 왕관", "desc": "크리티컬 +6%", "cost": 750, "col": Color(0.9, 0.3, 0.35), "fx": {"crit": 0.06}},
	"glove_h_icy": {"slot": "glove", "hero": "icy", "hard": true, "name": "녹는 불꽃 장갑", "desc": "방어력 +6%", "cost": 750, "col": Color(0.9, 0.3, 0.35), "fx": {"armor": 0.06}},
	"shoe_h_icy": {"slot": "shoe", "hero": "icy", "hard": true, "name": "불꽃 스케이트", "desc": "이동 속도 +8%", "cost": 750, "col": Color(0.9, 0.3, 0.35), "fx": {"speed": 0.08}},
	"armor_h_icy": {"slot": "armor", "hero": "icy", "hard": true, "name": "용암 빙하 갑옷", "desc": "방어력 +8%, 크리티컬 +5%", "cost": 1000, "col": Color(0.9, 0.3, 0.35), "fx": {"armor": 0.08, "crit": 0.05}},
	"acc_h_icy": {"slot": "acc", "hero": "icy", "hard": true, "name": "붉은 고드름 목걸이", "desc": "공격력 +7%", "cost": 1000, "col": Color(0.9, 0.3, 0.35), "fx": {"dmg": 0.07}},
	"hat_h_rock": {"slot": "hat", "hero": "rock", "hard": true, "name": "용암 광부 헬멧", "desc": "방어력 +8%", "cost": 750, "col": Color(0.8, 0.25, 0.1), "fx": {"armor": 0.08}},
	"glove_h_rock": {"slot": "glove", "hero": "rock", "hard": true, "name": "불주먹 바위장갑", "desc": "공격력 +8%", "cost": 750, "col": Color(0.8, 0.25, 0.1), "fx": {"dmg": 0.08}},
	"shoe_h_rock": {"slot": "shoe", "hero": "rock", "hard": true, "name": "활화산 쇠장화", "desc": "체력 +16", "cost": 750, "col": Color(0.8, 0.25, 0.1), "fx": {"hp_flat": 16.0}},
	"armor_h_rock": {"slot": "armor", "hero": "rock", "hard": true, "name": "마그마 대갑옷", "desc": "방어력 +9%, 체력 +3%", "cost": 1000, "col": Color(0.8, 0.25, 0.1), "fx": {"armor": 0.09, "hp": 3.0}},
	"acc_h_rock": {"slot": "acc", "hero": "rock", "hard": true, "name": "불꽃 곡괭이 목걸이", "desc": "공격력 +8%", "cost": 1000, "col": Color(0.8, 0.25, 0.1), "fx": {"dmg": 0.08}},
	"hat_h_prince": {"slot": "hat", "hero": "prince", "hard": true, "name": "불꽃 왕관", "desc": "공격력 +7%", "cost": 750, "col": Color(0.7, 0.08, 0.12), "fx": {"dmg": 0.07}},
	"glove_h_prince": {"slot": "glove", "hero": "prince", "hard": true, "name": "검붉은 왕실 장갑", "desc": "크리티컬 +6%", "cost": 750, "col": Color(0.7, 0.08, 0.12), "fx": {"crit": 0.06}},
	"shoe_h_prince": {"slot": "shoe", "hero": "prince", "hard": true, "name": "지옥 금장화", "desc": "이동 +5%, 공격 속도 +4%", "cost": 750, "col": Color(0.7, 0.08, 0.12), "fx": {"speed": 0.05, "cool": 0.04}},
	"armor_h_prince": {"slot": "armor", "hero": "prince", "hard": true, "name": "마왕 왕의 갑옷", "desc": "공격력 +8%, 방어력 +7%", "cost": 1000, "col": Color(0.7, 0.08, 0.12), "fx": {"dmg": 0.08, "armor": 0.07}},
	"acc_h_prince": {"slot": "acc", "hero": "prince", "hard": true, "name": "붉은 훈장", "desc": "크리티컬 +6%, 공격력 +4%", "cost": 1000, "col": Color(0.7, 0.08, 0.12), "fx": {"crit": 0.06, "dmg": 0.04}},
	"hat_h_ddonggun": {"slot": "hat", "hero": "ddonggun", "hard": true, "name": "지옥 헬스 머리띠", "desc": "공격력 +6%", "cost": 750, "col": Color(0.85, 0.1, 0.1), "fx": {"dmg": 0.06}},
	"glove_h_ddonggun": {"slot": "glove", "hero": "ddonggun", "hard": true, "name": "용암 복싱 글러브", "desc": "공격력 +8%", "cost": 750, "col": Color(0.85, 0.1, 0.1), "fx": {"dmg": 0.08}},
	"shoe_h_ddonggun": {"slot": "shoe", "hero": "ddonggun", "hard": true, "name": "불꽃 런닝화", "desc": "이동 속도 +7%", "cost": 750, "col": Color(0.85, 0.1, 0.1), "fx": {"speed": 0.07}},
	"armor_h_ddonggun": {"slot": "armor", "hero": "ddonggun", "hard": true, "name": "지옥 근육 갑옷", "desc": "방어력 +8%, 체력 +3%", "cost": 1000, "col": Color(0.85, 0.1, 0.1), "fx": {"armor": 0.08, "hp": 3.0}},
	"acc_h_ddonggun": {"slot": "acc", "hero": "ddonggun", "hard": true, "name": "불타는 금메달", "desc": "공격력 +7%", "cost": 1000, "col": Color(0.85, 0.1, 0.1), "fx": {"dmg": 0.07}},
	"hat_h_ddongyeon": {"slot": "hat", "hero": "ddongyeon", "hard": true, "name": "불꽃 우주 헬멧", "desc": "행운 +12%", "cost": 750, "col": Color(0.8, 0.15, 0.4), "fx": {"luck": 0.12}},
	"glove_h_ddongyeon": {"slot": "glove", "hero": "ddongyeon", "hard": true, "name": "붉은 은하 장갑", "desc": "공격 범위 +7%", "cost": 750, "col": Color(0.8, 0.15, 0.4), "fx": {"area": 0.07}},
	"shoe_h_ddongyeon": {"slot": "shoe", "hero": "ddongyeon", "hard": true, "name": "혜성 부스터 신발", "desc": "이동 속도 +8%", "cost": 750, "col": Color(0.8, 0.15, 0.4), "fx": {"speed": 0.08}},
	"armor_h_ddongyeon": {"slot": "armor", "hero": "ddongyeon", "hard": true, "name": "블랙홀 갑옷", "desc": "방어력 +8%, 체력 +3%", "cost": 1000, "col": Color(0.8, 0.15, 0.4), "fx": {"armor": 0.08, "hp": 3.0}},
	"acc_h_ddongyeon": {"slot": "acc", "hero": "ddongyeon", "hard": true, "name": "붉은 토성 목걸이", "desc": "공격 범위 +8%, 공격 속도 +4%", "cost": 1000, "col": Color(0.8, 0.15, 0.4), "fx": {"area": 0.08, "cool": 0.04}},
	# 지옥 전용 옷 (2026-12-15 오빠 "지옥난이도에서 구할 수 있는 거") [제안]: 영웅마다 5벌, 어려움 옷의 약 1.4배, 전부 전설 등급, 지옥에서만 떨어져요
	"hat_x_kid": {"slot": "hat", "hero": "kid", "hard": true, "hell": true, "name": "지옥불 새싹 모자", "desc": "경험치 +11.2%", "cost": 1100, "col": Color(0.55, 0.16, 0.36), "fx": {"xp": 0.112}},
	"glove_x_kid": {"slot": "glove", "hero": "kid", "hard": true, "hell": true, "name": "마그마 꽃장갑", "desc": "공격력 +8.4%", "cost": 1100, "col": Color(0.55, 0.16, 0.36), "fx": {"dmg": 0.084}},
	"shoe_x_kid": {"slot": "shoe", "hero": "kid", "hard": true, "hell": true, "name": "재투성이 장화", "desc": "이동 +8.4%, 체력 +8", "cost": 1100, "col": Color(0.55, 0.16, 0.36), "fx": {"speed": 0.084, "hp_flat": 8}},
	"armor_x_kid": {"slot": "armor", "hero": "kid", "hard": true, "hell": true, "name": "지옥 덩굴 조끼", "desc": "공격력 +11.2%, 체력 +4.2%", "cost": 1500, "col": Color(0.55, 0.16, 0.36), "fx": {"dmg": 0.112, "hp": 4.2}},
	"acc_x_kid": {"slot": "acc", "hero": "kid", "hard": true, "hell": true, "name": "타오르는 사탕 목걸이", "desc": "체력 회복 +0.35/초", "cost": 1500, "col": Color(0.55, 0.16, 0.36), "fx": {"regen": 0.35}},
	"hat_x_runny": {"slot": "hat", "hero": "runny", "hard": true, "hell": true, "name": "심연 양동이", "desc": "공격 범위 +9.8%", "cost": 1100, "col": Color(0.50, 0.09, 0.36), "fx": {"area": 0.098}},
	"glove_x_runny": {"slot": "glove", "hero": "runny", "hard": true, "hell": true, "name": "지옥 고무장갑", "desc": "이동 +8.4%", "cost": 1100, "col": Color(0.50, 0.09, 0.36), "fx": {"speed": 0.084}},
	"shoe_x_runny": {"slot": "shoe", "hero": "runny", "hard": true, "hell": true, "name": "유황 오리발", "desc": "이동 +11.2%", "cost": 1100, "col": Color(0.50, 0.09, 0.36), "fx": {"speed": 0.112}},
	"armor_x_runny": {"slot": "armor", "hero": "runny", "hard": true, "hell": true, "name": "피바다 비옷", "desc": "체력 +4.2%, 공격 속도 +7%", "cost": 1500, "col": Color(0.50, 0.09, 0.36), "fx": {"hp": 4.2, "cool": 0.07}},
	"acc_x_runny": {"slot": "acc", "hero": "runny", "hard": true, "hell": true, "name": "끓는 심연 목걸이", "desc": "행운 +21%", "cost": 1500, "col": Color(0.50, 0.09, 0.36), "fx": {"luck": 0.21}},
	"hat_x_gassy": {"slot": "hat", "hero": "gassy", "hard": true, "hell": true, "name": "유황 방독면", "desc": "방어력 +9.8%, 체력 +1.4%", "cost": 1100, "col": Color(0.47, 0.10, 0.33), "fx": {"armor": 0.098, "hp": 1.4}},
	"glove_x_gassy": {"slot": "glove", "hero": "gassy", "hard": true, "hell": true, "name": "지옥 폭탄 장갑", "desc": "공격력 +8.4%", "cost": 1100, "col": Color(0.47, 0.10, 0.33), "fx": {"dmg": 0.084}},
	"shoe_x_gassy": {"slot": "shoe", "hero": "gassy", "hard": true, "hell": true, "name": "불지옥 고무신", "desc": "공격 속도 +8.4%", "cost": 1100, "col": Color(0.47, 0.10, 0.33), "fx": {"cool": 0.084}},
	"armor_x_gassy": {"slot": "armor", "hero": "gassy", "hard": true, "hell": true, "name": "용암 쿠션 갑옷", "desc": "방어력 +11.2%, 공격 속도 +7%", "cost": 1500, "col": Color(0.47, 0.10, 0.33), "fx": {"armor": 0.112, "cool": 0.07}},
	"acc_x_gassy": {"slot": "acc", "hero": "gassy", "hard": true, "hell": true, "name": "지옥불 풍선 목걸이", "desc": "공격 범위 +11.2%", "cost": 1500, "col": Color(0.47, 0.10, 0.33), "fx": {"area": 0.112}},
	"hat_x_icy": {"slot": "hat", "hero": "icy", "hard": true, "hell": true, "name": "지옥 얼음 왕관", "desc": "크리티컬 +8.4%", "cost": 1100, "col": Color(0.50, 0.10, 0.46), "fx": {"crit": 0.084}},
	"glove_x_icy": {"slot": "glove", "hero": "icy", "hard": true, "hell": true, "name": "화염 빙하 장갑", "desc": "방어력 +8.4%", "cost": 1100, "col": Color(0.50, 0.10, 0.46), "fx": {"armor": 0.084}},
	"shoe_x_icy": {"slot": "shoe", "hero": "icy", "hard": true, "hell": true, "name": "용암 스케이트", "desc": "이동 +11.2%", "cost": 1100, "col": Color(0.50, 0.10, 0.46), "fx": {"speed": 0.112}},
	"armor_x_icy": {"slot": "armor", "hero": "icy", "hard": true, "hell": true, "name": "불지옥 빙하 갑옷", "desc": "방어력 +11.2%, 크리티컬 +7%", "cost": 1500, "col": Color(0.50, 0.10, 0.46), "fx": {"armor": 0.112, "crit": 0.07}},
	"acc_x_icy": {"slot": "acc", "hero": "icy", "hard": true, "hell": true, "name": "핏빛 고드름 목걸이", "desc": "공격력 +9.8%", "cost": 1500, "col": Color(0.50, 0.10, 0.46), "fx": {"dmg": 0.098}},
	"hat_x_rock": {"slot": "hat", "hero": "rock", "hard": true, "hell": true, "name": "지옥 광부 헬멧", "desc": "방어력 +11.2%", "cost": 1100, "col": Color(0.44, 0.09, 0.33), "fx": {"armor": 0.112}},
	"glove_x_rock": {"slot": "glove", "hero": "rock", "hard": true, "hell": true, "name": "화산 바위장갑", "desc": "공격력 +11.2%", "cost": 1100, "col": Color(0.44, 0.09, 0.33), "fx": {"dmg": 0.112}},
	"shoe_x_rock": {"slot": "shoe", "hero": "rock", "hard": true, "hell": true, "name": "불지옥 쇠장화", "desc": "체력 +16", "cost": 1100, "col": Color(0.44, 0.09, 0.33), "fx": {"hp_flat": 16}},
	"armor_x_rock": {"slot": "armor", "hero": "rock", "hard": true, "hell": true, "name": "용암 철벽 갑옷", "desc": "방어력 +12.6%, 체력 +4.2%", "cost": 1500, "col": Color(0.44, 0.09, 0.33), "fx": {"armor": 0.126, "hp": 4.2}},
	"acc_x_rock": {"slot": "acc", "hero": "rock", "hard": true, "hell": true, "name": "마그마 곡괭이 목걸이", "desc": "공격력 +11.2%", "cost": 1500, "col": Color(0.44, 0.09, 0.33), "fx": {"dmg": 0.112}},
	"hat_x_prince": {"slot": "hat", "hero": "prince", "hard": true, "hell": true, "name": "지옥 마왕 왕관", "desc": "공격력 +9.8%", "cost": 1100, "col": Color(0.39, 0.03, 0.34), "fx": {"dmg": 0.098}},
	"glove_x_prince": {"slot": "glove", "hero": "prince", "hard": true, "hell": true, "name": "암흑 왕실 장갑", "desc": "크리티컬 +8.4%", "cost": 1100, "col": Color(0.39, 0.03, 0.34), "fx": {"crit": 0.084}},
	"shoe_x_prince": {"slot": "shoe", "hero": "prince", "hard": true, "hell": true, "name": "불지옥 금장화", "desc": "이동 +7%, 공격 속도 +5.6%", "cost": 1100, "col": Color(0.39, 0.03, 0.34), "fx": {"speed": 0.07, "cool": 0.056}},
	"armor_x_prince": {"slot": "armor", "hero": "prince", "hard": true, "hell": true, "name": "지옥 군주의 갑옷", "desc": "공격력 +11.2%, 방어력 +9.8%", "cost": 1500, "col": Color(0.39, 0.03, 0.34), "fx": {"dmg": 0.112, "armor": 0.098}},
	"acc_x_prince": {"slot": "acc", "hero": "prince", "hard": true, "hell": true, "name": "검은 불꽃 훈장", "desc": "크리티컬 +8.4%, 공격력 +5.6%", "cost": 1500, "col": Color(0.39, 0.03, 0.34), "fx": {"crit": 0.084, "dmg": 0.056}},
	"hat_x_ddonggun": {"slot": "hat", "hero": "ddonggun", "hard": true, "hell": true, "name": "지옥 챔피언 머리띠", "desc": "공격력 +8.4%", "cost": 1100, "col": Color(0.47, 0.03, 0.33), "fx": {"dmg": 0.084}},
	"glove_x_ddonggun": {"slot": "glove", "hero": "ddonggun", "hard": true, "hell": true, "name": "화산 복싱 글러브", "desc": "공격력 +11.2%", "cost": 1100, "col": Color(0.47, 0.03, 0.33), "fx": {"dmg": 0.112}},
	"shoe_x_ddonggun": {"slot": "shoe", "hero": "ddonggun", "hard": true, "hell": true, "name": "불지옥 런닝화", "desc": "이동 +9.8%", "cost": 1100, "col": Color(0.47, 0.03, 0.33), "fx": {"speed": 0.098}},
	"armor_x_ddonggun": {"slot": "armor", "hero": "ddonggun", "hard": true, "hell": true, "name": "지옥 철근 갑옷", "desc": "방어력 +11.2%, 체력 +4.2%", "cost": 1500, "col": Color(0.47, 0.03, 0.33), "fx": {"armor": 0.112, "hp": 4.2}},
	"acc_x_ddonggun": {"slot": "acc", "hero": "ddonggun", "hard": true, "hell": true, "name": "불타는 챔피언 벨트", "desc": "공격력 +9.8%", "cost": 1500, "col": Color(0.47, 0.03, 0.33), "fx": {"dmg": 0.098}},
	"hat_x_ddongyeon": {"slot": "hat", "hero": "ddongyeon", "hard": true, "hell": true, "name": "지옥 우주 헬멧", "desc": "행운 +16.8%", "cost": 1100, "col": Color(0.44, 0.05, 0.48), "fx": {"luck": 0.168}},
	"glove_x_ddongyeon": {"slot": "glove", "hero": "ddongyeon", "hard": true, "hell": true, "name": "핏빛 은하 장갑", "desc": "공격 범위 +9.8%", "cost": 1100, "col": Color(0.44, 0.05, 0.48), "fx": {"area": 0.098}},
	"shoe_x_ddongyeon": {"slot": "shoe", "hero": "ddongyeon", "hard": true, "hell": true, "name": "유성 부스터 신발", "desc": "이동 +11.2%", "cost": 1100, "col": Color(0.44, 0.05, 0.48), "fx": {"speed": 0.112}},
	"armor_x_ddongyeon": {"slot": "armor", "hero": "ddongyeon", "hard": true, "hell": true, "name": "지옥 블랙홀 갑옷", "desc": "방어력 +11.2%, 체력 +4.2%", "cost": 1500, "col": Color(0.44, 0.05, 0.48), "fx": {"armor": 0.112, "hp": 4.2}},
	"acc_x_ddongyeon": {"slot": "acc", "hero": "ddongyeon", "hard": true, "hell": true, "name": "붉은 달 목걸이", "desc": "공격 범위 +11.2%, 공격 속도 +5.6%", "cost": 1500, "col": Color(0.44, 0.05, 0.48), "fx": {"area": 0.112, "cool": 0.056}},
	"armor_ddongyeon_a": {"slot": "armor", "hero": "ddongyeon", "name": "우주 비행복", "desc": "방어력 +5%", "cost": 520, "col": Color(0.85, 0.9, 1.0), "fx": {"armor": 0.05}},
	"armor_ddongyeon_b": {"slot": "armor", "hero": "ddongyeon", "name": "은하 수호 갑옷", "desc": "방어력 +6%, 행운 +10%", "cost": 900, "col": Color(0.55, 0.4, 0.9), "fx": {"armor": 0.06, "luck": 0.10}},
}
var equip_ids: Array = []

## 옷 세트 (2026-12-06 주인님 "개그 요소로 아이템 세트 효과") [제안]
## 영웅마다 세트 하나: 칸마다 정해진 옷 5벌. 3벌 맞추면 작은 덤(fx3), 5벌 다 맞추면 큰 덤(fx5)+개그 대사(line).
## 능력치는 소폭이고 원격 설정 set_power(기본 1.0)로 전체를 줄이거나 늘려요. 새 영웅을 넣으면 세트도 하나 꼭 넣어요(테스트가 검사).
const OUTFIT_SETS := {
	"set_kid": {"hero": "kid", "name": "새싹 쑥쑥 세트", "pieces": ["hat_flower", "glove_kid_a", "shoe_frog", "armor_kid_a", "acc_lollipop"],
		"fx3": {"xp": 0.04}, "fx5": {"xp": 0.08, "hp": 2.0}, "gag": "머리에서 꽃이 활짝!", "line": "나 이제 화단이야!"},
	"set_runny": {"hero": "runny", "name": "화장실 대탈출 세트", "pieces": ["hat_bucket", "glove_runny_a", "shoe_flipper", "armor_runny_a", "acc_tissue"],
		"fx3": {"speed": 0.03}, "fx5": {"speed": 0.06, "luck": 0.1}, "gag": "휴지 꼬리가 줄줄~", "line": "급해! 급해! 비켜~"},
	"set_gassy": {"hero": "gassy", "name": "방독 뿡뿡 세트", "pieces": ["hat_gasmask", "glove_gassy_a", "shoe_cork", "armor_gassy_a", "acc_balloon"],
		"fx3": {"area": 0.03}, "fx5": {"area": 0.07, "armor": 0.04}, "gag": "내 냄새에 내가 기절!", "line": "마스크 썼으니 안심 뿡!"},
	"set_icy": {"hero": "icy", "name": "꽁꽁 눈사람 세트", "pieces": ["hat_snowman", "glove_icy_a", "shoe_snowshoe", "armor_icy_a", "acc_icicle"],
		"fx3": {"armor": 0.03}, "fx5": {"armor": 0.05, "crit": 0.04}, "gag": "당근 코가 쏙!", "line": "난 눈사람이야! 안 녹아!"},
	"set_rock": {"hero": "rock", "name": "돌머리 석공 세트", "pieces": ["hat_miner", "glove_rock_a", "shoe_boot", "armor_rock_a", "acc_pickaxe"],
		"fx3": {"dmg": 0.03}, "fx5": {"dmg": 0.05, "hp": 2.0}, "gag": "돌머리가 반짝반짝!", "line": "땅땅! 바위도 일한다!"},
	"set_prince": {"hero": "prince", "name": "에헴 왕실 세트", "pieces": ["hat_tiara", "glove_prince_a", "shoe_royal", "armor_prince_a", "acc_medal"],
		"fx3": {"crit": 0.03}, "fx5": {"crit": 0.05, "dmg": 0.04}, "gag": "레드카펫이 쫙~", "line": "짐이 납신다! 에헴!"},
	"set_ddonggun": {"hero": "ddonggun", "name": "득근 헬스장 세트", "pieces": ["hat_headband", "glove_ddonggun_a", "shoe_gym", "armor_ddonggun_a", "acc_shaker"],
		"fx3": {"dmg": 0.03}, "fx5": {"dmg": 0.05, "regen": 0.25}, "gag": "근육이 번쩍번쩍!", "line": "오늘도 득근! 하나 더!"},
	"set_ddongyeon": {"hero": "ddongyeon", "name": "UFO 외계인 세트", "pieces": ["hat_antenna", "glove_ddongyeon_a", "shoe_ufo", "armor_ddongyeon_a", "acc_orb"],
		"fx3": {"luck": 0.06}, "fx5": {"luck": 0.1, "speed": 0.04}, "gag": "UFO가 머리 위를 빙글!", "line": "지구인, 반갑습니다!"},
}
var set_info: Dictionary = {}    # 지금 입은 세트 {id, name, count, fx, line, gag} (없으면 비었어요)


## 세트 효과 크기 (원격 설정 set_power)
static func set_mult() -> float:
	return Remote.num("set_power") if Remote.on("sets") else 0.0


## 입은 옷 ids로 세트가 몇 벌 맞는지. 3벌 미만이면 빈 사전.
static func set_status(ids: Array, hid: String, tier_up := false) -> Dictionary:
	for sid in OUTFIT_SETS:
		var st: Dictionary = OUTFIT_SETS[sid]
		if st.hero != hid:
			continue
		var n := 0
		for pc in st.pieces:
			if ids.has(pc):
				n += 1
		if tier_up:    # ★5 옷이 있으면 세트가 한 단계 위로 (2벌 -> 3벌 효과, 3~4벌 -> 5벌 효과)
			n = 5 if n >= 3 else (3 if n >= 2 else n)
		if n >= 3:
			var full: bool = n >= 5
			return {"id": String(sid), "name": String(st.name), "count": n, "fx": st.fx5 if full else st.fx3,
				"gag": String(st.gag) if full else "", "line": String(st.line) if full else ""}
	return {}


## 이 영웅의 세트 (id, 없으면 "")
static func set_of_hero(hid: String) -> String:
	for sid in OUTFIT_SETS:
		if OUTFIT_SETS[sid].hero == hid:
			return String(sid)
	return ""


## 세트 능력치 글 ("공격력 +3%, 체력 +2%")
static func fx_text(fx: Dictionary) -> String:
	var names := {"hp": "체력", "hp_flat": "체력", "crit": "크리티컬", "speed": "이동 속도", "armor": "방어력", "dmg": "공격력", "area": "공격 범위", "xp": "경험치", "magnet": "줍는 거리", "cool": "공격 속도", "luck": "행운", "regen": "체력 회복"}
	var parts: Array = []
	for k in fx:
		var v := float(fx[k]) * set_mult()
		var nm := String(names.get(String(k), String(k)))
		if String(k) == "hp_flat":
			parts.append("%s +%s" % [nm, _trim(v)])
		elif String(k) == "hp":
			parts.append("%s +%s%%" % [nm, _trim(v)])
		elif String(k) == "regen":
			parts.append("%s +%s/초" % [nm, _trim(v)])
		else:
			parts.append("%s +%s%%" % [nm, _trim(v * 100.0)])
	return ", ".join(parts)



## 이 똥이 낄 수 있는 장비인지
static func equip_fits(id: String, hid: String) -> bool:
	if not EQUIP.has(id):
		return false
	if bool(EQUIP[id].get("retired", false)):    # 2026-12-04 옷장 영웅별로: 공용 장비는 없어졌어요
		return false
	var h := String(EQUIP[id].get("hero", ""))
	return h == "" or h == hid


## 없어진 공용 장비 [{id, cost}] (산 사람에게는 똥전으로 돌려줘요)
static func retired_equip() -> Array:
	var out: Array = []
	for id in EQUIP:
		if bool(EQUIP[id].get("retired", false)):
			out.append({"id": String(id), "cost": int(EQUIP[id].cost)})
	return out


## 같은 옷을 또 얻은 ★ 효과 (칸마다 달라요, 2026-12-15 오빠 "중복별은 효과를 착용부위마다 다르게") [제안]
## ★1~5가 차례로 쌓여요. 값은 능력치(0.04 = +4%, hp는 영웅 체력 %%), coin은 똥전 +%. 세기는 원격 outfit_star_mult
const STAR_FX := {
	"hat": [{"xp": 0.04}, {"xp": 0.04}, {"luck": 0.06}, {"xp": 0.04}, {"luck": 0.10}],
	"glove": [{"cool": 0.03}, {"dmg": 0.04}, {"cool": 0.03}, {"dmg": 0.04}, {"crit": 0.05}],
	"shoe": [{"speed": 0.03}, {"magnet": 0.06}, {"speed": 0.03}, {"magnet": 0.06}, {"speed": 0.05}],
	"armor": [{"armor": 0.02}, {"hp": 3.0}, {"armor": 0.02}, {"hp": 3.0}, {"armor": 0.04}],    # ★4는 여기에 공짜 부활이 더해져요
	"acc": [{"coin": 0.05}, {"luck": 0.05}, {"coin": 0.05}, {"luck": 0.05}, {"coin": 0.10}],    # ★5는 여기에 세트 한 단계 위가 더해져요
}
## 별 5개를 채운 뒤 (노란 ★ -> 보라 ★ -> 무지개 ★): 새 단계의 첫 별에서 칸별 효과가 더해져요 [제안]
const STAR_TIER_FX := {
	"hat": [{"area": 0.05}, {"xp": 0.10}],
	"glove": [{"dmg": 0.06}, {"crit": 0.06}],
	"shoe": [{"speed": 0.05}, {"magnet": 0.15}],
	"armor": [{"hp": 6.0}, {"armor": 0.05}],
	"acc": [{"coin": 0.10}, {"luck": 0.12}],
}
var star_coin := 0.0    # 목걸이 ★ 똥전 보너스


func apply_equip(ids: Array, levels: Dictionary = {}, stars: Dictionary = {}) -> void:
	equip_ids = []
	star_coin = 0.0
	star_revive = false
	var tier_up := false
	for id in ids:
		if not equip_fits(String(id), hero_id):
			continue
		equip_ids.append(id)
		var st := mini(int(stars.get(id, 0)), dup_max(String(id)))    # 같은 옷을 또 얻은 ★ (2026-12-15): 칸마다 효과가 달라요
		var em := outfit_mult(clampi(int(levels.get(id, 0)), 0, outfit_max_lv(String(id))))    # 강화 단계만큼 키워요
		_add_fx(equip_fx(String(id)), em)
		var slot := String(EQUIP[id].slot)
		for k in st:    # 6번째 별부터는 같은 순서가 약하게(outfit_star_tier_mult) 되풀이되고, 단계가 바뀔 때 칸별 새 효과(STAR_TIER_FX)가 더해져요
			var sm := Remote.num("outfit_star_mult") * StarBadge.hero_boost(hero_id) * (1.0 if k < 5 else Remote.num("outfit_star_tier_mult"))
			var sfx: Dictionary = STAR_FX[slot][k % 5]
			_add_fx(sfx, sm)
			star_coin += float(sfx.get("coin", 0.0)) * sm
			if k >= 5 and k % 5 == 0:
				var tfx: Dictionary = STAR_TIER_FX[slot][k / 5 - 1]
				_add_fx(tfx, Remote.num("outfit_star_mult") * StarBadge.hero_boost(hero_id))
				star_coin += float(tfx.get("coin", 0.0)) * Remote.num("outfit_star_mult") * StarBadge.hero_boost(hero_id)
		if slot == "armor" and st >= 4:
			star_revive = true    # 갑옷 ★4: 한 판 한 번 공짜 부활
		if slot == "acc" and st >= 5:
			tier_up = true    # 목걸이 ★5: 세트 효과 한 단계 위
	# 세트 효과 (2026-12-06 주인님 "개그로 아이템 세트 효과"): 같은 세트 옷을 3벌·5벌 맞추면 덤 능력치
	set_info = set_status(equip_ids, hero_id, tier_up)
	if not set_info.is_empty():
		_add_fx(set_info.fx, set_mult())


## 단 칭호 능력치 (2026-12-06 칭호 미션): 크기는 원격 title_power
func apply_title(fx: Dictionary, power: float) -> void:
	if not fx.is_empty():
		_add_fx(fx, power)


## 영웅 기본 체력 (체력 %% 옵션의 기준)
func hp_base() -> float:
	return float(HEROES[hero_id].hp) if HEROES.has(hero_id) else HERO_HP


func _add_fx(fx: Dictionary, em: float) -> void:
	for k in fx:
		var amt := float(fx[k]) * em
		match String(k):
			"hp_flat":
				max_hp += amt
				hp += amt
			"hp":
				var add := hp_base() * amt / 100.0    # 체력 옵션은 영웅 기본 체력의 % (2026-12-14 주인님 "아이템 체력템 퍼센트로")
				max_hp += add
				hp += add
			"crit":
				crit_bonus += amt
			"cool":
				bonus.cool = maxf(bonus.cool - amt, 0.5)
			"coin":
				pass    # 똥전 보너스는 apply_equip가 star_coin에 따로 모아요
			_:
				bonus[k] += amt


func apply_forge(levels: Dictionary) -> void:
	for id in levels:
		var n := int(levels[id])
		match id:
			"heart":
				max_hp += 12.0 * n
				hp = max_hp
			"power":
				bonus.dmg += 0.06 * n
			"armor":
				bonus.armor += 0.04 * n
			"swift":
				bonus.speed += 0.05 * n
			"magnet":
				bonus.magnet += 0.15 * n
			"luck":
				bonus.luck += 0.10 * n
			"book":
				bonus.xp += 0.06 * n
			"dumbbell":
				bonus.cool = maxf(bonus.cool - 0.04 * n, 0.5)


## 아이템 똥: "heal"(생명력 똥) 또는 "magnet"(자석 똥). 땅에 떨어져 있다가 주우면 효과가 나요.
## 썩은 빵 (2026-11-28 사용자: "썩은 빵 먹으면 방귀랑 설사가 더 잘 나오게"):
## 먹으면 배탈(15초) → 장난 방귀가 자주 뿡! 지나간 자리에 설사 웅덩이가 생겨 적이 미끄러지고 아파요.
const TUMMY_TIME := 16.0    # 2026-11-29 사용자: 길게(20) → "너무 길어, 0.8 수준으로" (16)
## 방귀 로켓 (2026-11-28 사용자: "똥 방귀가 앞으로 나가게 한다든지 특이한 아이템"):
## 주우면 1.5초 동안 뿌우웅~ 앞으로 날아가요. 안 아프고, 부딪힌 적은 날아가요.
const ROCKET_TIME := 2.0    # 2.5 × 0.8
## 공격력 콩·방어력 콩 (2026-12-11 주인님 "방귀콩 빼고 공격력 콩 방어력 콩 넣자", 수치 [제안]):
## 주우면 일정 시간 공격력이 오르거나 받는 피해가 줄어요. 원격 설정 bean_time·bean_atk·bean_def.
var atk_bean := 0.0
var def_bean := 0.0


func _bean_tick(delta: float) -> void:
	atk_bean = maxf(atk_bean - delta, 0.0)
	def_bean = maxf(def_bean - delta, 0.0)


func bean_atk_mult() -> float:
	return Remote.num("bean_atk") if atk_bean > 0.0 else 1.0


## 받는 피해 배수 (방어력 콩 중엔 줄어요)
func bean_def_mult() -> float:
	return Remote.num("bean_def") if def_bean > 0.0 else 1.0


var rocket := 0.0


func _rocket_tick(delta: float, ev: Array) -> void:
	if rocket <= 0.0:
		return
	rocket = maxf(rocket - delta, 0.0)
	invuln = maxf(invuln, 0.15)
	hero += facing * 820.0 * delta
	var half := ARENA / 2.0 - 40.0
	hero = hero.clamp(Vector2(-half, -half), Vector2(half, half))
	hero = push_out(hero, HERO_RADIUS)
	for e in enemies:
		_src = "item"
		if e.hp > 0.0 and (e.pos - hero).length() < HERO_RADIUS + float(e.radius) + 30.0 and _hit_once(e, "rocket", 0.5):
			damage(e, 45.0, ev, 0.0 if e.boss else 220.0)
var tummy := 0.0
var _tummy_t := 0.0


var _trail_t := 0.0


func _tummy_tick(delta: float) -> void:
	var rt := trait_lv("trait_runny")
	if rt > 0:
		_trail_t -= delta
		if _trail_t <= 0.0:
			_trail_t = 0.5
			puddles.append({"pos": hero, "r": 42.0 * bonus.area, "life": 2.0, "dmg": 4.0 + rt * 3.0, "follow": false, "src": "trait"})
	if tummy <= 0.0:
		return
	tummy = maxf(tummy - delta, 0.0)
	_tummy_t -= delta
	# 2026-11-29 사용자: 썩은 빵 배탈에서 바닥 장판이 아직 깔림 → 바닥 웅덩이는 더 만들지 않아요 (장난 방귀 뿡!만 남김)
	_tummy_t = 0.3


func drop_item(kind: String, pos: Vector2) -> void:
	if items.size() < 12:
		items.append({"kind": kind, "pos": pos, "age": 0.0})


func _collect(delta: float, ev: Array) -> void:
	vacuum = maxf(vacuum - delta, 0.0)
	var mag: float = MAGNET * bonus.magnet
	for it in items.duplicate():
		it.age += delta
		if (it.kind == "rune" or it.kind == "outfit") and hero.distance_to(it.pos) < 320.0:    # 룬은 가까이 가면 날아와요
			it.pos += (hero - it.pos).normalized() * minf(hero.distance_to(it.pos), 600.0 * delta)
		if hero.distance_to(it.pos) < HERO_RADIUS + 26.0:
			items.erase(it)
			if ITEM_KINDS_EATEN.has(it.kind):
				eaten[it.kind] = int(eaten.get(it.kind, 0)) + 1
			if it.kind == "heal":
				var heal_amt: float = max_hp * Remote.num("item_heal_frac")
				var amount := minf(heal_amt, max_hp - hp)
				hp += amount
				ev.append({"type": "heal", "amount": heal_amt})
			elif it.kind == "atkbean":
				atk_bean = Remote.num("bean_time")
				ev.append({"type": "atkbean"})
			elif it.kind == "defbean":
				def_bean = Remote.num("bean_time")
				ev.append({"type": "defbean"})
			elif it.kind == "rocket":
				rocket = ROCKET_TIME
				ev.append({"type": "rocket"})
			elif it.kind == "bread":
				tummy = TUMMY_TIME
				ev.append({"type": "bread"})
			elif it.kind == "outfit":
				outfit_new.append(String(it.oid))
				outfits_got.append(String(it.oid))
			elif it.kind == "rune":
				runes_got.append(String(it.rid))
				ev.append({"type": "rune", "rid": String(it.rid), "pos": it.pos})
			else:
				vacuum = 2.5
				ev.append({"type": "magnet"})
	for g in gems.duplicate():
		var to: Vector2 = hero - g.pos
		var d := to.length()
		if vacuum > 0.0:
			g.pos += to.normalized() * minf(d, maxf(900.0, d * 2.5) * delta)
		elif d < mag:
			g.pos += to.normalized() * minf(d, 520.0 * delta)
		if d < HERO_RADIUS + 10.0:
			gems.erase(g)
			xp_frac += float(g.value) * bonus.xp * Remote.num("xp_mult") * coll_xp * hard_mult("hard_xp_mult") * ((0.8 if hero_id == "kid" else 0.5) if god_left > 0.0 else 1.0)    # 각성 중엔 경험치가 덜 들어와요
			xp += int(xp_frac)
			xp_frac -= int(xp_frac)
			ev.append({"type": "gem"})
	if pending_traits > 0 and choices.is_empty():
		pending_traits -= 1
		choices = trait_choices()
		ev.append({"type": "trait"})
	elif xp >= xp_needed() and choices.is_empty():
		_level_up()
		ev.append({"type": "levelup", "level": level})


## 지금 카드를 다시 뽑을 수 있는 카드인지 (보스 뒤 특성 카드는 늘 같은 3장이라 다시 뽑지 않아요)
func reroll_possible() -> bool:
	return not choices.is_empty() and String(choices[0].kind) != "trait"


## 다시 뽑기 버튼이 보여야 하는지 (설정에서 둘 다 0이면 아예 안 보여요)
func reroll_enabled() -> bool:
	return int(Remote.num("reroll_free")) + int(Remote.num("reroll_ads")) > 0


## 카드를 다시 뽑아요. paid_by_ad 가 참이면 광고 횟수를 써요. 뽑았으면 true.
func reroll(paid_by_ad := false) -> bool:
	if not reroll_possible():
		return false
	if paid_by_ad:
		if rerolls_ad_left <= 0:
			return false
		rerolls_ad_left -= 1
	else:
		if rerolls_free_left <= 0:
			return false
		rerolls_free_left -= 1
	choices = make_choices(choices)
	return true


func _level_up() -> void:
	xp -= xp_needed()
	level += 1
	choices = make_choices()


## 레벨업 카드 3장: 진화, 새 무기, 무기 강화, 능력치 중에서 골라요.
## avoid: 다시 뽑을 때 방금 나온 카드들. 되도록 다른 카드가 나오게 하고, 모자랄 때만 다시 써요.
## 새 무기를 고르면 합체가 되는 짝이면 카드 글에 알려 줘요 (Combos.on 일 때만)
func _combo_hint(id: String) -> String:
	if not Combos.on():
		return ""
	var c := Combos.partner_of(hero_id, id)
	if c.is_empty() or int(weapons.get(Combos.other(c, id), 0)) <= 0:
		return ""
	return "\n합체 필살기! %s" % String(c.name)


func make_choices(avoid: Array = []) -> Array:
	var out: Array = []
	# 진화할 수 있으면 진화 카드가 꼭 나와요
	for id in weapons:
		if int(weapons[id]) >= MAX_LEVEL and not evolved.has(id) and passives.has(WEAPONS[id].pair) and out.size() < 3:
			out.append({"kind": "evolve", "id": id, "name": WEAPONS[id].evo, "level": 0, "title": "진화! " + WEAPONS[id].evo, "desc": WEAPONS[id].evo_desc})
	var pool: Array = []
	var kit := hero_kit(hero_id)
	for id in WEAPONS:
		var lv := int(weapons.get(id, 0))
		if lv == 0 and not kit.has(id):
			continue
		if lv == 0 and weapons.size() < MAX_WEAPONS:
			pool.append({"kind": "weapon", "id": id, "name": weapon_name(id), "level": 1, "title": "새 무기: " + weapon_name(id), "desc": upgrade_text(id, 1) + _combo_hint(id)})
		elif lv > 0 and lv < MAX_LEVEL:
			pool.append({"kind": "weapon", "id": id, "name": weapon_name(id), "level": lv + 1, "title": "%s Lv%d" % [weapon_name(id), lv + 1], "desc": upgrade_text(id, lv + 1)})
			pool.append(pool[pool.size() - 1])   # 가진 무기 강화가 조금 더 자주 나와요
	var pkit: Array = HERO_PASSIVES.get(hero_id, PASSIVES.keys())
	for id in PASSIVES:
		var pl := int(passives.get(id, 0))
		if pl == 0 and not pkit.has(id):
			continue
		if id == "crown" and rng.randf() < 0.7:
			continue    # 개수 추가는 드물게 (2026-11-28 사용자: "개수 추가 스킬이 너무 자주 떠")
		if pl < int(PASSIVES[id].max) and (pl > 0 or passives.size() < MAX_PASSIVES):
			var pn := passive_name(id)
			var t: String = pn if pl == 0 else "%s Lv%d" % [pn, pl + 1]
			pool.append({"kind": "passive", "id": id, "icon": passive_icon(id), "name": pn, "level": pl + 1, "max": int(PASSIVES[id].max), "title": t, "desc": PASSIVES[id].desc})
			if HERO_FAVORITE.get(hero_id, "") == id:
				pool.append(pool[pool.size() - 1])
	var seen := func(list: Array, c: Dictionary) -> bool:
		return list.any(func(o): return o.kind == c.kind and o.id == c.id)
	var fresh: Array = pool.filter(func(c): return not seen.call(avoid, c))
	var again: Array = pool.filter(func(c): return seen.call(avoid, c))
	for bag in [fresh, again]:
		while out.size() < 3 and not bag.is_empty():
			var c: Dictionary = bag.pop_at(rng.randi() % bag.size())
			if seen.call(out, c):
				continue
			out.append(c)
	while out.size() < 3:
		out.append({"kind": "coins", "id": "coins", "name": "똥전 주머니", "level": 0, "title": "똥전 주머니", "desc": "똥전 +25"})
	return out


## 왕관·왕 망토는 똥 왕자 것이에요. 다른 똥에겐 '쌍둥이 똥', '망토'로 나와요 (2026-11-28 사용자: "일반 똥에 금왕관").
func passive_name(id: String) -> String:
	if hero_id != "prince":
		if id == "crown":
			return "쌍둥이 똥"
		if id == "cape":
			return "망토"
	return String(PASSIVES[id].name)


func passive_icon(id: String) -> String:
	return "twin" if id == "crown" and hero_id != "prince" else id


func _apply_passive(id: String) -> void:
	match id:
		"power":
			bonus.dmg += 0.12
		"swift":
			bonus.speed += 0.10
		"heart":
			max_hp += 25.0
			hp += 25.0
		"magnet":
			bonus.magnet += 0.30
		"dumbbell":
			bonus.cool = maxf(bonus.cool - 0.08, 0.5)
		"cape":
			bonus.area += 0.12
		"crown":
			bonus.amount += 1
		"armor":
			bonus.armor += 0.08
		"luck":
			bonus.luck += 0.25
		"milk":
			bonus.regen += 0.5
		"book":
			bonus.xp += 0.12


## 이번 판에 받은 똥전 (판이 끝날 때 기기에 더해요)
func earned_coins() -> int:
	if raid:
		return 0    # 레이드는 클리어 보상만 받아요
	# 2026-11-28 "한 판에 똥전 너무 많이" 뒤 2026-11-29 "똥전 수급은 사용할 수 있게" → 중간쯤:
	# 3분 버틴 판 약 100, 5분 대마왕까지 약 350 (캐릭터 Lv 2는 80, 장비 100~900)
	# 똥전 배율은 적 체력 배율(mult)과 따로 (2026-11-29: 화산 똥전이 너무 많아 2.1 → 1.5)
	# 무한 모드는 똥전을 절반만 (2026-11-29 사용자: 무한 모드 똥전이 너무 많음, 광고 2배와 겹치면 과함)
	# 2026-11-30 주인님 "대마왕까지 번건 그대로주자": 대마왕을 물리친 순간까지 번 몫은 그대로, 그 뒤 무한 구간에서 번 몫만 절반
	# (예전엔 판 전체가 절반이라 대마왕 잡고 바로 끝나면 잡기 직전에 진 판보다 적었어요)
	var base := float(_coin_base())
	if endless and coins_before_endless >= 0:
		base = coins_before_endless + (base - coins_before_endless) * Remote.num("coin_endless_frac")
	# 2026-12-06 주인님 "똥전수급이 높네": 센 무대일수록 보상이 너무 가파르게 올라 → 무대 배수에 지수(기본 0.7)
	var cm := pow(float(STAGES[stage].get("coin", 1.0)), Remote.num("coin_stage_pow"))
	var clover := 1.0 + Remote.num("charm_clover") if charm == "clover" else 1.0    # 네잎클로버 똥 부적
	return int(base * cm * Remote.num("coin_mult") * coll_coin * (1.0 + star_coin) * hard_mult("hard_coin_mult") * clover)


## 무대·원격 배율을 곱하기 전 똥전 (주운 똥전 + 처치 + 버틴 분)
func _coin_base() -> int:
	return coins + kills / 12 + minute() * 8


# ------------------------------------------------------------------ 코믹 부적 (2026-12-06 주인님, docs/charms.md)
## 영웅마다 한 칸. 끼운 부적 하나의 효과만 켜져요. 숫자는 모두 원격 설정 charm_*.
var charm := ""                 # 끼운 부적 id ("" = 없음)
var charm_used := false         # 휴지 한 칸: 이미 썼는지
var charm_shield := false       # 방향제: 보호막이 지금 있는지
var charm_buff := 0.0           # 쾌변 신호: 남은 시간
var _charm_t := 0.0             # 비데·방향제 간격 시계
var _charm_signaled := false


## 능력치 부적: 끼면 판 시작부터 더해져요 (charms.gd DATA 의 fx 와 같은 값, 순환 참조를 피하려고 여기에도 둬요)
const STAT_CHARMS := {
	"toothbrush": {"area": 0.10}, "slipper": {"speed": 0.08}, "helmet": {"armor": 0.08}, "pacifier": {"xp": 0.12},
	"bell": {"cool": 0.08}, "mirror": {"crit": 0.06}, "honey": {"regen": 0.4}, "dice": {"luck": 0.15}, "crown": {"hp": 4.0, "dmg": 0.04},
}


func apply_charm(id: String) -> void:
	charm = id
	charm_used = false
	charm_shield = false
	charm_buff = 0.0
	_charm_t = 0.0
	_charm_signaled = false
	if id == "plunger":
		bonus.magnet += Remote.num("charm_magnet")
	if id == "freshener":
		charm_shield = true    # 판 시작부터 한 겹 있어요
	var stat_fx: Dictionary = STAT_CHARMS.get(id, {})    # 능력치 부적 (2026-12-13 수집)
	if not stat_fx.is_empty():
		_add_fx(stat_fx, Remote.num("charm_stat_mult"))


## 끼운 몸 색 효과 (2026-12-15). coin 은 똥전 배수에 곱해요
func apply_skin_fx(fx: Dictionary) -> void:
	for k in fx:
		if String(k) == "coin":
			coll_coin *= 1.0 + float(fx[k])
		else:
			_add_fx({k: fx[k]}, 1.0)


func charm_dmg() -> float:
	return 1.0 + Remote.num("charm_signal_up") if charm_buff > 0.0 else 1.0


## 한 번 맞는 걸 보호막이 막아요 (맞기 직전에 불러요). 막았으면 true
func _charm_block(ev: Array) -> bool:
	if charm_shield:
		charm_shield = false
		_charm_t = 0.0
		invuln = maxf(invuln, 0.4)
		ev.append({"type": "charm_pop", "pos": hero})
		return true
	return false


## 매 틱: 비데 물줄기·방향제 보호막·쾌변 신호 시간
func _charm_tick(delta: float, ev: Array) -> void:
	if charm == "":
		return
	charm_buff = maxf(charm_buff - delta, 0.0)
	match charm:
		"bidet":
			_charm_t += delta
			if _charm_t >= Remote.num("charm_bidet_cd"):
				_charm_t = 0.0
				_charm_bidet(ev)
		"freshener":
			if charm_shield:
				hp = minf(max_hp, hp + max_hp * Remote.num("charm_air_regen") * delta)
			else:
				_charm_t += delta
				if _charm_t >= Remote.num("charm_air_cd"):
					charm_shield = true
					_charm_t = 0.0
					ev.append({"type": "charm_air", "pos": hero})


func _charm_bidet(ev: Array) -> void:
	var dir := facing.normalized() if facing.length() > 0.01 else Vector2.RIGHT
	var length := Remote.num("charm_bidet_len")
	var half := 150.0
	var n := 0
	for e in enemies:
		var rel: Vector2 = e.pos - hero
		var along := rel.dot(dir)
		if along < 0.0 or along > length + e.radius:
			continue
		if absf(rel.dot(dir.orthogonal())) > half + e.radius:
			continue
		n += 1
		_slow(e, Remote.num("charm_bidet_slow"), Remote.num("charm_bidet_slow_sec"))
		if not e.boss:
			_push(e, dir * Remote.num("charm_bidet_push"))
	ev.append({"type": "charm_bidet", "pos": hero, "dir": dir, "len": length, "hits": n})


## 휴지 한 칸: 쓰러질 때 한 번 일어나요 (tick 끝에서 불러요)
func _charm_rescue(ev: Array) -> void:
	if charm != "tissue" or charm_used or hp > 0.0:
		return
	charm_used = true
	hp = max_hp * Remote.num("charm_tissue_hp")
	invuln = maxf(invuln, Remote.num("charm_tissue_invuln"))
	var r := Remote.num("charm_tissue_r")
	for e in enemies:
		var to: Vector2 = e.pos - hero
		if to.length() < r:
			var d := to.normalized() if to.length() > 0.01 else Vector2.UP
			if e.boss:
				e.pos = hero + d * (r * 0.5 + e.radius)
			else:
				_push(e, d * KNOCK_MAX)
	ev.append({"type": "charm_tissue", "pos": hero, "radius": r})


## 폭풍이 시작될 때 쾌변 신호가 터져요
func _charm_storm(stage: int, ev: Array) -> void:
	if charm == "signal" and not _charm_signaled and stage >= int(Remote.num("charm_signal_stage")):
		_charm_signaled = true
		charm_buff = Remote.num("charm_signal_sec")
		ev.append({"type": "charm_signal", "pos": hero, "sec": charm_buff})


# ------------------------------------------------------------------ 룬 (2026-11-30, docs/rune-system.md)
## 끼운 룬 효과: {스킬 id: {split, pierce, slow, slow_t, echo, giant, chain, magnet, freeze, freeze_t, dmg, cool}}
var rune_fx := {}
## 이번 판 룬: 판을 시작할 때 정해 두고(scenes/survivor/runes.gd plan_run), 들고 있는 적을 물리치면 떨어져요
var rune_plan: Array = []
## 옷 드랍 (2026-12-06 주인님 "똥전 말고 드랍으로만"): 옷장 옷은 보스를 물리치면 가끔 떨어져요.
## 살 수 없고, 아직 못 가진 이 영웅의 옷만 나와요 (그래서 같은 옷이 또 나오지 않아요).
## 옷값(cost)으로 나오는 곳이 나뉘어요: 450 이하 = 중간 보스, 451~600 = 대마왕·드래곤, 601 이상 = 무대 6번부터 마지막 보스.
var outfit_dups: Dictionary = {}    # 전설 옷 겹침 횟수 (survivor.gd가 채워요, 끝까지 모은 옷은 더 안 나와요)
var outfit_pool_other: Array = []    # 다른 영웅의 못 가진 옷 (확률 outfit_other_p로 대신 떨어져요, 2026-12-15)
var outfit_pool: Array = []      # 이 영웅이 아직 못 가진 옷 id (survivor.gd가 판 시작 때 채워요)
var outfit_drop_fx: Array = []   # 옷 상자가 막 떨어진 곳 {pos, grade} (survivor.gd가 가져가 연출해요)
var outfit_new: Array = []       # 이번에 떨어진 옷 (survivor.gd가 가져가 저장하고 알려요)
const ITEM_KINDS_EATEN := ["heal", "magnet", "bread", "rocket", "atkbean", "defbean"]
var eaten := {}                  # 이번 판에 먹은 일반 아이템 {종류: 개수} (결과 창 아이템 칸)
var outfits_got: Array = []      # 이번 판에 얻은 옷 (결과 창에 보여 줘요)
const OUTFIT_FIRST_HIGH_STAGE := 5    # 무대 6번(index 5)부터 비싼 옷도 나와요
var runes_got: Array = []        # 이번 판에 주운 룬 (판이 끝나면 주머니에 넣어요. 진 판도 가져가요)
var _rune_busy := false          # 룬이 만든 피해는 다시 룬을 부르지 않아요
var _rune_cd := {}
var _echoes: Array = []
var _from_shot := false
const RUNE_BOLT_SPEED := 560.0


func apply_runes(fx: Dictionary) -> void:
	rune_fx = fx.duplicate(true)


func _rune(sid: String, k: String) -> float:
	var fx = rune_fx.get(sid)
	if fx == null:
		return 0.0
	return float(fx.get(k, 0.0))


## 지금 스킬의 공격 범위 (거대 룬이면 커져요)
func _ar() -> float:
	var g := _rune(_src, "giant")
	return bonus.area * (g if g > 0.0 else 1.0) * (1.0 + muscle * 0.5) * (1.0 + STAR3_AREA if int(skill_star.get(_src, 0)) >= 3 else 1.0)    # 근육은 범위엔 절반만 (최대 +10%)


func _rune_ready(key: String, gap: float) -> bool:
	if time < float(_rune_cd.get(key, -1.0)):
		return false
	_rune_cd[key] = time + gap
	return true


## 새로 나간 날아가는 것에 룬을 입혀요: 관통은 더 뚫고, 갈래는 부채꼴로 여러 개
func _rune_shots() -> void:
	var add: Array = []
	for sh in shots:
		if sh.has("rn"):
			continue
		sh.rn = true
		var sid := String(sh.get("src", ""))
		if not rune_fx.has(sid):
			continue
		var pc := int(_rune(sid, "pierce"))
		if pc > 0:
			sh.pierce = int(sh.pierce) + pc
		var n := int(_rune(sid, "split"))
		if n > 1 and shots.size() + add.size() < 420:
			sh.dmg = float(sh.dmg) * SPLIT_HIT
			for k in range(1, n):
				var c: Dictionary = sh.duplicate(true)
				c.hit = {}
				var a := (k + 1) / 2 * 0.24 * (1.0 if k % 2 == 1 else -1.0)
				if c.has("vel"):
					c.vel = (c.vel as Vector2).rotated(a)
				if c.has("dir"):
					c.dir = (c.dir as Vector2).rotated(a)
				if c.has("sid"):
					_next_id += 1
					c.sid = _next_id
				add.append(c)
	shots.append_array(add)
const SPLIT_HIT := 0.8


## 룬을 낀 스킬로 적을 때렸을 때
func _rune_on_hit(e: Dictionary, amount: float, ev: Array, sid: String) -> void:
	var fx: Dictionary = rune_fx[sid]
	_rune_busy = true
	var keep_src := _src
	_src = sid
	# 끈적: 느려져요
	if fx.has("slow"):
		_slow(e, 1.0 - float(fx.slow), float(fx.get("slow_t", 2.0)))
	# 꽁꽁: 가끔 얼어요
	if fx.has("freeze") and rng.randf() < float(fx.freeze):
		_slow(e, 0.0, float(fx.get("freeze_t", 1.0)))
		ev.append({"type": "ice_hit", "pos": e.pos, "evo": false})
	# 메아리: 조금 뒤 한 번 더
	if fx.has("echo") and _echoes.size() < 80:
		_echoes.append({"id": e.id, "t": 0.45, "amt": amount * float(fx.echo), "src": sid})
	# 갈래 (날아가지 않는 스킬): 맞은 곳에서 룬 조각이 다른 적에게 갈라져 날아가요
	if fx.has("split") and not _from_shot and _rune_ready(sid + "/split", 0.7):
		var n := int(fx.split) - 1
		for k in n:
			var t := _nearest_from(e.pos, 420.0, k, e.id)
			var dir: Vector2 = Vector2.from_angle(rng.randf() * TAU) if t.is_empty() else (t.pos - e.pos).normalized()
			shots.append({"kind": "marble", "pos": e.pos, "vel": dir * RUNE_BOLT_SPEED, "life": 0.9, "r": 13.0, "dmg": amount * SPLIT_HIT,
				"pierce": 1, "hit": {e.id: true}, "freeze": 1.0, "color": Color(1, 0.85, 0.35), "src": sid, "rn": true, "word": "슝!"})
	# 관통 (날아가지 않는 스킬): 맞은 적 뒤의 적도 아파요
	if fx.has("pierce") and not _from_shot and _rune_ready(sid + "/pierce", 0.3):
		var back: Vector2 = (e.pos - hero).normalized()
		var left := int(fx.pierce)
		for o in enemies:
			if left <= 0:
				break
			if o == e or o.hp <= 0.0:
				continue
			var to: Vector2 = o.pos - e.pos
			if to.length() < 170.0 and to.dot(back) > 0.0:
				damage(o, amount * 0.6, ev)
				left -= 1
	# 연쇄: 가까운 적에게 번개처럼 튀어요
	if fx.has("chain") and _rune_ready(sid + "/chain", 0.35):
		var pts: Array = [e.pos]
		var hit := {e.id: true}
		var cur: Dictionary = e
		for k in int(fx.chain):
			var nx := {}
			var best := 230.0
			for o in enemies:
				if o.hp > 0.0 and not hit.has(o.id):
					var d: float = (o.pos - cur.pos).length()
					if d < best:
						best = d
						nx = o
			if nx.is_empty():
				break
			hit[nx.id] = true
			damage(nx, amount * 0.5, ev)
			pts.append(nx.pos)
			cur = nx
		if pts.size() > 1:
			ev.append({"type": "zap", "points": pts})
	# 자석: 둘레 적을 맞은 곳으로 끌어당겨요
	if fx.has("magnet") and _rune_ready(sid + "/magnet", 0.5):
		for o in enemies:
			if o != e and not o.boss and (o.pos - e.pos).length() < 190.0:
				var pull: Vector2 = e.pos - o.pos
				o.pos += pull.limit_length(float(fx.magnet))
		ev.append({"type": "pull", "pos": e.pos})
	_src = keep_src
	_rune_busy = false


func _nearest_from(at: Vector2, max_dist: float, skip: int, not_id: int) -> Dictionary:
	var list: Array = []
	for o in enemies:
		if o.hp > 0.0 and o.id != not_id and (o.pos - at).length() < max_dist:
			list.append(o)
	if list.is_empty():
		return {}
	list.sort_custom(func(a, b): return (a.pos - at).length() < (b.pos - at).length())
	return list[skip % list.size()]


func _rune_tick(delta: float, ev: Array) -> void:
	if _echoes.is_empty():
		return
	_rune_busy = true
	var keep := _src
	for ec in _echoes.duplicate():
		ec.t -= delta
		if ec.t > 0.0:
			continue
		_echoes.erase(ec)
		var e := _enemy_by_id(int(ec.id))
		if e.is_empty() or e.hp <= 0.0:
			continue
		_src = String(ec.src)
		damage(e, float(ec.amt), ev)
		ev.append({"type": "echo", "pos": e.pos})
	_src = keep
	_rune_busy = false


## 옷 등급 (룬처럼 5단계, 옷값으로 나눠요): 0 일반 · 1 고급 · 2 희귀 · 3 영웅 · 4 전설
const OUTFIT_GRADES := [
	{"name": "일반", "color": Color(0.62, 0.62, 0.66), "from": "중간 보스"},
	{"name": "고급", "color": Color(0.35, 0.78, 0.38), "from": "중간 보스"},
	{"name": "희귀", "color": Color(0.32, 0.58, 1.0), "from": "마지막 보스"},
	{"name": "영웅", "color": Color(0.7, 0.4, 0.95), "from": "마지막 보스"},
	{"name": "전설", "color": Color(1.0, 0.74, 0.15), "from": "무대 6부터 마지막 보스"},
]


static func outfit_grade(id: String) -> int:
	var c := int(EQUIP[id].cost)
	if c <= 350:
		return 0
	if c <= 450:
		return 1
	if c <= 600:
		return 2
	return 3 if c <= 800 else 4


## 옷 강화 (2026-12-06 주인님 "옷장 옷들도 강화 가능하게") [제안]
## 등급이 높을수록 많이 키워요: 일반 5 · 고급 6 · 희귀 7 · 영웅 8 · 전설 10단계. 한 단계마다 처음 능력의 +12%(원격 outfit_up_gain).
const OUTFIT_MAX_LV := [5, 6, 7, 8, 10]
const OUTFIT_UP_BASE := [60, 80, 100, 120, 150]    # 한 단계 값 = 이 숫자 × (지금 단계+1) × 원격 outfit_up_cost


static func outfit_max_lv(id: String) -> int:
	return int(OUTFIT_MAX_LV[outfit_grade(id)])


## 지금 단계에서 다음 단계로 가는 똥전 (끝이면 0)
static func outfit_up_cost(id: String, lv: int) -> int:
	if lv >= outfit_max_lv(id):
		return 0
	return roundi(float(OUTFIT_UP_BASE[outfit_grade(id)]) * float(lv + 1) * Remote.num("outfit_up_cost") * Remote.num("upgrade_cost_mult"))


## 강화 단계가 lv일 때 능력치에 곱하는 수 (0단계 = 1.0)
## 같은 옷을 또 얻으면 ★이 늘어요 (원격 outfit_legend_dup_max 번까지, 기본은 전설만 outfit_dup_min_grade 4). ★1 그 옷 능력 +10%, ★2 줍는 범위, ★3 경험치, ★4 한 판 한 번 부활, ★5 세트 한 단계 위
static func dup_max(id: String) -> int:
	return int(Remote.num("outfit_legend_dup_max")) * int(Remote.num("outfit_star_tiers")) if EQUIP.has(id) and outfit_grade(id) >= int(Remote.num("outfit_dup_min_grade")) else 0


static func legend_dup_max(id: String) -> int:    # 옛 이름
	return dup_max(id)


static func outfit_mult(lv: int) -> float:
	return 1.0 + Remote.num("outfit_up_gain") * float(lv)


## 옷 설명 글을 단계에 맞게 (숫자만 키워요: "방어력 +5%" -> "방어력 +6%")
static func outfit_desc(id: String, lv: int) -> String:
	var fx: Dictionary = equip_fx(id)
	var names := {"hp": "체력", "hp_flat": "체력", "crit": "크리티컬", "speed": "이동 속도", "armor": "방어력", "dmg": "공격력", "area": "공격 범위", "xp": "경험치", "magnet": "줍는 거리", "cool": "공격 속도", "luck": "행운", "regen": "체력 회복"}
	var parts: Array = []
	var m := outfit_mult(lv)
	for k in fx:
		var v := float(fx[k]) * m
		var nm := String(names.get(String(k), String(k)))
		if String(k) == "hp":
			parts.append("%s +%s%%" % [nm, _trim(v)])
		elif String(k) == "hp_flat":
			parts.append("%s +%s" % [nm, _trim(v)])
		elif String(k) == "regen":
			parts.append("%s +%s/초" % [nm, _trim(v)])
		else:
			parts.append("%s +%s%%" % [nm, _trim(v * 100.0)])
	return ", ".join(parts)


## 고정 숫자 능력치(체력 회복·고정 체력)는 등급이 정해요 (2026-12-15 오빠 "목걸이 전설과 일반이 똑같네") [제안]
## 등급 0 일반 · 1 고급 · 2 희귀 · 3 영웅 · 4 전설
const FLAT_REGEN := [0.15, 0.25, 0.35, 0.5, 0.7]
const FLAT_HP := [5.0, 8.0, 12.0, 16.0, 22.0]


static func equip_fx(id: String) -> Dictionary:
	var out: Dictionary = {}
	var g := outfit_grade(id)
	for k in EQUIP[id].fx:
		var v := float(EQUIP[id].fx[k])
		if String(k) == "regen":
			v = FLAT_REGEN[g]
		elif String(k) == "hp_flat":
			v = FLAT_HP[g]
		out[k] = v
	return out


static func _trim(v: float) -> String:
	var r := snappedf(v, 0.1)
	return str(int(r)) if is_equal_approx(r, round(r)) else "%.1f" % r


## 옷이 나오는 곳: "mid" 중간 보스(일반·고급), "final" 마지막 보스(희귀·영웅), "high" 무대 6번부터 마지막 보스(전설)
static func outfit_source(id: String) -> String:
	if is_theme_outfit(id):    # 무대 전용 옷: 그 무대 마지막 보스
		return "t%d" % int(EQUIP[id].tstage)
	if is_hell_outfit(id):    # 지옥 전용: 모자·장갑·신발은 중간 보스, 갑옷·목걸이는 마지막 보스
		return "hell_mid" if int(EQUIP[id].cost) <= 1100 else "hell_final"
	if is_hard_outfit(id):    # 어려움 전용: 모자·장갑·신발은 중간 보스, 갑옷·목걸이는 마지막 보스
		return "hard_mid" if outfit_grade(id) <= 3 else "hard_final"
	var g := outfit_grade(id)
	if g <= 1:
		return "mid"
	return "final" if g <= 3 else "high"


static func is_theme_outfit(id: String) -> bool:
	return EQUIP.has(id) and EQUIP[id].has("tstage")


static func is_hell_outfit(id: String) -> bool:
	return EQUIP.has(id) and bool(EQUIP[id].get("hell", false))


static func is_hard_outfit(id: String) -> bool:
	return EQUIP.has(id) and bool(EQUIP[id].get("hard", false))


static func outfit_source_text(id: String) -> String:
	if is_theme_outfit(id):
		return "%s 마지막 보스" % String(STAGES[int(EQUIP[id].tstage)].name)
	if is_hell_outfit(id):
		return "지옥의 " + ("중간 보스" if outfit_source(id) == "hell_mid" else "마지막 보스")
	if is_hard_outfit(id):
		return "어려움의 " + ("중간 보스" if outfit_source(id) == "hard_mid" else "마지막 보스")
	return String(OUTFIT_GRADES[outfit_grade(id)].from)


## 보스를 물리치면 그 보스에서 나오는 옷 중 하나가 확률로 떨어져요 (확률은 원격 설정 outfit_p_*)
func _skin_drop(e: Dictionary) -> void:
	if raid or not e.boss or not Skins.on():
		return
	var src := "mid" if e.kind != "demon" else ("high" if stage >= OUTFIT_FIRST_HIGH_STAGE else "final")
	var got := Skins.roll(src, skin_have + skins_got, rng)
	if got != "":
		skins_got.append(got)


func _outfit_drop(e: Dictionary) -> void:
	_skin_drop(e)    # 똥 모양 스킨 (2026-12-13 수집): 옷과 따로 굴려요
	if raid or not e.boss or (outfit_pool.is_empty() and outfit_pool_other.is_empty()):
		return
	var want: Array = ["mid"] if e.kind != "demon" else ["final"]
	var p := Remote.num("outfit_p_mid") if e.kind != "demon" else Remote.num("outfit_p_final")
	if e.kind == "demon" and stage >= OUTFIT_FIRST_HIGH_STAGE:
		want.append("high")
		p = Remote.num("outfit_p_high")
	_outfit_roll(e, want, p)
	if e.kind == "demon":    # 무대 전용 옷 (2026-12-13 수집): 이 무대 마지막 보스에서만
		_outfit_roll(e, ["t%d" % stage], Remote.num("outfit_p_theme"))
	if hell:    # 지옥 전용 옷 (2026-12-15): 지옥에서만 풀에 들어와요
		_outfit_roll(e, ["hell_mid"] if e.kind != "demon" else ["hell_final"], Remote.num("outfit_p_hell_mid") if e.kind != "demon" else Remote.num("outfit_p_hell_final"))
	if hard:    # 어려움 전용 옷은 따로 굴려요 (일반 난이도·레이드에서는 풀에 없어요)
		_outfit_roll(e, ["hard_mid"] if e.kind != "demon" else ["hard_final"], Remote.num("outfit_p_hard_mid") if e.kind != "demon" else Remote.num("outfit_p_hard_final"))


func _outfit_cands(pool: Array, want: Array) -> Array:
	var cand: Array = []
	for id in pool:
		if outfit_dups.has(String(id)) and int(outfit_dups[String(id)]) >= legend_dup_max(String(id)):
			continue    # 이미 겹침 끝까지 모은 전설 옷은 더 안 나와요
		if want.has(outfit_source(String(id))) and (hard or not is_hard_outfit(String(id))) and (hell or not is_hell_outfit(String(id))):
			cand.append(id)
	return cand


func _outfit_roll(e: Dictionary, want: Array, p: float) -> void:
	var own := _outfit_cands(outfit_pool, want)
	var other := _outfit_cands(outfit_pool_other, want)
	var cand: Array = own
	if not other.is_empty() and (own.is_empty() or rng.randf() < Remote.num("outfit_other_p")):    # 다른 영웅 옷도 가끔 떨어져요
		cand = other
	if cand.is_empty():
		return
	var pick: String = String(cand[rng.randi() % cand.size()])
	if outfit_dups.has(pick):    # 이미 가진 전설 옷(별 모으는 중)은 더 잘 나와요
		p *= Remote.num("outfit_star_drop_mult")
	if rng.randf() >= minf(p * hard_mult("hard_drop_mult"), 1.0):
		return
	outfit_pool.erase(pick)    # 한 판에 같은 옷은 한 번만
	outfit_pool_other.erase(pick)
	outfit_drop_fx.append({"pos": e.pos + Vector2(0, 24), "grade": outfit_grade(pick)})
	items.append({"kind": "outfit", "oid": pick, "pos": e.pos + Vector2(0, 24), "age": 0.0})    # 땅에 떨어져요. 주워야 옷장에 들어가요


## 룬을 들고 있던 적이 쓰러지면 룬이 떨어져요
func _rune_drop(e: Dictionary) -> void:
	for r in rune_plan:
		if r.done:
			continue
		var go := false
		match String(r.carrier):
			"enemy":
				go = not e.boss and kills >= int(r.at_kills)
			"mid":
				go = e.boss and e.kind != "demon"
			"demon":
				go = e.kind == "demon"
		if go:
			r.done = true
			items.append({"kind": "rune", "rid": String(r.rid), "pos": e.pos + Vector2(0, -24), "age": 0.0})
