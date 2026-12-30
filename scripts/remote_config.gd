extends RefCounted
## 원격 설정 파일 (2026-11-30 사용자: "큰거는 업데이트로 하고 자잘한거는 설정파일로").
## 앱을 켤 때 저장소의 config/remote_config.json 을 받아 와서 숫자 조정과 기능 끄기에 써요.
##  - 받기에 실패하거나 파일이 이상하면, 마지막으로 잘 받은 사본(user://remote_config.json)이나 기본값을 써요.
##    그래서 인터넷이 없어도 게임은 똑같이 돌아가요.
##  - 새로 받은 값은 받은 다음부터(다음 판부터) 적용돼요. 이미 하고 있는 판은 바뀌지 않아요.
##  - 개인 정보나 광고 ID는 이 파일에 절대 넣지 않아요.
##  - 값마다 쓸 수 있는 범위가 정해져 있어서, 실수로 큰 숫자를 넣어도 그 범위로 잘려요.
##
## 쓰는 법: const Remote := preload("res://scripts/remote_config.gd")
##   Remote.num("enemy_hp_mult")  /  Remote.on("ads")  /  Remote.boss_hp_mult("golem")

const I18n := preload("res://scripts/i18n.gd")
const URL := "https://raw.githubusercontent.com/youkukjin/ddong-empire-game/main/config/remote_config.json"
const TIMEOUT := 10.0    # 폰이 막 켜져 그림 준비로 바쁠 때나 느린 모바일 데이터에서도 받을 수 있게 (예전 4초는 짧았어요)
const FORMAT := 1    # 파일의 "format" 이 이 숫자와 다르면 (앞으로 크게 바뀐 파일이면) 이 버전은 무시해요

static var cache_path := "user://remote_config.json"

