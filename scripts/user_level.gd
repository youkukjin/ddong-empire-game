extends RefCounted
## 사용자(계정) 레벨 (2026-12-06 아드님 제안: "사용자 레벨, 1렙마다 100똥전 + 공격·방어력 +1%", 주인님 수락)
## 서바이버·레이드 한 판이 끝날 때 경험치를 받고, 레벨이 오를 때마다 똥전과 모든 영웅의 공격력·방어력이 조금씩 올라요.
## 경험치(ulv_xp)는 [survivor] 칸에 쌓여서 클라우드 저장에 같이 가요. 수치는 모두 원격 설정 user_level_*.
## 옛 기록: 처음 열 때 한 번, 그동안 도전한 판 수 x user_level_migrate_run(최대 migrate_cap) 경험치로 레벨을 맞춰 줘요 (똥전 보상은 소급 안 해요).
const Save := preload("res://scripts/save_data.gd")
const Remote := preload("res://scripts/remote_config.gd")
const SECTION := "survivor"


static func enabled() -> bool:
	return Remote.on("user_level")


static func max_level() -> int:
	return int(Remote.num("user_level_max"))


## L레벨에서 L+1로 가는 데 필요한 경험치
static func need(level: int) -> int:
	var v := Remote.num("user_level_xp_base") * pow(Remote.num("user_level_xp_mult"), float(level - 1))   # 레벨마다 x2
	return int(round(minf(v, Remote.num("user_level_xp_cap"))))   # 상한부터는 고정


## 한 판에서 받는 경험치: 기본 + 처치 수 + 버틴 시간 (어려움·무대 보너스 없음, 단순하게)
static func gain_of_run(kills: int, seconds: float, hard := false, hell := false) -> int:
	var g := Remote.num("user_level_xp_run") + float(kills) * Remote.num("user_level_xp_kill") + seconds * Remote.num("user_level_xp_sec")
	if hell:
		g *= Remote.num("user_level_xp_hell")
	elif hard:
		g *= Remote.num("user_level_xp_hard")
	return maxi(1, int(round(g)))


static func total_xp() -> int:
	_migrate()
	_rescale()
	return int(Save.get_value("ulv_xp", 0, SECTION))


## 총 경험치로 {level, into, need} (into = 이번 레벨에서 모은 경험치)
static func info_of(xp: int) -> Dictionary:
	var lv := 0
	var left := xp
	var cap := max_level()
	while lv < cap and left >= need(lv + 1):
		left -= need(lv + 1)
		lv += 1
	if lv >= cap:
		return {"level": cap, "into": 0, "need": 0}
	return {"level": lv, "into": left, "need": need(lv + 1)}


static func info() -> Dictionary:
	return info_of(total_xp())


static func level() -> int:
	return int(info().level) if enabled() else 0


## 경험치를 더하고 {gain, from, to, coins, info} 를 돌려줘요 (레벨이 오른 만큼 똥전도 바로 지급)
static func add_xp(gain: int) -> Dictionary:
	if not enabled():
		return {"gain": 0, "from": 0, "to": 0, "coins": 0, "info": {"level": 0, "into": 0, "need": 0}}
	var before := total_xp()
	var from_lv := int(info_of(before).level)
	Save.set_value("ulv_xp", before + gain, SECTION)
	var inf := info_of(before + gain)
	var to_lv := int(inf.level)
	var coins := 0
	if to_lv > from_lv:
		coins = (to_lv - from_lv) * int(Remote.num("user_level_coins"))
		Save.set_value("coins", Save.survivor_coins() + coins, SECTION)
	return {"gain": gain, "from": from_lv, "to": to_lv, "coins": coins, "info": inf}


## 영웅 공격력 배수 (1 + 레벨 x 0.01)
static func atk_mult() -> float:
	return 1.0 + float(level()) * Remote.num("user_level_bonus")


## 받는 피해 배수 (방어력 +1%/레벨 → 1 / (1 + 레벨 x 0.01), 레벨 100이면 절반)
static func hurt_mult() -> float:
	return 1.0 / (1.0 + float(level()) * Remote.num("user_level_bonus"))


## 처음 한 번: 기록이 있던 기기는 도전한 판 수로 경험치를 채워요
static func _migrate() -> void:
	if bool(Save.get_value("ulv_migrated", false, "meta")):
		return
	var runs := int(Save.get_value("runs", 0, "titles"))    # 칭호 미션이 세던 도전한 판 수
	var has_xp: bool = Save._load().has_section_key(SECTION, "ulv_xp")
	Save.set_meta_flag("ulv_migrated", true)
	if runs > 0 and not has_xp:
		Save.set_value("ulv_xp", mini(runs * int(Remote.num("user_level_migrate_run")), int(Remote.num("user_level_migrate_cap"))), SECTION)


## 2026-12-11 필요량 상한을 1280 -> 4000으로 올림(레벨업 더디게). 이미 오른 레벨이 내려가지 않게, 옛 곡선의 레벨+진행도로 새 곡선 경험치를 한 번 다시 계산해요.
static func _rescale() -> void:
	if bool(Save.get_value("ulv_curve2", false, "meta")):
		return
	Save.set_meta_flag("ulv_curve2", true)
	if not Save._load().has_section_key(SECTION, "ulv_xp"):
		return
	var old_cap := 1280.0
	var left := int(Save.get_value("ulv_xp", 0, SECTION))
	var lv := 0
	var cap := max_level()
	while lv < cap:
		var n := int(round(minf(Remote.num("user_level_xp_base") * pow(Remote.num("user_level_xp_mult"), float(lv)), old_cap)))
		if left < n:
			break
		left -= n
		lv += 1
	var total := left
	for i in lv:
		total += need(i + 1)
	Save.set_value("ulv_xp", total, SECTION)
