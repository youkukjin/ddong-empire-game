extends RefCounted
## 순위표 닉네임은 정해진 낱말을 이어서 만들어요 (2026-12-24 구글 가족 정책: 어린이 앱에선 자유 입력 이름을 공개하지 않아요).
## 모양: 꾸밈말 + 이름 + 두 자리 숫자, 예) "씩씩똥이07". 서버 8글자 제한 안에 들어와요.

const DEFAULT := "똥 용사"
const ADJ := ["씩씩", "용감", "튼튼", "반짝", "방실", "말랑", "쫄깃", "포근", "깜찍", "날쌘"]
const NOUN := ["똥이", "방귀", "용사", "왕자", "대장", "꼬마", "공주", "기사", "마왕", "영웅"]


static func is_valid(n: String) -> bool:
	if n.length() < 6 or n.length() > 8:
		return false
	var a := n.left(2)
	var tail := n.right(2)
	if not (a in ADJ) or not tail.is_valid_int() or tail.length() != 2:
		return false
	return (n.substr(2, n.length() - 4) in NOUN)


## 순위표에서 남이 쓴 이름을 보여 줄 때: 목록 이름이 아니면(옛 자유 입력 포함) 기본 이름
static func shown(n: String) -> String:
	return n if is_valid(n) else DEFAULT


static func roll(rng: RandomNumberGenerator = null) -> String:
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	return "%s%s%02d" % [ADJ[r.randi() % ADJ.size()], NOUN[r.randi() % NOUN.size()], r.randi() % 100]
