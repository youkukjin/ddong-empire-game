extends RefCounted
## 룬 시스템 (2026-11-30 주인님: "다 테스트해보자" → 비공개 테스트 중에 넣음. 기획: docs/rune-system.md)
##  - 등급 5개: 일반·고급·희귀·영웅·전설. 확률은 원격 설정(config/remote_config.json)에서 바꿔요.
##  - 룬은 서바이버 판에서 적이 떨어뜨린 것을 주워야만 얻어요. 돈이나 광고로는 절대 팔지 않아요.
##  - 같은 룬, 같은 등급 3개 → 한 등급 위 1개 (영웅까지만). 전설은 합쳐서 못 만들어요.
##  - 스킬마다 룬 칸 3개, 그 스킬 강화 Lv10·30·50에 하나씩 열려요.
##
## 룬 이름(rid): 일반~영웅은 "종류:등급" (예: "split:2" = 희귀 갈래 룬), 전설은 "L:스킬:번호" (예: "L:plane:0")
## 저장: survivor 칸에 rune_<종류>_<등급> = 가진 개수, 전설은 rune_L_<스킬>_<번호>,
##       끼운 룬은 sk_rune_<캐릭터>_<스킬>_<칸> = rid

const Save := preload("res://scripts/save_data.gd")
const StarBadge := preload("res://scripts/star_badge.gd")
const Remote := preload("res://scripts/remote_config.gd")

const LEGEND := 4
const GRADES := [
	{"name": "일반", "color": Color(0.62, 0.62, 0.66), "from": "보통 적"},
	{"name": "고급", "color": Color(0.35, 0.78, 0.38), "from": "보통 적"},
	{"name": "희귀", "color": Color(0.32, 0.58, 1.0), "from": "중간 보스"},
	{"name": "영웅", "color": Color(0.7, 0.4, 0.95), "from": "중간 보스"},
	{"name": "전설", "color": Color(1.0, 0.74, 0.15), "from": "마지막 보스"},
]
## 원격 설정 칸 이름 (등급 순서)
const ODDS_KEYS := ["rune_p_common", "rune_p_uncommon", "rune_p_rare", "rune_p_epic", "rune_p_legend"]
## 2026-12-06 주인님 "10렙에 하나, 20렙에 하나", "30렙까지, 룬 3번째도": 룬 칸은 강화 Lv 10·30·50에 하나씩, 총 3칸
const SLOT_LVS := [10, 30, 50]    # 2026-12-13 주인님 "룬은 10, 30, 50에 하나씩" (이미 낀 룬이 있는 칸은 Lv가 모자라도 계속 열려 있어요)
const SLOT_COUNT := 3
const POWER_PCT := [5, 10, 15, 25, 50]    # 끼운 룬이 그 스킬 전투력에 더하는 % (등급마다)

## 일반~영웅 룬 8가지. 값은 등급 순서 [일반, 고급, 희귀, 영웅]
const KINDS := {
	"split": {"name": "갈래 룬", "short": "갈래", "desc": "하나 나가던 것이 여러 갈래로"},
	"pierce": {"name": "관통 룬", "short": "관통", "desc": "맞힌 적을 뚫고 다음 적까지"},
	"sticky": {"name": "끈적 룬", "short": "끈적", "desc": "맞은 적이 느려져요"},
	"echo": {"name": "메아리 룬", "short": "메아리", "desc": "조금 뒤 같은 공격이 한 번 더"},
	"giant": {"name": "거대 룬", "short": "거대", "desc": "공격이 커져요"},
	"chain": {"name": "연쇄 룬", "short": "연쇄", "desc": "가까운 적에게 번개처럼 튀어요"},
	"magnet": {"name": "자석 룬", "short": "자석", "desc": "둘레 적을 맞은 곳으로 끌어당겨요"},
	"frost": {"name": "꽁꽁 룬", "short": "꽁꽁", "desc": "가끔 맞은 적이 꽁꽁 얼어요"},
}
const KIND_ORDER := ["split", "pierce", "sticky", "echo", "giant", "chain", "magnet", "frost"]
const VALUES := {
	"split": [2, 3, 4, 5],
	"pierce": [1, 2, 3, 4],
	"sticky": [[0.2, 2.0], [0.3, 2.0], [0.4, 2.5], [0.5, 3.0]],
	"echo": [0.3, 0.45, 0.6, 0.8],
	"giant": [1.2, 1.4, 1.6, 1.8],
	"chain": [1, 2, 3, 4],
	"magnet": [30.0, 45.0, 60.0, 80.0],
	"frost": [[0.05, 0.5], [0.1, 0.8], [0.15, 1.2], [0.2, 1.5]],
}
## 어려움 전용 룬 (2026-12-06 주인님 "룬도", "룬 입수 난이도는 더 안 나오게") [제안]: 아이디 끝에 "!" (예: "split:2!").
## 희귀(2)·영웅(3)만. 효과 종류는 같고 수치만 한 단계 더 세요. 어려움에서만, 아주 드물게 나와요 (원격 hard_rune_p_rare/epic)
const HARD_PREFIX := ["", "", "불꽃 ", "지옥 "]
## 값은 [희귀, 영웅] 순서. 희귀 어려움 룬 = 일반 영웅 룬 수치, 영웅 어려움 룬 = 그보다 더 세요
const HARD_VALUES := {
	"split": [5, 6],
	"pierce": [4, 5],
	"sticky": [[0.5, 3.0], [0.65, 3.5]],
	"echo": [0.8, 1.0],
	"giant": [1.8, 2.1],
	"chain": [4, 6],
	"magnet": [80.0, 110.0],
	"frost": [[0.2, 1.5], [0.28, 1.8]],
}
## 지옥 전용 룬 값 (영웅 등급 하나만): 어려움 영웅 룬보다 더 세요
const HELL_VALUES := {
	"split": 8,
	"pierce": 7,
	"sticky": [0.8, 4.0],
	"echo": 1.2,
	"giant": 2.4,
	"chain": 8,
	"magnet": 140.0,
	"frost": [0.35, 2.2],
}
const SPLIT_HIT := 0.8    # 갈래 룬: 한 갈래의 피해
const LEGEND_DMG := 0.3    # 전설 룬은 모두 그 스킬 피해 +30%를 더 가져요