## 숫자 값: [기본값, 가장 작은 값, 가장 큰 값]
const RAID_HP_DEFAULT := 36000.0    # tests/raid_sim.gd: 가장 강하게 키운 꽁꽁이·뿌웅이가 약 4분에 주는 피해
const NUMBERS := {
	"enemy_hp_mult": [1.0, 0.3, 3.0],       # 서바이버 모든 적 체력 배수
	"enemy_dmg_mult": [1.0, 0.3, 3.0],
	"normal_hp_mult": [1.0, 0.3, 3.0],      # 일반 난이도만 적 체력 배수 (어려움·지옥·탑·레이드 제외)
	"normal_late_off": [1.0, 0.0, 1.0],     # 1이면 일반 난이도에서 8분 후반 적 보정·9분 폭풍 후반 배수를 뺌 (어려움·지옥·탑 그대로)
	"normal_dmg_mult": [1.0, 0.3, 3.0],     # 일반 난이도만 적 공격력 배수      # 서바이버 모든 적 공격력 배수
	"coin_mult": [1.0, 0.0, 5.0],           # 서바이버 한 판에 받는 똥전 배수
	"awaken_sec": [5.0, 3.0, 12.0],         # 서바이버 각성 지속 시간(초)
	"xp_mult": [1.0, 0.3, 3.0],             # 서바이버 경험치 배수
	"storm_start_min": [6.0, 5.0, 30.0],
	"storm_step_min": [1.0, 0.5, 5.0],      # 똥 폭풍 단계가 올라가는 간격 (분). 1 = 6분 1단계, 7분 2단계, 8분 3단계
	"late_start_min": [8.0, 5.0, 30.0],    # 이 시각(분) 이후에 나오는 적은 더 세요
	"late_hp_mult": [1.3, 1.0, 5.0],        # 8분 이후 적 체력 배수
	"late_dmg_mult": [1.2, 1.0, 5.0],       # 8분 이후 적 공격력 배수
	"storm_late_min": [9.0, 5.0, 30.0],     # 이 시각(분)부터 폭풍 3단계가 더 세져요
	"storm_late_mult": [1.5, 1.0, 5.0],     # 9분 이후 폭풍 3단계 피해 배수
	"storm_dmg1": [0.3, 0.0, 5.0],          # 1단계 폭풍 피해 (1초에 최대 체력의 몇 %)
	"storm_dmg2": [0.5, 0.0, 5.0],
	"storm_dmg3": [0.8, 0.0, 5.0],          # 3단계부터는 1분마다 이 값의 25%씩 더 늘어요    # 무한 모드 똥 폭풍 시작 (분). 무한 모드가 5분에 시작해서 5분보다 앞은 안 돼요
	"coin_stage_pow": [0.7, 0.3, 1.0],      # 무대 똥전 배수에 거는 지수 (1.0 = 예전 그대로, 낮을수록 센 무대 보상이 덜 올라요) [제안 2026-12-06]
	"coin_endless_frac": [0.25, 0.0, 1.0],  # 대마왕 뒤 무한 구간에서 번 똥전을 받는 비율 (예전 0.5)
	"boss_stage_mult": [1.2, 0.3, 3.0],     # 무대별 보스 체력표(STAGE_BOSS_HP)에 곱하는 배수 (1.0 = 표 그대로)
	"minion_stage_mult": [1.0, 0.0, 3.0],   # 무대 7~10 졸개 체력·공격 추가표(STAGE_MINION_MULT +15/25/35/50%)를 켜는 정도 (0 = 끔, 1 = 표 그대로) [제안 2026-12-11]
	"boss_dmg_mult": [1.0, 0.3, 3.0],       # 보스(중간 보스·대마왕) 공격력 배수
	# 어려움 난이도 (2026-12-06 주인님: "일반 전 무대 클리어하면 어려움 열림", [제안] 수치. 보고서 표 참고)
	# 사용자 레벨 (2026-12-06 아드님 제안: 1렙마다 똥전 100 + 공격·방어력 +1%)
	"user_level_max": [100, 1, 200],        # 최고 레벨
	"user_level_coins": [100, 0, 1000],     # 레벨 하나 오를 때 받는 똥전
	"user_level_bonus": [0.01, 0.0, 0.05],  # 레벨 하나당 영웅 공격력 +, 받는 피해 -(방어력 +) 비율
	"user_level_xp_base": [40, 10, 1000],   # 1레벨 → 2레벨에 필요한 경험치 (레벨마다 mult배로 늘다가 cap에서 멈춰요)
	"user_level_xp_mult": [2.0, 1.0, 3.0],  # 레벨마다 필요량 배수 (주인님: 두배씩)
	"user_level_xp_cap": [4000, 40, 100000], # 필요량 상한 (40,80,...,2560 다음부터 4000 고정, 2026-12-11 1280에서 올림: 보통 플레이 1년 약 60렙)
	"user_level_migrate_run": [10, 0, 100],  # 옛 기록 보정: 도전한 판 1번당 경험치 (예전 40은 한 판에 12렙이 됨)
	"user_level_migrate_cap": [250, 0, 5000], # 옛 기록 보정 최대 경험치 (약 3레벨)
	"user_level_xp_run": [10, 0, 500],      # 한 판 기본 경험치
	"user_level_xp_kill": [0.1, 0.0, 5.0],  # 처치 한 마리당
	"user_level_xp_sec": [0.17, 0.0, 5.0],  # 버틴 1초당 (5분 = 약 50)
	"user_level_xp_hard": [1.5, 1.0, 5.0],  # 어려움 난이도 경험치 배수
	"affinity_scale": [1.0, 0.0, 2.0],      # 영웅 x 무대 궁합 세기 (1 = 표 그대로, 0 = 궁합 없음, 2 = 두 배. 강함 +15~20%, 약함 -10%) [제안 2026-12-13]
	"high_cost_mult": [3.0, 1.0, 20.0],      # 캐릭터 Lv50 이후 강화 똥전 배수 (Lv50에서 시작) [2026-12-13 주인님]
	"high_cost_step": [0.1, 0.0, 2.0],       # 그 뒤 Lv 하나당 배수가 더 커지는 정도
	"skill_high_cost_mult": [2.0, 1.0, 20.0], # 스킬 Lv30 이후 강화 똥전 배수 (Lv30에서 시작) [2026-12-13 주인님]
	"skill_high_cost_step": [0.1, 0.0, 2.0],  # 그 뒤 Lv 하나당 배수가 더 커지는 정도
	"star_dmg": [0.04, 0.0, 0.5],            # 스킬 초월: ★ 하나당 그 스킬 피해 +4% [제안 2026-12-13]
	"star_skill_cost": [5000, 100, 1000000], # 스킬 초월 비용 기본 (★1 = 이 값, ★n = 이 값 x n)
	"star_hero": [0.03, 0.0, 0.5],           # 캐릭터 초월: ★ 하나당 체력·공격 +3%
	"hell_rune_p": [0.12, 0.0, 1.0],          # 지옥 전용 룬(마계 룬) 한 판에 나올 확률 (마지막 보스가 들고 있어요)
	"hell_hp_mult": [13.0, 1.0, 40.0],       # 지옥: 적(보스 포함) 체력 배수 (일반 위에 곱해요, 어려움 7.2)
	"hell_dmg_mult": [4.2, 1.0, 10.0],       # 지옥: 적 공격력 배수 (어려움 3.04)
	"hell_spawn_mult": [1.5, 1.0, 4.0],      # 지옥: 졸개 나오는 속도 배수
	"hell_coin_mult": [3.5, 1.0, 10.0],      # 지옥: 한 판 똥전 배수
	"hell_xp_mult": [1.0, 1.0, 3.0],         # 지옥: 경험치 배수
	"hell_drop_mult": [1.6, 1.0, 4.0],       # 지옥: 룬·옷 떨어질 확률 배수
	"user_level_xp_hell": [2.0, 1.0, 8.0],   # 지옥 난이도 경험치 배수
	"stamina_cost_hell": [7.0, 0.0, 100.0],  # 지옥 한 판 비용
	"hero_dmg_mult": [0.81, 0.3, 2.0],       # 영웅(모든 스킬) 피해 배수
	"hard_hp_mult": [7.2, 1.0, 8.0],        # 어려움: 적(보스 포함) 체력 배수 (일반 위에 더 곱해요)
	"hard_dmg_mult": [2.76, 1.0, 5.0],       # 어려움: 적 공격력 배수
	"hard_spawn_mult": [1.3, 1.0, 3.0],     # 어려움: 졸개 나오는 속도 배수
	"hard_coin_mult": [2.0, 1.0, 6.0],      # 어려움: 한 판 똥전 배수
	"hard_xp_mult": [1.0, 1.0, 1.0],        # 어려움: 경험치 배수
	"hard_drop_mult": [1.3, 1.0, 3.0],      # 어려움: 룬·옷 떨어질 확률 배수 (1.0을 넘으면 그만큼 더 잘 나와요)
	# 코믹 부적 6가지 (2026-12-06 주인님) [제안] 수치
	"charm_tissue_hp": [0.3, 0.1, 1.0],     # 휴지 한 칸: 일어날 때 체력 비율
	"charm_tissue_invuln": [2.0, 0.0, 10.0],  # 휴지 한 칸: 일어난 뒤 무적(초)
	"charm_tissue_r": [420.0, 100.0, 1500.0],  # 휴지 한 칸: 밀치는 거리 범위
	"charm_stat_mult": [1.0, 0.0, 3.0],     # 능력치 부적 9가지(2026-12-13) 효과 전체 배수
	"charm_magnet": [0.5, 0.0, 2.0],        # 황금 뚫어뻥: 줍는 거리 더하기 (0.5 = +50%)
	"charm_signal_stage": [1.0, 1.0, 3.0],  # 쾌변 신호: 몇 단계 폭풍이 시작될 때 터질지 (1 = 폭풍 시작, 3 = 3단계)
	"charm_signal_sec": [15.0, 3.0, 60.0],  # 쾌변 신호: 지속(초)
	"charm_signal_up": [0.3, 0.0, 2.0],     # 쾌변 신호: 공격력·공격 속도 더하기 (0.3 = +30%)
	"charm_bidet_cd": [7.0, 2.0, 30.0],     # 비데 물줄기: 간격(초)
	"charm_bidet_len": [560.0, 200.0, 1500.0],  # 비데 물줄기: 길이
	"charm_bidet_push": [260.0, 0.0, 600.0],    # 비데 물줄기: 밀치는 힘
	"charm_bidet_slow": [0.5, 0.1, 1.0],    # 비데 물줄기: 맞은 적 이동 배수 (0.5 = 절반 속도)
	"charm_bidet_slow_sec": [3.0, 0.5, 10.0],  # 비데 물줄기: 느려지는 시간(초)
	"charm_air_cd": [7.0, 2.0, 30.0],       # 방향제: 보호막이 다시 생기는 간격(초, 막은 뒤부터 셈)
	"charm_air_regen": [0.015, 0.0, 0.1],   # 방향제: 보호막이 있는 동안 1초에 최대 체력의 비율만큼 회복
	"charm_mission_mult": [10.0, 1.0, 100.0],  # 부적 해금 미션 목표 배수 (10 = 10배, 이미 연 부적은 유지)
	"charm_clover": [0.2, 0.0, 1.0],        # 네잎클로버 똥: 한 판 똥전 더하기 (0.2 = +20%)
	"fart_dmg": [12.0, 1.0, 100.0],         # 장난 방귀 "뿡!" 기본 피해 (예전 8)
	"endure_dmg": [1.0, 0.0, 5.0],          # 똥건 "참았다가 한 방!" 피해 배수 [제안]
	"fart_gassy_mult": [1.8, 1.0, 5.0],     # 방귀 똥(뿌웅이)이 쓰면 장난 방귀 피해에 곱하는 배수 (예전 14/8 = 1.75)
	"combo_cd": [22.0, 8.0, 120.0],         # 합체 필살기가 다시 나오는 간격(초) [제안]
	"combo_dmg": [1.0, 0.0, 5.0],           # 합체 필살기 피해 배수 [제안]
	"odd_secs": [180.0, 30.0, 600.0],       # 오늘의 황당 규칙 한 판 길이(초) [제안]
	"odd_coins": [150.0, 0.0, 5000.0],      # 그날 첫 성공 때 똥전 [제안]
	"fart_area_cap": [1.8, 1.0, 3.0],       # 공격 범위 능력치가 장난 방귀 범위를 넓히는 최대 배수
	"ad_coin_mult": [2.0, 1.0, 3.0],        # 광고를 끝까지 보면 한 판 똥전에 곱하는 배수 (2.0 = 2배)
	"latest_version_code": [0.0, 0.0, 100000.0],  # 플레이에 올라간 가장 새 버전 번호. 앱보다 크면 처음 화면에 업데이트 안내 창이 떠요 (0 = 안 봐요)
	"ui_input_lock": [0.5, 0.0, 2.0],       # 카드·결과 창이 뜬 뒤 이 시간(초) 동안은 눌러도 안 먹어요 (움직이던 손가락이 엉뚱한 단추를 누르는 것 방지)
	"set_power": [1.0, 0.0, 3.0],           # 옷 세트 효과 크기 배수 (0 = 능력치 없음, 이름·대사만)
	"daily_mission_count": [5.0, 1.0, 8.0],   # 하루 매일 미션 개수
	"daily_reward_mult": [0.7, 0.0, 5.0],   # 매일 미션 똥전 보상 배수
	"codex_coin_minion": [20.0, 0.0, 500.0], "codex_coin_mid": [30.0, 0.0, 500.0],    # 도감 새 칸 보상(똥전)
	"codex_coin_final": [60.0, 0.0, 1000.0], "codex_coin_raid": [80.0, 0.0, 1000.0],
	"cb_codex_each": [0.001, 0.0, 0.01], "cb_codex_full": [0.03, 0.0, 0.2],        # 수집 보유 효과: 도감 칸당 공격력, 다 모으면 더
	"cb_badge_each": [0.0015, 0.0, 0.01], "cb_badge_full": [0.03, 0.0, 0.2],      # 배지 개당 방어력
	"cb_sticker_each": [0.001, 0.0, 0.01], "cb_sticker_full": [0.03, 0.0, 0.2],   # 스티커 개당 똥전 획득
	"cb_skin_each": [0.003, 0.0, 0.02], "cb_skin_full": [0.03, 0.0, 0.2],         # 모양 개당 경험치
	"pet_cost": [600.0, 0.0, 100000.0],        # 펫 뽑기 1번 똥전 (2026-12-19)
	"pet_ad_daily": [1.0, 0.0, 20.0],        # 하루 광고 펫 뽑기 횟수 (0 = 광고 뽑기 끔)
	"pet_max_refund": [300.0, 0.0, 100000.0],  # 최고 Lv 펫이 또 나왔을 때 돌려주는 똥전
	"pet_fx_mult": [1.0, 0.0, 3.0],          # 펫 효과 크기 배수 (0 = 꾸미기만)
	"skin_fx_mult": [1.0, 0.0, 3.0],        # 똥 몸 색 효과 크기 배수 (0 = 효과 없음, 꾸미기만)
	"title_power": [1.0, 0.0, 3.0],         # 칭호 효과 크기 배수
	"reroll_free": [1.0, 0.0, 10.0],        # 레벨업 카드 다시 뽑기: 한 판에 무료 횟수
	"reroll_ads": [2.0, 0.0, 10.0],         # 무료를 다 쓴 뒤 광고 보고 더 뽑는 횟수 (한 판에)
	# 광고 보고 이어하기 (부활)
	"bean_time": [20.0, 5.0, 60.0],         # 공격력 콩·방어력 콩 지속 시간 (초) [제안]
	"bean_atk": [1.3, 1.0, 3.0],            # 공격력 콩: 공격력 배수 [제안]
	"bean_def": [0.65, 0.2, 1.0],           # 방어력 콩: 받는 피해 배수 (0.65 = 35% 덜 아파요) [제안]
	"item_heal_frac": [0.3, 0.05, 1.0],     # 생명력 똥 회복량 (최대 체력 비율, 0.3 = 30%)
	"revive_hp": [1.0, 0.3, 1.0],           # 일어날 때 체력 (1.0 = 가득)
	"revive_invuln": [6.0, 1.0, 15.0],      # 일어난 뒤 무적 (초)
	"revive_clear_r": [900.0, 300.0, 2000.0],  # 이 거리 안 졸개는 펑, 보스는 이 거리 밖으로 밀어내요 (화면 반 너비 약 360)
	"revive_calm": [10.0, 0.0, 30.0],       # 일어난 뒤 숨 돌리는 시간 (초): 적 30%만 나오고 포위·똥 폭풍 쉼
	"revive_dmg_bonus": [0.3, 0.0, 2.0],    # 일어난 뒤 남은 판 동안 공격력 더하기 (0.3 = +30%)
	# 룬 확률 (한 판에 그 등급 룬이 나올 확률, 0.3 = 30%). 게임 안 "룬 확률" 창도 이 숫자를 그대로 보여 줘요
	"rune_p_common": [0.30, 0.0, 1.0],
	"rune_p_uncommon": [0.12, 0.0, 1.0],
	"rune_p_rare": [0.06, 0.0, 1.0],
	"rune_p_epic": [0.04, 0.0, 1.0],
	"outfit_star_drop_mult": [1.5, 1.0, 5.0], # 이미 가진 전설 옷(별 모으는 중)이 또 나올 확률 배수 [제안]
	"rune_dup_copies": [2, 1, 5],           # 가진 전설 룬을 또 주울 때 늘어나는 별 개수 [제안]
	"rune_dup_p": [0.7, 0.0, 1.0],          # 전설 룬이 나올 때 이미 가진 전설 룬(별 모으는 중)일 확률 [제안]
	"outfit_other_p": [0.2, 0.0, 1.0],     # 보스가 옷을 떨굴 때 다른 영웅의 옷일 확률 (2026-12-15 [제안])
	"star_weak_scale": [1.0, 0.0, 2.0],     # 약한 영웅(쪼꼬미·뿌웅이·꽁꽁이)의 별 효과 보정 세기 (1 = 표대로 x1.6·x1.1, 0 = 모두 같게)
	"outfit_star_tiers": [3, 1, 3],          # 별 단계 수 (1 노란 ★5개까지, 2 보라 ★ 10개, 3 무지개 ★ 15개)
	"outfit_star_tier_mult": [0.5, 0.0, 2.0], # 6번째 별부터 되풀이되는 효과의 세기 배수
	"outfit_star_mult": [1.0, 0.0, 3.0],    # 옷 ★ 효과 세기 배수 (칸마다 다른 효과, 1 = 표 그대로)
	"outfit_dup_min_grade": [4, 0, 4],       # 이 등급 이상 옷만 또 얻으면 ★ (0 일반 ~ 4 전설)
	"outfit_legend_dup_max": [5, 0, 10],    # 전설 옷을 또 얻으면 겹침 +1, 최고 이 횟수 (한 번에 강화 한 단계만큼, 0이면 겹침 없음) [제안]
	"rune_other_p": [0.5, 0.0, 1.0],        # 전설 룬이 다른 영웅 스킬 것일 확률 [제안]
	"rune_star_tiers": [3, 1, 3],            # 전설 룬 별 단계 수 (한 단계 = 별 5개: 노란 -> 보라 -> 무지개)
	"rune_star_mult": [1.0, 0.0, 3.0],      # 전설 룬 별 효과 세기 배수 (룬 종류마다 다른 효과)
	"rune_star_tier_mult": [0.5, 0.0, 2.0], # 6번째 별부터 되풀이되는 작은 효과 세기
	"rune_star_power": [2, 0, 20],          # 별 하나당 전투력 %
	"rune_power_mult": [0.9, 0.3, 1.5],     # 룬 능력치 배수 (2026-12-06 주인님 "살짝 줄여": 0.9). 확률은 그대로
	"rune_p_legend": [0.01, 0.0, 1.0],      # 전설: 무대 1 확률
	"rune_p_legend_step": [0.005, 0.0, 0.1],  # 전설: 무대가 하나 오를 때마다 더하는 확률 (0.005 = 0.5%p)
	# 옷 드랍 (보스 한 마리를 물리칠 때 옷 하나가 나올 확률. 못 가진 옷만 나와요. 게임 안 옷장 "옷 확률" 창이 이 숫자를 보여 줘요)
	"outfit_p_mid": [0.15, 0.0, 1.0],       # 중간 보스 한 마리 (옷값 450 이하 옷)
	"outfit_p_theme": [0.25, 0.0, 1.0],     # 무대 전용 옷(그 무대 마지막 보스, 2026-12-13 수집)
	"skin_p_mid": [0.06, 0.0, 1.0],         # 똥 모양 스킨: 중간 보스 처치 때 나올 확률 (2026-12-13 수집)
	"skin_p_final": [0.20, 0.0, 1.0],       # 똥 모양 스킨: 마지막 보스 처치 때 나올 확률
	"outfit_p_final": [0.30, 0.0, 1.0],     # 마지막 보스 (대마왕·드래곤, 옷값 451~600 옷)
	"outfit_p_high": [0.20, 0.0, 1.0],
	"outfit_p_hard_mid": [0.06, 0.0, 1.0],      # 어려움 전용 옷: 중간 보스 (희귀·영웅 옷, 어려움에서만)
	"outfit_p_hard_final": [0.10, 0.0, 1.0],
	"outfit_p_hell_mid": [0.05, 0.0, 1.0],      # 지옥 전용 옷: 중간 보스 (모자·장갑·신발, 지옥에서만) [제안]
	"outfit_p_hell_final": [0.08, 0.0, 1.0],    # 지옥 전용 옷: 마지막 보스 (갑옷·목걸이)    # 어려움 전용 옷: 마지막 보스 (영웅·전설 옷)
	"hard_rune_p_rare": [0.015, 0.0, 1.0],      # 어려움 전용 룬(희귀) 한 판에 나올 확률 (일반 희귀 6%보다 훨씬 낮게)
	"hard_rune_p_epic": [0.006, 0.0, 1.0],      # 어려움 전용 룬(영웅)      # 무대 6번부터 마지막 보스 (옷값 601 이상 옷)
	# 옷 강화 (똥전으로 가진 옷을 단계별로 키워요. 옷장 화면이 이 숫자를 그대로 보여 줘요)
	"outfit_up_gain": [0.12, 0.0, 1.0],     # 한 단계마다 옷 능력치에 더하는 비율 (0.12 = 처음 능력의 +12%씩)
	"upgrade_cost_mult": [1.2, 0.1, 10.0],  # 캐릭터·스킬·옷 강화 똥전 공통 배수 (2026-12-06 주인님 "1.2배", 1.0 = 예전 값)
	"outfit_up_cost": [1.0, 0.1, 10.0],     # 강화 똥전 배수 (1.0 = 기본, 2.0 = 두 배)
	"rune_max": [3.0, 1.0, 5.0],            # 한 판에 나오는 룬 수 최대 (전설은 늘 1개까지)
	# 혼자 하는 레이드: 돌연변이 똥드래곤 (게임 안 레이드 창이 이 숫자를 그대로 보여 줘요)
	"raid_boss_hp": [RAID_HP_DEFAULT, 1000.0, 100000000.0],  # 보스 체력 (가장 강하게 키운 똥이 약 4분에 잡는 양)
	"raid_boss_dmg": [100.0, 1.0, 1000.0],  # 내려찍기 한 번의 피해 (갑옷이 있으면 조금 줄어요)
	"raid_attack_interval": [60.0, 10.0, 300.0],  # 큰 내려찍기 간격 (초)
	# 두 번째 레이드 보스: 먹물 똥문어 (3D 먹물 방울 5개 동시 예고)
	"raid2_boss_hp": [40800.0, 1000.0, 100000000.0],
	"raid2_boss_dmg": [70.0, 1.0, 1000.0],  # 먹물 방울 맞을 때 (한 번에 여러 개 맞아도 한 번만)
	"raid2_attack_interval": [20.0, 5.0, 300.0],  # 먹물 비 간격 (초)
	"raid2_reward_grade": [2.0, 0.0, 3.0],  # 클리어 룬 등급 (기본 희귀)
	# 각성이 보스에게 주는 피해 (졸개에겐 그대로)
	"awaken_boss_cap": [0.10, 0.0, 10.0],   # 한 번의 각성이 직접 줄 수 있는 보스 피해 (보스 최대 체력의 비율, 0.10 = 10%)
	"awaken_need_step": [0.25, 0.0, 5.0],   # 각성을 한 번 쓸 때마다 다음 각성에 필요한 처치 수가 늘어나는 비율 (0.25 = +25%)
	"awaken_need_max": [3.0, 1.0, 20.0],    # 필요 처치 수 최대 배수 (기본 400킬 × 3 = 1200킬에서 멈춤)
	"awaken_boss_dmg": [1.0, 0.1, 3.0],     # 각성 중 보스에게 곱하는 공격력 (1.0 = 각성 배수 없이 평소 그대로)
	# 보스 고유 스킬 (2026-12-06 [제안]): 예고(바닥 빨간 표시) 뒤에 터지는 보스 공격
	"boss_skill_dmg": [1.0, 0.0, 10.0],     # 보스 스킬 피해 배수 (1.0 = 보스 몸통 피해 x 스킬별 배수 그대로)
	"boss_skill_cd": [0.75, 0.3, 5.0],      # 보스 스킬 쿨타임 배수 (0.75 = 25% 더 자주, 2.0 = 두 배 느리게)
	# 원거리 똥 (2026-12-13 [제안]): 판 시작 3분 뒤부터 멀리서 느린 탄을 쏴요
	"archer_start_sec": [0.0, 0.0, 3600.0],  # 이 시각(초) 뒤부터 나와요
	"archer_rate": [0.14, 0.0, 1.0],        # 졸개 하나 나올 때 원거리일 확률
	"archer_max": [7.0, 0.0, 40.0],         # 동시에 있는 원거리 똥 최대 수
	"archer_shot_speed": [250.0, 100.0, 800.0],  # 탄 속도 (영웅 걸음보다 느려요)
	"archer_dmg": [1.1, 0.0, 10.0],         # 탄 피해 = 그 똥의 몸통 피해 x 이 배수
	"archer_cd": [3.6, 1.0, 20.0],
	"mortar_start_sec": [20.0, 0.0, 3600.0],  # 포격 똥(범위 공격 원거리)이 나오기 시작하는 시각 (초)
	"mortar_rate": [0.08, 0.0, 1.0],        # 졸개 하나 나올 때 포격 똥일 확률
	"mortar_max": [4.0, 0.0, 30.0],         # 동시에 있는 포격 똥 최대 수
	"mortar_r": [95.0, 30.0, 300.0],        # 폭발 동그라미 반지름
	"mortar_dmg": [1.4, 0.0, 10.0],         # 피해 = 그 똥의 몸통 피해 x 이 배수
	"mortar_cd": [5.5, 2.0, 30.0],          # 한 번 터뜨리고 다음까지 (초)          # 한 발 쏘고 다음까지 (초)
	"boss_skill_extra_cd": [1.0, 0.3, 5.0], # 보스 두 번째 스킬 쿨타임 배수
	"raid_free": [1.0, 0.0, 50.0],          # 하루 도전 중 무료 횟수 (나머지는 광고를 보고 도전)
	"raid_reward_grade": [1.0, 0.0, 3.0],   # 클리어하면 받는 룬 등급 (0 일반, 1 고급, 2 희귀, 3 영웅)
	"raid_time": [300.0, 60.0, 900.0],      # 제한 시간 (초)
	"raid_daily_limit": [3.0, 0.0, 50.0],   # 하루 도전 횟수 (0 = 막아 둠)
	# 무한의 탑 (2026-12-13 주인님 "무한의 탑 같은 장르", 층 수는 끝없음, 하루 3번 = 1번 무료 + 광고 2번)
	"tower_free": [1.0, 0.0, 50.0],         # 하루 도전 중 무료 횟수
	"tower_daily_limit": [3.0, 0.0, 50.0],  # 하루 도전 횟수 (0 = 막아 둠)
	"tower_floor_sec": [40.0, 15.0, 180.0], # 보통 층에서 버티는 시간 (초)
	"tower_boss_timeout": [100.0, 30.0, 600.0], # 보스 층에서 못 잡아도 올라가는 시간 (초)
	"tower_lin": [0.09, 0.0, 1.0],          # 층마다 적이 늘어나는 양 (직선)
	"tower_acc": [0.006, 0.0, 0.1],         # 층이 높을수록 더 가파르게 (가속)
	"tower_streak_floors": [3.0, 1.0, 100.0], # 연속으로 이만큼 층을 올라갈 때마다 적이 확 세져요 [제안: 2026-12-14 "3층을 올라가면 굉장히 강해지고"]
	"tower_streak_mult": [1.4, 1.0, 5.0],   # 그때마다 적 체력·공격에 곱해지는 배수 (1.4 = 단계마다 1.4배) [제안]
	"tower_ramp": [0.8, 0.0, 3.0],          # 층마다 적이 이만큼씩 곱해져서 거세져요 (0.6 = 층당 1.8배) [제안: 2026-12-14 "한 판에 5층 이상 못 올라가게"]
	"tower_storm": [1.0, 0.0, 1.0],         # 탑 똥폭풍 켜기 (1 켬, 0 끔). 1층 없음, 2층 1단계, 3층 2단계, 4층~ 3단계 [제안]
	"tower_storm_mult": [0.4, 0.0, 3.0],    # 탑 폭풍 피해 배수 (일반 폭풍 표 × 이 값) [제안]
	"tower_heal": [0.25, 0.0, 1.0],         # 층을 깰 때 회복하는 체력 비율
	"tower_catchup_lv": [0.55, 0.0, 2.0],   # 체크포인트에서 시작할 때 층당 미리 올려 주는 레벨
	"tower_coin_floor": [150.0, 0.0, 5000.0], # 깬 층 기본 똥전 (1층 기준) [제안]
	"tower_coin_grow": [0.1, 0.0, 2.0],     # 층마다 늘어나는 비율 (0.1 = 층당 +10%)
	"tower_coin_boss": [3.0, 1.0, 20.0],    # 5층 단위 보스 층 배수
	"tower_rune_every": [10.0, 5.0, 100.0], # 처음 이 층수를 넘길 때마다 룬 1개 (최고 기록 갱신 때만)
	"tower_rune_grade": [0.0, 0.0, 3.0],    # 그 룬 등급 (0 일반, 1 고급, 2 희귀, 3 영웅)
	# 폰 발열 (2026-12-02): 초당 그림 수. 안드로이드는 제한이 없으면 화면 주사율(120)만큼 그려서 뜨거워져요
	"fps_normal": [60.0, 30.0, 120.0],      # 보통 모드 최대 프레임
	"fps_saver": [30.0, 20.0, 60.0],        # 절전 모드 최대 프레임
	# 스테미나 (2026-12-06 아드님 제안): 서바이버 한 판을 시작할 때 써요. 가득 찬 상태로 시작해요.
	"stamina_max": [30.0, 5.0, 999.0],       # 최대 스테미나
	"stamina_regen_sec": [120.0, 5.0, 3600.0],  # 1 회복에 걸리는 시간 (초)
	"stamina_cost": [5.0, 0.0, 100.0],       # 일반 한 판 비용
	"stamina_cost_hard": [6.0, 0.0, 100.0],  # 어려움 한 판 비용
	"stamina_ad_gain": [5.0, 0.0, 100.0],    # 광고 한 번 보면 채워 주는 양 (0 = 광고 충전 없음)
	"stamina_ad_daily": [5.0, 0.0, 100.0],   # 하루 광고 충전 횟수
	"leaderboard_season": [1.0, 1.0, 100.0],  # 순위표 시즌. 올리면 새 세계 순위표 10개(cloud_config BOARD_SETS)로 갈아타고 이 기기 기록도 비워요
	# 서버 순위표(2026-12-11, 매주 월요일 새 시즌): rank_epoch 를 올리면 모두의 시즌이 새로 시작해요(오픈 때 초기화). 보상은 시즌이 끝난 뒤 한 번, 똥전 개수
	"rank_epoch": [0.0, 0.0, 99.0],
	"season_reward_top1": [1000.0, 0.0, 100000.0],    # 상위 1%
	"season_reward_top10": [400.0, 0.0, 100000.0],   # 상위 10%
	"season_reward_top30": [200.0, 0.0, 100000.0],    # 상위 30%
	"season_reward_top50": [100.0, 0.0, 100000.0],    # 상위 50%
	"season_reward_join": [40.0, 0.0, 100000.0],     # 참여만 해도
	"attendance_season": [1.0, 1.0, 100000.0],  # 출석 시즌 번호. 저장된 번호보다 커지면 모두의 출석 칸을 1일째로 되돌려요 (똥전은 그대로)
}
## 보스별 체력 배수 (보스 이름: bat, captain, golem, wyrm, demon). 범위 0.2 ~ 5.0
const BOSS_HP_RANGE := [0.2, 5.0]
## 켜고 끄는 기능: 기본값. 고장 난 기능을 업데이트 없이 끌 때 써요.
const SWITCHES := {
	"square_buttons": true,  # 단추를 모서리 깎인 네모 금속판 모양으로 (끄면 예전 둥근 젤리 단추, 2026-12-25 둘째 의견)
	"ads": true,             # 보상형 광고 (끄면 광고 버튼이 안 나와요)
	"test_ads": false,       # 켜면 진짜 광고 대신 구글 시험용 광고 (개발·시험용)
	"tester_gift": true,     # 테스터 감사 선물
	"runes": true,           # 룬 떨어뜨리기 (끄면 판에서 룬이 안 나와요. 가진 룬과 끼운 룬은 그대로)
	"stamina": true,         # 스테미나 (끄면 제한 없이 서바이버를 해요. 저장된 값은 그대로)
	"rank_server": true,     # 서버 순위표(닉네임·시즌 보상). 끄면 구글 Play 게임즈 순위표를 써요. 주소 rank_url 이 있을 때만 켜져요
	"coupon": true,          # 쿠폰 입력 (끄면 처음 화면에 쿠폰 단추가 안 나와요)
	"events": false,         # 이벤트 창 (공개 뒤 켜요. 끄면 처음 화면에 이벤트 단추가 안 나와요. 받은 기록은 그대로)
	"attendance": true,      # 30일 출석 똥통 (끄면 처음 화면에 출석 버튼이 안 나와요. 받은 칸은 그대로)
	"leaderboard_debug": false,  # 순위표 화면 아래에 점수 올리기·불러오기 결과 작은 글씨 (문제 찾을 때만, 끄면 안 보여요)
	"mortar": true,          # 포격 똥 (끄면 안 나와요)
	"archer": true,          # 원거리 똥 (끄면 안 나와요)
	"boss_skill_extra": true,  # 보스 두 번째 스킬 (끄면 첫 스킬만)
	"boss_skill": true,      # 보스 고유 스킬 (끄면 보스가 몸으로만 부딪쳐요)
	"combos": true,          # 합체 필살기 (끄면 스킬 두 개를 모아도 합체가 안 나와요. 본 기록은 그대로)
	"odd_day": true,         # 오늘의 황당 규칙 (끄면 처음 화면 단추가 안 나와요. 도장은 그대로)
	"tower": true,           # 무한의 탑 (끄면 처음 화면 버튼이 흐려져요)
	"raid": true,            # 혼자 하는 레이드 (끄면 장 고르기에서 버튼이 흐려져요)
	"power_save_default": false,    # 절전 모드(30fps)를 처음부터 켜 둘지. 주인님이 설정에서 한 번이라도 고르면 그 선택을 따라요
	"sets": true,            # 옷 세트 효과 (같은 세트 옷 3벌·5벌 맞추면 덤 능력치와 개그 대사)
	"daily": true, "user_level": true,           # 매일 미션 (하루 5개, 달성하면 똥전 조금)
	"pets": true,            # 펫 (뽑기·바꾸기, 영웅 옆을 따라다니며 능력치를 더해요)
	"skins": true,           # 똥 모양 스킨 (몸 색·장식 꾸미기, 보스 드랍)
	"stickers": true,        # 무대 스티커 (무대마다 숨은 3개 x 난이도 3단계)
	"badges": true,          # 배지 (업적 메달, 진열대)
	"collection_bonus": true,    # 수집 보유 효과 (도감·배지·스티커·모양을 모으면 작은 보너스)
	"codex": true,           # 똥 도감 (만난 똥 기록, 처음 만나면 작은 똥전)
	"titles": true,          # 칭호 미션 (달성하면 칭호, 끼면 작은 효과)
	"charms": true,         # 코믹 부적 6가지 (끼운 부적 효과). 끄면 부적이 안 먹혀요
	"gags": true,            # 개그 연출 모음 (쓰러짐·레벨업 대사·보스 한마디·졸개 뱅글·옷 상자 소동·결과 칭호). 끄면 모두 사라져요
	"gags_more": true,       # 새 개그 8가지 (구슬 냠냠·보스 마지막 말·방귀 변명·위기 외침·시작 인사·1분 한마디·미션 한마디·웃긴 로딩 도움말). 끄면 사라져요
	"hell_mode": true,       # 지옥 난이도 (끄면 지옥 단추가 사라져요)
	"hard_mode": true,       # 어려움 난이도 (끄면 무대 고르기에서 어려움 단추가 사라지고 모두 일반으로 해요)
	"stage_affinity": true,      # 영웅마다 무대 궁합: 어울리는 무대에선 강하고 안 어울리면 약해져요 (레이드는 제외)
	"hero_stage_lock": false,    # 영웅 해금에 '무대 클리어'도 필요하게 (오픈 때 켜요. 이미 연 영웅은 그대로)
	"stats": true,           # 익명 통계 보내기 (사용자 수·광고 횟수·판 수). 주소 stats_url이 있을 때만 보내요
	"force_update": true,    # 켜면 업데이트 안내 창에 "나중에"가 없어요. 2026-12-01 주인님: 새 버전이면 무조건 업데이트 → 기본 켬
}
## 30일 출석 똥통: 칸마다 똥전 (꼭 30개, 하나에 0 ~ 100000). 개수가 틀리면 파일 전체를 무시해요.
const ATTEND_DAYS := 30
const ATTEND_MAX := 100000
const COUPON_URL_PREFIX := "https://script.google.com/macros/s/"
const NOTICE_MAX := 120      # 처음 화면 알림 글자 수 제한

