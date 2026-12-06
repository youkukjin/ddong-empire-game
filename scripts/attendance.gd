extends RefCounted
## 30일 출석 똥통 (2026-11-30 사용자: "출석체크 하루에 한번 똥통열면 똥전, 30일 출석").
## 하루(기기 날짜) 한 번 똥통을 열면 그날 칸의 똥전을 받아요.
##  - 빠진 날은 벌이 없어요: 끊겨도 처음으로 돌아가지 않고, 다음에 온 날이 그다음 칸이에요.
##  - 30칸을 다 받으면 다음 날 새 판(1일째)부터 다시 시작해요.
##  - 날짜는 기기의 날짜(지역 시각)로 봐요. 시계를 뒤로 돌려도 이미 받은 날 전으로는 못 받아요.
##  - 저장은 save.cfg 의 [attend] 칸이라 클라우드 저장과 같이 오가요.
##  - 칸마다 똥전 수와 켜고 끄기는 원격 설정(config/remote_config.json)의 attend_rewards, switches.attendance.

const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")

const DAYS := 30
const MILESTONES := [7, 14, 21, 30]    # 큰 똥통 날 (금색 똥통)

## 하루 받는 똥전. 2026-12-04 주인님 "너무 적다"로 처음 값의 2배(한 판 약 350의 반 판~한 판 값), 7·14·21·30일째는 크게.
## 30일 합계 17,260 (가장 비싼 캐릭터 2,500의 일곱 배 가까이). 원격 설정 attend_rewards 로 바꿀 수 있어요.
const REWARDS := [
	100, 120, 140, 160, 180, 200, 1000,
	200, 220, 240, 260, 280, 300, 1600,
	300, 320, 340, 360, 380, 400, 2400,
	400, 420, 440, 460, 480, 500, 520, 540, 4000,
]

## 확인용: 비워 두면 기기의 오늘 날짜를 써요 ("2026-11-30" 꼴)
static var fake_today := ""


static func enabled() -> bool:
	return Remote.on("attendance")


static func today() -> String:
	if fake_today != "":
		return fake_today
	return Time.get_date_string_from_system()    # 지역 시각 날짜


## n일째(1~30) 똥전
static func reward(n: int) -> int:
	var list: Array = Remote.attend_rewards()
	if list.size() == DAYS:
		return int(list[n - 1])
	return int(REWARDS[n - 1])


static func is_milestone(n: int) -> bool:
	return MILESTONES.has(n)


## 출석 시즌 (2026-11-30 주인님: 정식 오픈 때 모두 1일째로 초기화).
## 원격 설정 attendance_season 이 저장된 시즌보다 크면 출석 칸만 0으로 (똥전·last_date 는 그대로).
## 저장이 없던 기록은 시즌 1로 봐요. 클라우드에서 받은 기록도 읽을 때 같이 맞춰져요.
## 시즌이 내려가도(예전 설정 사본) 되돌리지 않아서, 기기끼리 번갈아 지워지지 않아요.
static func sync_season() -> bool:
	var want := int(Remote.num("attendance_season"))
	var cfg := Save._load()
	var have := int(cfg.get_value("attend", "season", 1))
	if want <= have:
		return false
	cfg.set_value("attend", "season", want)
	cfg.set_value("attend", "day", 0)
	Save._store(cfg)
	return true


## 지금 판에서 받은 칸 수 (0~30)
static func claimed() -> int:
	sync_season()
	return clampi(int(Save.get_value("day", 0, "attend")), 0, DAYS)


static func last_date() -> String:
	return String(Save.get_value("last_date", "", "attend"))


## 오늘 똥통을 열 수 있는지 (같은 날 한 번, 시계를 뒤로 돌린 날도 안 돼요)
static func can_claim() -> bool:
	return enabled() and today() > last_date()


## 판에 보여 줄 받은 칸 수: 30칸을 다 받았고 오늘 또 열 수 있으면 새 판(0칸)을 보여 줘요
static func board_claimed() -> int:
	var c := claimed()
	if c >= DAYS and can_claim():
		return 0
	return c


## 오늘 열면 몇 일째 칸인지 (1~30)
static func next_day() -> int:
	return board_claimed() + 1 if board_claimed() < DAYS else DAYS


## 오늘 똥통을 열어요. 받은 날(n)과 똥전을 돌려줘요. 못 열면 {}.
static func claim() -> Dictionary:
	if not can_claim():
		return {}
	var n := next_day()
	var coins := reward(n)
	# 한 번에 적어요 (똥전과 출석이 따로 저장되다 끊기지 않게)
	var cfg := Save._load()
	cfg.set_value("attend", "day", n)
	cfg.set_value("attend", "last_date", today())
	cfg.set_value("attend", "total", int(cfg.get_value("attend", "total", 0)) + 1)
	cfg.set_value("survivor", "coins", int(cfg.get_value("survivor", "coins", 0)) + coins)
	Save._store(cfg)
	return {"day": n, "coins": coins}