## 전설 룬: 스킬마다 3가지 [이름, 설명, 효과]. 효과 글자: split=갈래 수, pierce=더 뚫는 수, slow=느려짐,
## echo=메아리 피해, giant=크기 배수, chain=튀는 수, magnet=끌어당김, freeze=얼 확률, dmg=피해 더, cool=더 빨리(음수면 느리게)
const LEGENDS := {
	# 쪼꼬미
	"marbles": [["무지개 핑볼", "끝없이 튕기며 돌아다녀요", "pierce4 echo0.4"], ["왕구슬", "큰 구슬 하나가 다 꿰뚫어요", "giant1.8 pierce6"], ["구슬 분수", "작은 구슬로 와르르 갈라져요", "split5"]],
	"slingshot": [["저격 새총", "한 방이 아주 세요", "dmg2.0 giant1.2"], ["연발 새총", "작은 똥이 다닥다닥", "split4 cool0.3"], ["터지는 똥탄", "맞으면 옆 적까지 튀어요", "chain3 giant1.3"]],
	"plane": [["종이학", "끝까지 쫓아가 꿰뚫어요", "pierce3 chain2"], ["종이 폭격기", "여러 갈래로 날며 한 번 더 때려요", "echo0.6 split3"], ["돌아오는 비행기", "꽂힌 뒤 다시 날아와 때려요", "echo1.0 pierce2"]],
	"squirt": [["물바가지", "사방으로 빙글 뿌려요", "split6"], ["물풍선 총", "물풍선이 넓게 적셔요", "giant1.8 sticky0.4"], ["무지개 물줄기", "맞은 적이 느려지고 더 아파요", "sticky0.5 dmg0.6"]],
	"candy": [["롤리팝 폭탄", "터진 자리가 한 번 더 아파요", "echo0.6 sticky0.3"], ["팝콘 사탕", "작은 사탕이 톡톡 튀어요", "chain4"], ["왕왕사탕", "느리지만 크고 아주 세게 평", "giant2.0 dmg1.0 cool-0.3"]],
	"rope": [["올가미", "줄에 걸린 적을 끌어와요", "magnet90"], ["불꽃 줄넘기", "줄이 지나간 자리가 또 아파요", "echo0.8"], ["두 줄 돌리기", "줄이 하나 더 돌아요", "echo1.0 giant1.2"]],
	# 쌩쌩이
	"flies": [["설사 파리 떼", "문 적 옆으로 설사가 튀어요", "chain3"], ["왕파리", "한 번 물면 아주 세게, 미끌미끌", "dmg1.0 sticky0.4"], ["윙윙 메아리", "문 자리를 한 번 더 물어요", "echo0.7 split2"]],
	"banana": [["바나나 리모콘", "꽈당한 적이 다음 적에게 미끄러져요", "chain3"], ["황금 바나나", "껍질이 더 많이, 더 세게", "dmg0.5 split3"], ["바나나 나무", "껍질을 계속 떨궈요", "split4 cool0.3"]],
	"spray": [["설사 제트", "굵게 뿜어 쭉 뚫어요", "giant1.5 pierce3"], ["끌어당기는 물줄기", "맞은 적을 끌어와요", "magnet90"], ["설사 우물", "사방으로 콸콸", "split6"]],
	"flush": [["블랙홀 변기", "빨아들인 적을 한꺼번에 쾅", "magnet120 dmg0.6"], ["두 변기", "소용돌이가 둘", "split2 echo0.5"], ["거꾸로 변기", "빨아들인 뒤 넓게 뿜어내요", "giant1.6 echo0.6"]],
	"slide": [["설사 파도", "길이 넓어지고 세져요", "giant1.6 dmg0.5"], ["불붙는 설사길", "아픔이 두 배", "dmg1.0"], ["미끄럼 길", "밟은 적이 미끄러져 서로 부딪혀요", "sticky0.5 chain2"]],
	"plunger": [["연쇄 뚫어뻥", "적 여러 마리를 줄줄이 끌어와요", "chain4 magnet60"], ["뚫어뻥 덫", "여러 개가 날아가 꽁꽁 붙잡아요", "split3 frost0.15"], ["뚫어뻥 새총", "멀리 꿰뚫어요", "pierce4 dmg0.6"]],
	"geyser": [["분수대 길", "여러 곳에서 쭈욱 솟아요", "split5"], ["따라오는 간헐천", "더 자주, 더 크게 솟아요", "cool0.4 giant1.2"], ["하늘 설사", "솟은 설사가 다시 떨어져요", "echo1.0"]],
	# 뿌웅이
	"stink": [["연속 방귀", "뿌웅이 연달아 터져요", "echo0.6 cool0.3"], ["방귀 로켓", "더 크고 세게 터져요", "giant1.4 dmg0.6"], ["냄새 자국", "터진 자리에 냄새가 남아요", "sticky0.5 echo0.5"]],
	"mine": [["따라가는 지뢰", "둘레 적을 지뢰로 끌어와요", "magnet80 chain2"], ["연쇄 지뢰", "하나 터지면 옆 적도 펑펑", "chain4"], ["왕지뢰", "느리게 깔리지만 아주 크게 펑", "giant2.0 dmg0.8 cool-0.3"]],
	"gasball": [["풍선 새끼", "작은 풍선이 여러 개", "split4"], ["끌어당기는 풍선", "터지기 전에 적을 모아요", "magnet110"], ["방패 풍선", "커다랗게 다 뚫고 지나가요", "pierce4 giant1.3"]],
	"twister": [["따라다니는 회오리", "더 크고 자주 불어요", "giant1.4 cool0.3"], ["빨대 회오리", "적을 가운데로 빨아들여요", "magnet120"], ["쪼개지는 회오리", "여러 갈래로 나뉘어요", "split3 echo0.5"]],
	"bombard": [["줄지어 폭격", "주르륵 많이 떨어져요", "split4"], ["큰 방귀탄", "아주 크게 쾅", "giant1.9 dmg0.8"], ["유도 방귀탄", "센 적을 쫓아 튀어요", "chain3 dmg0.5"]],
	"beans": [["튀는 콩", "적에 톡톡 튀어요", "pierce3 chain1"], ["콩나무", "떨어진 콩이 다시 때려요", "echo0.8"], ["사방 콩폭탄", "둘레 전부로 와르르", "split5"]],
	# 꽁꽁이
	"snowball": [["눈사람", "맞은 적을 자주 얼려요", "frost0.3 sticky0.5"], ["터지는 눈덩이", "크게 굴러가 튀어요", "giant1.5 chain2"], ["눈덩이 행렬", "작은 눈덩이가 줄줄이", "split5"]],
	"frost": [["얼음 감옥", "얼린 적이 더 아파요", "frost0.35 dmg0.6"], ["두 번 파동", "파동이 한 번 더", "echo1.0"], ["얼음 갑옷", "더 넓게 느리게 해요", "giant1.4 sticky0.6"]],
	"icicle": [["대왕 고드름", "큰 고드름이 쾅", "giant1.8 dmg0.6"], ["고드름 울타리", "꽂힌 자리 적이 꽁꽁", "sticky0.6 frost0.2"], ["번개 고드름", "옆 적에게 얼음 번개가 튀어요", "chain4"]],
	"shard": [["돌아오는 송곳", "끝까지 갔다가 다시 때려요", "echo0.8 pierce2"], ["별빛 송곳", "작은 송곳으로 쪼개져요", "split4"], ["회전 송곳", "빙글빙글 더 자주 쏴요", "cool0.4 pierce2"]],
	"blizzard": [["눈송이 칼날", "눈송이가 칼날처럼 꿰뚫어요", "pierce5 dmg0.4"], ["큰 눈송이", "크고 느리게 돌아요", "giant2.0"], ["눈구름", "눈이 한 번 더 내리고 얼려요", "echo0.6 frost0.2"]],
	"iceway": [["미끄럼틀", "밟은 적이 주르륵 부딪혀요", "sticky0.6 chain2"], ["얼음 성벽", "넓은 빙판이 꽁꽁", "giant1.6 frost0.25"], ["빙판 스케이트", "더 자주, 더 세게", "dmg0.6 cool0.3"]],
	# 우직돌
	"boulder": [["점점 커지는 바위", "아주 커다랗게 굴러요", "giant1.8"], ["튀는 바위", "다시 튀어 와 또 때려요", "echo0.8 pierce3"], ["부서지는 바위", "작은 돌로 와르르", "split5"]],
	"quake": [["지진 길", "여러 곳이 쿵쿵쿵", "split4"], ["내 발밑 지진", "더 자주 쿵", "cool0.4 giant1.2"], ["땅 갈라지기", "적이 빠져서 꼼짝 못해요", "sticky0.6 frost0.2"]],
	"gravel": [["산탄 자갈", "한 움큼 부채꼴로", "split5"], ["물수제비 자갈", "통통 튀며 여러 번", "chain3 pierce2"], ["보석 자갈", "더 아프고 한 번 더", "dmg0.6 echo0.4"]],
	"stomp": [["거인의 한 발", "느리지만 아주 큰 쿵쾅", "giant1.8 dmg0.6 cool-0.3"], ["연속 발구르기", "쿵쾅쿵쾅 또 쿵쾅", "echo1.0 cool0.2"], ["튀어 오르기", "넓게 내려찍어 꽁꽁", "giant1.4 frost0.2"]],
	"spikes": [["돌가시 원", "여러 곳에 솟아요", "split4"], ["남는 돌가시", "솟은 자리가 또 아파요", "sticky0.6 echo0.5"], ["쫓아가는 돌가시", "적을 끌어와 튀어요", "chain3 magnet60"]],
	"meteor": [["작은 운석들", "운석이 여러 개", "split5"], ["불타는 자국", "떨어진 자리가 또 아파요", "echo1.0"], ["왕운석", "화면만 한 운석 쾅", "giant2.0 dmg1.0"]],
	# 똥연
	"saber": [["빛 칼날 부채", "칼날이 세 갈래로 날아가요", "split3 pierce3"], ["연속 베기", "한 번 더 휙", "echo1.0 cool0.2"], ["큰 광선검", "더 크고 세게", "giant1.5 dmg0.6"]],
	"ufo": [["UFO 편대", "UFO가 여러 대", "split4"], ["오래 남는 광선", "내려온 자리가 또 아파요", "echo1.0 sticky0.4"], ["큰 접시", "더 넓게 쏴요", "giant1.8 dmg0.6"]],
	"satellite": [["넓은 궤도", "더 멀리 돌아요", "giant1.5"], ["꼬마 혜성", "한 번 맞으면 아주 세게", "dmg1.0 sticky0.4"], ["별빛 메아리", "맞힌 자리를 한 번 더", "echo0.7 split2"]],
	"stardust": [["별가루 폭죽", "사방으로 퍼져요", "split6"], ["꿰뚫는 별", "별이 여러 마리를 꿰뚫어요", "pierce3 dmg0.5"], ["별 메아리", "한 번 더 쏴요", "echo1.0 cool0.2"]],
	"psychic": [["큰 파동", "더 넓게 퍼져요", "giant1.7"], ["두 번 파동", "한 번 더 찌릿", "echo1.0 cool0.2"], ["얼어붙는 생각", "맞은 적이 더 오래 멈춰요", "sticky0.6 frost0.2"]],
	"gravity": [["커다란 구슬", "더 넓게 끌어당겨요", "giant1.7"], ["구슬 둘", "구슬이 여러 개", "split3"], ["남는 중력", "자리가 또 아파요", "echo1.0 sticky0.4"]],
	# 똥건
	"headbutt": [["돌머리", "더 넓게 쾅! 더 세게", "giant1.4 dmg0.6"], ["연속 박치기", "쾅쾅 한 번 더", "echo1.0 cool0.2"], ["별이 번쩍", "맞은 적이 잠깐 멈춰요", "sticky0.6 frost0.2"]],
	"tackle": [["여러 갈래 돌진", "세 갈래로 쓸어요", "split3"], ["길게 쓸기", "더 멀리까지", "giant1.5 pierce3"], ["메아리 돌진", "한 번 더 쓸어요", "echo0.8"]],
	"pushup": [["거인의 팔굽혀", "아주 크게 쿵", "giant1.8 dmg0.6 cool-0.3"], ["연속 쿵", "쿵쿵 또 쿵", "echo1.0 cool0.2"], ["땅 갈라짐", "적이 꼼짝 못해요", "sticky0.6 frost0.2"]],
	"barbell": [["쌍아령", "한 번에 여러 개 날려요", "split3"], ["관통 아령", "여러 마리를 꿰뚫어요", "pierce3 dmg0.4"], ["메아리 아령", "한 번 더 날아가요", "echo0.6"]],
	"dungfly": [["파리 떼 확장", "더 멀리 돌아요", "giant1.5"], ["왕파리", "한 번 물면 아주 세게", "dmg1.0 sticky0.4"], ["윙윙 메아리", "문 자리를 한 번 더", "echo0.7 split2"]],
	"mob": [["넓은 응원", "무리가 더 넓게", "giant1.8"], ["여러 무리", "여러 곳에 서요", "split4"], ["남는 응원", "자리가 또 아파요", "echo1.0 sticky0.4"]],
	"musclearmor": [["튕겨 내기", "더 세게 튕겨요", "giant1.5 dmg0.6"], ["가시 근육", "더 자주 찔러요", "cool0.4"], ["메아리 갑옷", "한 번 더", "echo0.8"]],
	# 금똥왕
	"sword": [["검기", "빛 칼날이 날아가 꿰뚫어요", "split3 pierce3"], ["회전 베기", "크게 한 번 더 베어요", "giant1.5 echo0.5"], ["두 자루 검", "두 번씩 베어요", "echo1.0"]],
	"chain": [["늘어나는 사슬", "철퇴가 크게 돌아요", "giant1.8"], ["철퇴 던지기", "철퇴가 여러 갈래로 날아가요", "split3"], ["불꽃 철퇴", "지나간 자리가 또 아파요", "echo0.6 sticky0.3"]],
	"fist": [["로켓 주먹", "주먹이 날아가 꿰뚫어요", "split3 pierce3"], ["연타 주먹", "쾅이 연달아", "echo1.0 cool0.2"], ["하늘 주먹", "하늘에서 큰 주먹이 쾅", "giant1.8 dmg0.6"]],
	"bomb": [["분열 폭탄", "작은 폭탄으로 갈라져요", "split4"], ["시한 폭탄", "늦게 터지지만 아주 크게", "giant2.0 dmg1.0 cool-0.3"], ["통통 폭탄", "튀며 또 터져요", "echo0.8 chain1"]],
	"beam": [["굴절 광선", "맞으면 꺾여 다음 적으로", "chain4"], ["두 갈래 광선", "광선이 여러 줄", "split2 dmg0.3"], ["따라가는 광선", "더 자주 쏘고 적을 모아요", "cool0.4 magnet60"]],
	"lightning": [["연쇄 번개", "번개가 여러 마리로 튀어요", "chain4"], ["번개 구름", "더 자주, 한 번 더", "cool0.4 echo0.5"], ["대번개", "아주 크고 세게 번쩍", "giant1.8 dmg0.8"]],
}