static var _data := {}           # 검사를 통과한 값만 들어 있어요
static var _started := false
static var _busy := false          # 지금 받는 중
static var _waiters: Array[Callable] = []    # 받기가 끝나면 부를 것들 (로딩 화면이 먼저 시작해도 처음 화면이 결과를 받게)
static var _loaded_cache := false
static var source := "default"   # default / cache / remote (확인용)


## 숫자 값 (범위 안으로 잘라서 줘요)
static func num(key: String) -> float:
	_ensure_cache()
	var spec: Array = NUMBERS[key]
	return clampf(float(_data.get(key, spec[0])), spec[1], spec[2])


## 기능이 켜져 있는지
static func on(key: String) -> bool:
	_ensure_cache()
	var sw: Dictionary = _data.get("switches", {})
	return bool(sw.get(key, SWITCHES[key]))


static func boss_hp_mult(kind: String) -> float:
	_ensure_cache()
	var b: Dictionary = _data.get("boss_hp_mult", {})
	return clampf(float(b.get(kind, 1.0)), BOSS_HP_RANGE[0], BOSS_HP_RANGE[1])


## 서바이버에서 나오지 않게 끈 중간 보스 이름들
static func mid_boss_off() -> Array:
	_ensure_cache()
	return _data.get("mid_boss_off", [])