# ------------------------------------------------------------------ 이름과 모양

static func is_hard(rid: String) -> bool:
	return rid.ends_with("!") or rid.ends_with("@")


## 지옥 전용 룬 (2026-12-13 [제안]): 아이디 끝에 "@" (예: "split:3@"). 영웅(3)만, 어려움 전용 룬보다 한 단계 더 세요
static func is_hell(rid: String) -> bool:
	return rid.ends_with("@")


static func grade_of(rid: String) -> int:
	if rid.begins_with("L:"):
		return LEGEND
	return int(rid.trim_suffix("!").trim_suffix("@").get_slice(":", 1))


static func kind_of(rid: String) -> String:
	return rid.get_slice(":", 0)


static func legend_skill(rid: String) -> String:
	return rid.get_slice(":", 1) if rid.begins_with("L:") else ""


static func color_of(rid: String) -> Color:
	return GRADES[grade_of(rid)].color


static func grade_name(rid: String) -> String:
	return String(GRADES[grade_of(rid)].name)


static func _legend(rid: String) -> Array:
	return LEGENDS[rid.get_slice(":", 1)][int(rid.get_slice(":", 2))]


static func name_of(rid: String) -> String:
	if rid.begins_with("L:"):
		return String(_legend(rid)[0])
	return _prefix(rid) + String(KINDS[kind_of(rid)].name)