## 플레이 스토어에 이 앱보다 새 버전이 올라가 있는지 (원격 설정의 latest_version_code 와 비교)
static func update_available(current_code: int) -> bool:
	return int(num("latest_version_code")) > current_code


## 영웅 해금에 필요한 무대 (원격 설정 hero_stage 에 없으면 기본값)
static func hero_stage(id: String, default_stage: int) -> int:
	_ensure_cache()
	var h: Dictionary = _data.get("hero_stage", {})
	return clampi(int(h.get(id, default_stage)), 0, 10)


## 고를 수 있는 나라 (원격 설정 open_countries, 없거나 비면 8개 전부). 지금 고른 나라는 항상 열려 있어요
static func country_open(code: String, current := "") -> bool:
	_ensure_cache()
	var o: Array = _data.get("open_countries", [])
	return o.is_empty() or code == current or o.has(code)


## 30일 출석 똥통 칸마다 똥전 (원격 설정에 없으면 빈 배열 → 게임 기본값)
static func attend_rewards() -> Array:
	_ensure_cache()
	return _data.get("attend_rewards", [])


## 열린 이벤트 번호 (events_open), 이벤트별 똥전 바꾸기 (event_coins). scripts/events.gd
static func events_open() -> Array:
	_ensure_cache()
	return _data.get("events_open", [])