static func short_of(rid: String) -> String:
	if rid.begins_with("L:"):
		return String(_legend(rid)[0])
	return _prefix(rid) + String(KINDS[kind_of(rid)].short)


static func _prefix(rid: String) -> String:
	if is_hell(rid):
		return "마계 "
	return HARD_PREFIX[grade_of(rid)] if is_hard(rid) else ""


## 끼우면 어떻게 바뀌는지 한 줄
static func desc_of(rid: String) -> String:
	if rid.begins_with("L:"):
		return String(_legend(rid)[1]) + " (" + _fx_text(fx_of(rid)) + ")"
	if is_hard(rid):
		return String(KINDS[kind_of(rid)].desc) + ": " + _fx_text(fx_of(rid)) + (" (지옥 전용)" if is_hell(rid) else " (어려움 전용)")
	return String(KINDS[kind_of(rid)].desc) + ": " + value_text(kind_of(rid), grade_of(rid))


static func value_text(kind: String, g: int) -> String:
	var v = scaled(kind, VALUES[kind][g])
	match kind:
		"split":
			return "%d갈래, 한 갈래 피해 %d%%" % [v, roundi(SPLIT_HIT * 100)]
		"pierce":
			return "%d마리 더" % v
		"sticky":
			return "%d%% 느림 %s초" % [roundi(v[0] * 100), _sec(v[1])]
		"echo":
			return "피해 %d%%" % roundi(v * 100)
		"giant":
			return "%s배" % _sec(v)
		"chain":
			return "%d번 튀어요" % v
		"magnet":
			return ["약하게", "조금 약하게", "조금 세게", "세게"][g]
		"frost":
			return "%d%%로 %s초" % [roundi(v[0] * 100), _sec(v[1])]
	return ""