static func event_coins() -> Dictionary:
	_ensure_cache()
	return _data.get("event_coins", {})


## 레이드 보스 이름 (원격 설정 raid_names 에 있으면 그것, 없으면 기본 이름)
static func raid_name(kind: String, fallback: String) -> String:
	_ensure_cache()
	var n: Dictionary = _data.get("raid_names", {})
	var s := String(n.get(kind, ""))
	return s if s != "" else fallback


## 처음 화면에 띄울 알림 (없으면 빈 글자)
static func stats_url() -> String:
	_ensure_cache()
	return String(_data.get("stats_url", ""))


static func rank_url() -> String:
	_ensure_cache()
	return String(_data.get("rank_url", ""))


static func coupon_url() -> String:
	_ensure_cache()
	return String(_data.get("coupon_url", ""))


## 알림 글. 영어일 때는 notice_en, 일본어일 때는 notice_ja(없으면 notice_en)가 있으면 그걸 보여 줘요 (없으면 notice 그대로).
static func notice() -> String:
	_ensure_cache()
	if I18n.is_ja() and String(_data.get("notice_ja", "")) != "":
		return String(_data.get("notice_ja", ""))
	if I18n.is_foreign() and String(_data.get("notice_en", "")) != "":
		return String(_data.get("notice_en", ""))
	return String(_data.get("notice", ""))