static func _sec(v: float) -> String:
	return str(snappedf(v, 0.1)).trim_suffix(".0")


## 룬 하나의 효과 (survivor_rules 가 읽는 모양)
## 전설 룬 별 (2026-12-15 오빠 "같은거먹음 레벨업", "전설 룬도 같은 방법으로"): 같은 전설 룬을 또 얻을 때마다 별 +1.
## 5개까지 노란 별, 그 뒤 보라 별, 무지개 별 (원격 rune_star_tiers 단계). 효과는 룬 종류(첫 효과)마다 달라요 [제안]
## a = 별마다 더해지는 작은 효과, b = ★3·★5(그리고 단계마다 5번째)에서 더해지는 큰 효과, t = 새 단계 첫 별에서 더해지는 효과
const STAR_FX := {
	"split": {"a": {"dmg": 0.03}, "b": {"split": 1.0}, "t": [{"dmg": 0.08}, {"split": 1.0}]},
	"pierce": {"a": {"dmg": 0.03}, "b": {"pierce": 1.0}, "t": [{"dmg": 0.08}, {"pierce": 2.0}]},
	"sticky": {"a": {"dmg": 0.03}, "b": {"slow": 0.05}, "t": [{"dmg": 0.08}, {"slow": 0.10}]},
	"echo": {"a": {"dmg": 0.03}, "b": {"echo": 0.10}, "t": [{"dmg": 0.08}, {"echo": 0.20}]},
	"giant": {"a": {"dmg": 0.03}, "b": {"giant": 1.05}, "t": [{"dmg": 0.08}, {"giant": 1.10}]},
	"chain": {"a": {"dmg": 0.03}, "b": {"chain": 1.0}, "t": [{"dmg": 0.08}, {"chain": 2.0}]},
	"magnet": {"a": {"dmg": 0.03}, "b": {"cool": 0.03}, "t": [{"dmg": 0.08}, {"cool": 0.06}]},
	"frost": {"a": {"dmg": 0.03}, "b": {"freeze": 0.05}, "t": [{"dmg": 0.08}, {"freeze": 0.10}]},
	"dmg": {"a": {"dmg": 0.04}, "b": {"cool": 0.03}, "t": [{"dmg": 0.10}, {"cool": 0.06}]},
	"cool": {"a": {"dmg": 0.03}, "b": {"cool": 0.03}, "t": [{"dmg": 0.08}, {"cool": 0.06}]},
}


static func legend_max_stars() -> int:
	return 5 * int(Remote.num("rune_star_tiers"))


## 지금 별 개수 (처음 얻으면 0, 또 얻을 때마다 +1)
static func legend_stars(rid: String) -> int:
	if not rid.begins_with("L:"):
		return 0
	return clampi(count(rid) - 1, 0, legend_max_stars())


## 이 룬 종류(첫 효과)
static func star_kind(rid: String) -> String:
	var tok := String(_legend(rid)[2]).split(" ", false)[0]
	var k := ""
	for ch in tok:
		if ch >= "0" and ch <= "9" or ch == "-":
			break
		k += ch
	return "sticky" if k == "sticky" else ("frost" if k == "freeze" or k == "frost" else k)


## 별 효과를 fx에 더해요
static func _add_stars(rid: String, fx: Dictionary, hid := "") -> void:
	var st := legend_stars(rid)
	var def: Dictionary = STAR_FX.get(star_kind(rid), STAR_FX["dmg"])
	var base := Remote.num("rune_star_mult") * Remote.num("rune_power_mult") * StarBadge.hero_boost(hid)
	for k in st:
		var m := base * (1.0 if k < 5 else Remote.num("rune_star_tier_mult"))
		var list: Array = [def.a]
		if k % 5 == 2 or k % 5 == 4:
			list.append(def.b)
		if k >= 5 and k % 5 == 0:
			list.append(def.t[k / 5 - 1])
			m = base
		for e in list:
			for key in e:
				var v: float = float(e[key])
				if key == "giant":
					fx.giant = float(fx.get("giant", 1.0)) * (1.0 + (v - 1.0) * m)
				elif key == "split" or key == "pierce" or key == "chain":
					fx[key] = float(fx.get(key, 0.0)) + v    # 갈래·뚫기·튀기는 정수로 늘어요
				else:
					fx[key] = float(fx.get(key, 0.0)) + v * m
				if key == "slow" and not fx.has("slow_t"):
					fx.slow_t = 2.5
				if key == "freeze" and not fx.has("freeze_t"):
					fx.freeze_t = 1.2


static func fx_of(rid: String, hid := "") -> Dictionary:
	var fx := {}
	if rid.begins_with("L:"):
		fx.dmg = LEGEND_DMG * Remote.num("rune_power_mult")
		for tok in String(_legend(rid)[2]).split(" ", false):
			var k := ""
			var i := 0
			while i < tok.length() and (tok[i] < "0" or tok[i] > "9") and tok[i] != "-":
				k += tok[i]
				i += 1
			var n := float(tok.substr(i))
			match k:
				"sticky":
					fx.slow = float(scaled("sticky", [n, 0.0])[0])
					fx.slow_t = 2.5
				"frost":
					fx.freeze = float(scaled("frost", [n, 0.0])[0])
					fx.freeze_t = 1.2
				"dmg":
					fx.dmg = float(fx.dmg) + n * Remote.num("rune_power_mult")
				"cool":
					fx[k] = n * Remote.num("rune_power_mult") if n > 0.0 else n    # 느려지는 대가는 그대로
				_:
					fx[k] = float(scaled(k, n))
		_add_stars(rid, fx, hid)
		return fx
	var kind := kind_of(rid)
	var g := grade_of(rid)
	var v = HELL_VALUES[kind] if is_hell(rid) else (HARD_VALUES[kind][g - 2] if is_hard(rid) else VALUES[kind][g])
	v = scaled(kind, v)
	match kind:
		"sticky":
			fx.slow = v[0]
			fx.slow_t = v[1]
		"frost":
			fx.freeze = v[0]
			fx.freeze_t = v[1]
		_:
			fx[kind] = float(v)
	return fx


## 룬 능력치 배수 (원격 rune_power_mult, 기본 0.9). 지속 시간은 그대로, 세기만 줄여요. 갈래·뚫기·튀기는 정수로 반올림(최소 split 2, 나머지 1)
static func scaled(kind: String, v):
	var m := Remote.num("rune_power_mult")
	match kind:
		"split":
			return maxi(roundi(float(v) * m), 2)
		"pierce", "chain":
			return maxi(roundi(float(v) * m), 1)
		"giant":
			return 1.0 + (float(v) - 1.0) * m
		"sticky", "frost":
			return [float(v[0]) * m, v[1]]
		_:
			return float(v) * m


static func _fx_text(fx: Dictionary) -> String:
	var out: Array = []
	for k in fx:
		var v: float = float(fx[k])
		match String(k):
			"split":
				out.append("%d갈래" % int(v))
			"pierce":
				out.append("%d마리 더 뚫음" % int(v))
			"slow":
				out.append("%d%% 느림" % roundi(v * 100))
			"echo":
				out.append("메아리 %d%%" % roundi(v * 100))
			"giant":
				out.append("크기 %s배" % _sec(v))
			"chain":
				out.append("%d번 튐" % int(v))
			"magnet":
				out.append("끌어당김")
			"freeze":
				out.append("%d%% 꽁꽁" % roundi(v * 100))
			"dmg":
				out.append("피해 +%d%%" % roundi(v * 100))
			"cool":
				out.append("공격 속도 +%d%%" % roundi(v * 100) if v > 0 else "느리게 쏨")
	return ", ".join(out)


## 여러 룬 효과를 합쳐요 (같은 스킬에 두 개를 끼웠을 때)
static func merge_fx(list: Array) -> Dictionary:
	var out := {}
	for fx in list:
		for k in fx:
			var v: float = float(fx[k])
			match String(k):
				"giant":
					out[k] = float(out.get(k, 1.0)) * v
				"slow", "freeze":
					out[k] = maxf(float(out.get(k, 0.0)), v)
				"slow_t", "freeze_t":
					out[k] = maxf(float(out.get(k, 0.0)), v)
				_:
					out[k] = float(out.get(k, 0.0)) + v
	return out


# ------------------------------------------------------------------ 확률 (원격 설정)

static func enabled() -> bool:
	return Remote.on("runes")


## 등급별 확률. 전설은 무대마다 달라요 (stage: 0 = 무대 1)
static func odds(stage := 0) -> Array:
	var out: Array = []
	for k in ODDS_KEYS:
		out.append(Remote.num(k))
	out[LEGEND] = legend_odds(stage)
	return out


## 전설 확률: 무대 1은 rune_p_legend, 무대가 하나 오를 때마다 rune_p_legend_step 씩 올라요
## 2026-11-30 주인님 "전설확률 장마다 조금씩 올리는방향으로" (기본 1% → 무대 7부터 4%, 영웅 확률이 상한)
static func legend_odds(stage: int) -> float:
	## 2026-12-06 주인님 "전설룬이 영웅확률 넘지 못하게": 전설은 영웅 확률(rune_p_epic)까지만
	var p := Remote.num("rune_p_legend") + Remote.num("rune_p_legend_step") * maxi(stage, 0)
	return clampf(minf(p, Remote.num("rune_p_epic")), 0.0, 1.0)


static func max_per_run() -> int:
	return int(Remote.num("rune_max"))


static func pct_text(p: float) -> String:
	var v := p * 100.0
	if is_equal_approx(v, roundf(v)):
		return "%d%%" % roundi(v)
	return "%s%%" % str(snappedf(v, 0.1))