## 앱을 켤 때 한 번 불러요 (로딩 화면에서 시작, 처음 화면도 불러요). 받기는 뒤에서 하고, 게임은 기다리지 않아요.
## done 은 받기가 끝나면(성공이든 실패든) 불려요. 성공하면 true.
## 이미 받는 중이면 done 만 줄에 세워서 같은 결과를 받아요. 이미 끝났으면 다시 받지 않고 done 도 안 불러요.
static func fetch(tree: SceneTree, done := Callable(), url := URL) -> void:
	_ensure_cache()
	if _busy:
		if done.is_valid():
			_waiters.append(done)
		return
	if _started:
		return
	_started = true
	_busy = true
	if done.is_valid():
		_waiters.append(done)
	var http := HTTPRequest.new()
	http.name = "RemoteConfigFetch"
	http.timeout = TIMEOUT
	tree.root.add_child.call_deferred(http)
	await http.ready
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200 and apply_text(body.get_string_from_utf8(), true)
		if not ok:
			print("원격 설정: 받지 못해서 ", source, " 값을 써요 (result=%d, code=%d)" % [result, code])
		http.queue_free()
		_finish(ok))
	# 깃허브가 예전 파일을 잠깐 들고 있지 않게, 주소 뒤에 매번 다른 꼬리를 붙여요
	var tail := ("&" if "?" in url else "?") + "t=%d" % Time.get_unix_time_from_system()
	if http.request(url + tail) != OK:
		http.queue_free()
		_finish(false)


## 다시 받기 (앱을 다시 앞으로 가져왔을 때). 받는 중이면 그 결과를 같이 받아요.
static func refetch(tree: SceneTree, done := Callable(), url := URL) -> void:
	if not _busy:
		_started = false
	fetch(tree, done, url)


static func _finish(ok: bool) -> void:
	_busy = false
	var list := _waiters.duplicate()
	_waiters.clear()
	for cb: Callable in list:
		if cb.is_valid():
			cb.call(ok)


## JSON 글을 검사해서 맞으면 적용해요. save 가 참이면 마지막 좋은 사본으로 남겨요.
static func apply_text(text: String, save := false) -> bool:
	var clean = parse(text)
	if clean == null:
		return false
	_data = clean
	_loaded_cache = true    # 이미 새 값이 있으니 예전 사본으로 덮지 않아요
	source = "remote" if save else "cache"
	if save:
		var f := FileAccess.open(cache_path, FileAccess.WRITE)
		if f:
			f.store_string(text)
	return true


## 파일을 읽어 아는 값만 골라내요. 모양이 틀리면 null (그럼 아무것도 바꾸지 않아요).
static func parse(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	var raw = json.data
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	if int(raw.get("format", -1)) != FORMAT:
		return null
	var out := {}
	for key in NUMBERS:
		if raw.has(key):
			if typeof(raw[key]) != TYPE_FLOAT and typeof(raw[key]) != TYPE_INT:
				return null
			out[key] = float(raw[key])
	if raw.has("switches"):
		if typeof(raw.switches) != TYPE_DICTIONARY:
			return null
		var sw := {}
		for key in SWITCHES:
			if raw.switches.has(key):
				if typeof(raw.switches[key]) != TYPE_BOOL:
					return null
				sw[key] = raw.switches[key]
		out["switches"] = sw
	if raw.has("boss_hp_mult"):
		if typeof(raw.boss_hp_mult) != TYPE_DICTIONARY:
			return null
		var b := {}
		for kind in raw.boss_hp_mult:
			var v = raw.boss_hp_mult[kind]
			if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
				return null
			b[String(kind)] = float(v)
		out["boss_hp_mult"] = b
	if raw.has("hero_stage"):
		if typeof(raw.hero_stage) != TYPE_DICTIONARY:
			return null
		var hs := {}
		for k in raw.hero_stage:
			var v = raw.hero_stage[k]
			if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
				return null
			hs[String(k)] = int(v)
		out["hero_stage"] = hs
	if raw.has("open_countries"):
		if typeof(raw.open_countries) != TYPE_ARRAY:
			return null
		var oc := []
		for k in raw.open_countries:
			oc.append(String(k))
		out["open_countries"] = oc
	if raw.has("mid_boss_off"):
		if typeof(raw.mid_boss_off) != TYPE_ARRAY:
			return null
		var off := []
		for k in raw.mid_boss_off:
			off.append(String(k))
		out["mid_boss_off"] = off
	if raw.has("attend_rewards"):
		if typeof(raw.attend_rewards) != TYPE_ARRAY or raw.attend_rewards.size() != ATTEND_DAYS:
			return null
		var rw := []
		for v in raw.attend_rewards:
			if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
				return null
			rw.append(clampi(int(v), 0, ATTEND_MAX))
		out["attend_rewards"] = rw
	if raw.has("events_open"):    # 열린 이벤트 번호 ["open", "dl_100k"]
		if typeof(raw.events_open) != TYPE_ARRAY:
			return null
		var eo := []
		for k in raw.events_open:
			if typeof(k) != TYPE_STRING:
				return null
			eo.append(String(k))
		out["events_open"] = eo
	if raw.has("event_coins"):    # 이벤트별 똥전 {"dl_100k": 2000}
		if typeof(raw.event_coins) != TYPE_DICTIONARY:
			return null
		var ec := {}
		for k in raw.event_coins:
			if typeof(raw.event_coins[k]) != TYPE_FLOAT and typeof(raw.event_coins[k]) != TYPE_INT:
				return null
			ec[String(k)] = clampi(int(raw.event_coins[k]), 0, 100000)
		out["event_coins"] = ec
	if raw.has("raid_names"):    # 레이드 보스 이름 {"mutant": "...", "octo": "..."}
		if typeof(raw.raid_names) != TYPE_DICTIONARY:
			return null
		var rn := {}
		for k in raw.raid_names:
			if typeof(raw.raid_names[k]) != TYPE_STRING:
				return null
			rn[String(k)] = String(raw.raid_names[k]).strip_edges().left(16)
		out["raid_names"] = rn
	if raw.has("coupon_url"):    # 쿠폰 서버 주소 (구글 Apps Script 웹앱만, 비우면 쿠폰 단추가 안 나와요)
		if typeof(raw.coupon_url) != TYPE_STRING:
			return null
		var cu := String(raw.coupon_url).strip_edges()
		if cu != "" and not (cu.begins_with(COUPON_URL_PREFIX) and cu.length() <= 300):
			return null
		out["coupon_url"] = cu
	if raw.has("rank_url"):    # 순위표 서버 주소 (구글 Apps Script 웹앱만, 비우면 구글 순위표를 써요)
		if typeof(raw.rank_url) != TYPE_STRING:
			return null
		var ru := String(raw.rank_url).strip_edges()
		if ru != "" and not (ru.begins_with(COUPON_URL_PREFIX) and ru.length() <= 300):
			return null
		out["rank_url"] = ru
	if raw.has("stats_url"):    # 통계 서버 주소 (구글 Apps Script 웹앱만, 비우면 통계를 안 보내요)
		if typeof(raw.stats_url) != TYPE_STRING:
			return null
		var su := String(raw.stats_url).strip_edges()
		if su != "" and not (su.begins_with(COUPON_URL_PREFIX) and su.length() <= 300):
			return null
		out["stats_url"] = su
	if raw.has("notice"):
		if typeof(raw.notice) != TYPE_STRING:
			return null
		out["notice"] = String(raw.notice).strip_edges().left(NOTICE_MAX)
	if raw.has("notice_en"):
		if typeof(raw.notice_en) != TYPE_STRING:
			return null
		out["notice_en"] = String(raw.notice_en).strip_edges().left(NOTICE_MAX)
	return out


static func _ensure_cache() -> void:
	if _loaded_cache:
		return
	_loaded_cache = true
	if FileAccess.file_exists(cache_path):
		apply_text(FileAccess.get_file_as_string(cache_path), false)


## 확인용: 처음 상태로 되돌려요
static func reset() -> void:
	_data = {}
	_started = false
	_busy = false
	_waiters.clear()
	_loaded_cache = false
	source = "default"