## 판을 시작할 때 이번 판 룬을 미리 정해요.
## 등급마다 따로 확률을 굴리고, 높은 등급부터 많아야 rune_max 개(전설은 1개)만 남겨요.
## carrier: 누가 들고 있나 — "enemy"(보통 적, at_kills 번째 처치), "mid"(중간 보스), "demon"(똥 대마왕)
static func plan_run(rng: RandomNumberGenerator, kit: Array, stage := 0, drop_mult := 1.0, hard := false, hell := false) -> Array:
	if not enabled():
		return []
	var p := odds(stage)
	var grades: Array = []
	for g in range(LEGEND, -1, -1):
		if rng.randf() < minf(float(p[g]) * drop_mult, 1.0):
			grades.append(g)
	grades = grades.slice(0, max_per_run())
	var out: Array = []
	for g in grades:
		var rid := ""
		var carrier := "enemy"
		if g == LEGEND:
			var sid := String(kit[rng.randi() % kit.size()])
			if rng.randf() < Remote.num("rune_other_p"):    # 다른 영웅 스킬의 전설 룬도 가끔 나와요 (가방에 모아 두고 그 영웅에게 끼워요)
				var all: Array = LEGENDS.keys()
				sid = String(all[rng.randi() % all.size()])
			rid = "L:%s:%d" % [sid, rng.randi() % 3]
			var mine: Array = []    # 이미 가진 전설 룬(별 모으는 중)은 rune_dup_p 확률로 우선 나와요
			for sk in LEGENDS:
				for v in 3:
					var lr := "L:%s:%d" % [sk, v]
					if count(lr) > 0 and legend_stars(lr) < legend_max_stars():
						mine.append(lr)
			if not mine.is_empty() and rng.randf() < Remote.num("rune_dup_p"):
				rid = String(mine[rng.randi() % mine.size()])
			carrier = "demon"
		else:
			rid = "%s:%d" % [KIND_ORDER[rng.randi() % KIND_ORDER.size()], g]
			carrier = "mid" if g >= 2 else "enemy"
		out.append({"rid": rid, "carrier": carrier, "at_kills": rng.randi_range(40, 160), "done": false})
	if hard:    # 어려움 전용 룬: 영웅부터 따로 굴려요. 한 판 합계는 rune_max를 안 넘어요
		for g in [3, 2]:
			if out.size() < max_per_run() and rng.randf() < hard_odds(g):
				out.append({"rid": "%s:%d!" % [KIND_ORDER[rng.randi() % KIND_ORDER.size()], g], "carrier": "mid", "at_kills": rng.randi_range(40, 160), "done": false})
	if hell and out.size() < max_per_run() and rng.randf() < hell_odds():    # 지옥 전용 룬: 마지막 보스(대마왕)가 들고 있어요
		out.append({"rid": "%s:3@" % KIND_ORDER[rng.randi() % KIND_ORDER.size()], "carrier": "demon", "at_kills": rng.randi_range(40, 160), "done": false})
	return out


## 어려움 전용 룬 확률 (g 2 희귀, 3 영웅): 원격 hard_rune_p_rare / hard_rune_p_epic
static func hard_odds(g: int) -> float:
	return Remote.num("hard_rune_p_epic" if g == 3 else "hard_rune_p_rare")


## 지옥 전용 룬 확률 (원격 hell_rune_p)
static func hell_odds() -> float:
	return Remote.num("hell_rune_p")


## 룬을 줍자마자 주머니에 넣어요 (판을 그만둬도 남아요).
## 2026-11-30 주인님 "70판 보상은 빼자": 전설 보장 없이 확률로만 나와요.
static func pick_up(rid: String) -> void:
	if rid.begins_with("L:") and count(rid) > 0:    # 가진 전설 룬을 또 주우면 별이 rune_dup_copies 개 늘어요 (확률 표시는 그대로)
		add(rid, maxi(int(Remote.num("rune_dup_copies")), 1))
	else:
		add(rid, 1)



# ------------------------------------------------------------------ 주머니와 저장

static func _key(rid: String) -> String:
	return "rune_" + rid.replace(":", "_").replace("!", "h").replace("@", "x")


static func count(rid: String) -> int:
	return int(Save.get_value(_key(rid), 0, "survivor"))


static func add(rid: String, n: int) -> void:
	Save.set_value(_key(rid), maxi(count(rid) + n, 0), "survivor")


## 가진 룬 전부 (높은 등급부터): [[rid, 개수], ...]
static func owned() -> Array:
	var out: Array = []
	for sid in LEGENDS:
		for k in 3:
			var rid := "L:%s:%d" % [sid, k]
			if count(rid) > 0:
				out.append([rid, count(rid)])
	for g in [3, 2]:
		for kind in KIND_ORDER:
			var hrid := "%s:%d!" % [kind, g]
			if count(hrid) > 0:
				out.append([hrid, count(hrid)])
	for g in range(3, -1, -1):
		for kind in KIND_ORDER:
			var rid := "%s:%d" % [kind, g]
			if count(rid) > 0:
				out.append([rid, count(rid)])
	return out


## 같은 룬 3개 → 한 등급 위 1개 (영웅까지만). 합쳤으면 true
static func can_merge(rid: String) -> bool:
	return not rid.begins_with("L:") and not is_hard(rid) and grade_of(rid) < 3 and count(rid) >= 3


static func merge(rid: String) -> bool:
	if not can_merge(rid):
		return false
	add(rid, -3)
	add("%s:%d" % [kind_of(rid), grade_of(rid) + 1], 1)
	return true


## 열린 칸 수. 옛 저장(칸 0이 처음부터 열려 있던 때)에 이미 끼운 룬은 Lv가 모자라도 그대로 열어 둬요.
static func is_open(hid: String, sid: String, slot: int) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	return Save.skill_level(hid, sid) >= int(SLOT_LVS[slot]) or equipped(hid, sid, slot) != ""


static func slots(hid: String, sid: String) -> int:
	var n := 0
	for k in SLOT_COUNT:
		if is_open(hid, sid, k):
			n += 1
	return n


## 열린 룬 칸이 하나 이상 있고 전부 채워졌는지 (매일 미션 "룬 풀장착")
static func all_filled(hid: String) -> bool:
	var open_n := 0
	for sid in _hero_skills(hid):
		for k in SLOT_COUNT:
			if is_open(hid, String(sid), k):
				open_n += 1
				if equipped(hid, String(sid), k) == "":
					return false
	return open_n > 0


static func equipped(hid: String, sid: String, slot: int) -> String:
	return String(Save.get_value("sk_rune_%s_%s_%d" % [hid, sid, slot], "", "survivor"))


static func _set_equipped(hid: String, sid: String, slot: int, rid: String) -> void:
	Save.set_value("sk_rune_%s_%s_%d" % [hid, sid, slot], rid, "survivor")


## 이 칸에 끼울 수 없는 까닭 (끼울 수 있으면 빈 글자)
static func block_reason(hid: String, sid: String, slot: int, rid: String) -> String:
	if count(rid) <= 0:
		return "그 룬이 없어요"
	if not is_open(hid, sid, slot):
		return "강화 Lv%d에 열려요" % int(SLOT_LVS[slot])
	if rid.begins_with("L:"):
		if legend_skill(rid) != sid:
			return "이 스킬 전용 전설 룬이 아니에요"
		for s in _hero_skills(hid):
			for k in SLOT_COUNT:
				var on := equipped(hid, String(s), k)
				if on.begins_with("L:") and not (String(s) == sid and k == slot):
					return "전설 룬은 한 캐릭터에 하나만 끼워요"
	else:
		var dup := false
		for k in SLOT_COUNT:
			var other := equipped(hid, sid, k)
			if k != slot and other != "" and not other.begins_with("L:") and kind_of(other) == kind_of(rid):
				dup = true
		if dup:
			return "같은 룬을 한 스킬에 두 개 끼울 수 없어요"
	return ""


## 2026-12-01 쌩쌩이 바나나 껍질이 파리 떼로 바뀌었어요: 바나나에 쓴 강화 Lv·끼운 룬·바나나 전설 룬을 파리 떼로 한 번 옮겨요.
static func migrate_banana_to_flies() -> void:
	if int(Save.get_value("mig_banana_flies", 0, "survivor")) == 1:
		return
	var lv := Save.skill_level("runny", "banana")
	if lv > 0:
		Save.set_value("sk_runny_flies", Save.skill_level("runny", "flies") + lv, "survivor")
		Save.set_value("sk_runny_banana", 0, "survivor")
	for slot in 2:
		var on := equipped("runny", "banana", slot)
		if on == "":
			continue
		if on.begins_with("L:banana:"):
			on = "L:flies:" + on.get_slice(":", 2)
		if equipped("runny", "flies", slot) == "":
			_set_equipped("runny", "flies", slot, on)
		else:
			add(on, 1)
		_set_equipped("runny", "banana", slot, "")
	for k in 3:
		var old := "L:banana:%d" % k
		var n := count(old)
		if n > 0:
			add("L:flies:%d" % k, n)
			add(old, -n)
	Save.set_value("mig_banana_flies", 1, "survivor")


static func _hero_skills(hid: String) -> Array:
	return preload("res://scenes/survivor/survivor_rules.gd").kit_of(hid)


## 끼우기: 주머니에서 하나 빼서 끼워요. 이미 끼운 룬은 주머니로 돌아와요.
static func equip(hid: String, sid: String, slot: int, rid: String) -> bool:
	if block_reason(hid, sid, slot, rid) != "":
		return false
	unequip(hid, sid, slot)
	add(rid, -1)
	_set_equipped(hid, sid, slot, rid)
	return true


## 빼기: 주머니로 돌아와요 (없어지지 않아요)
static func unequip(hid: String, sid: String, slot: int) -> void:
	var on := equipped(hid, sid, slot)
	if on != "":
		add(on, 1)
		_set_equipped(hid, sid, slot, "")


## 판에서 쓰는 효과: {스킬: 합친 효과}. 열린 칸만 쳐요.
static func fx_for_hero(hid: String) -> Dictionary:
	var out := {}
	for sid in _hero_skills(hid):
		var list: Array = []
		for k in SLOT_COUNT:
			if not is_open(hid, String(sid), k):
				continue
			var rid := equipped(hid, String(sid), k)
			if rid != "":
				list.append(fx_of(rid, hid))
		if not list.is_empty():
			out[String(sid)] = merge_fx(list)
	return out


## 끼운 룬이 전투력에 더하는 % (열린 칸만)
static func power_pct(hid: String, sid: String) -> int:
	var pct := 0
	for k in SLOT_COUNT:
		if not is_open(hid, sid, k):
			continue
		var rid := equipped(hid, sid, k)
		if rid != "":
			pct += int(POWER_PCT[grade_of(rid)]) + legend_stars(rid) * int(Remote.num("rune_star_power"))
	return pct


## 시험용 (똥전 가득 비밀 버튼과 같이): 모든 룬을 조금씩
static func cheat_fill(hid: String) -> void:
	for kind in KIND_ORDER:
		for g in 4:
			add("%s:%d" % [kind, g], 3)
		add("%s:2!" % kind, 1)
		add("%s:3!" % kind, 1)
	for sid in _hero_skills(hid):
		for k in 3:
			add("L:%s:%d" % [sid, k], 1)
