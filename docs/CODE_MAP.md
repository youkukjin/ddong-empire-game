# CODE_MAP — 어디에 뭐가 있나 (경로·함수명 위주)

Godot 4.7 / GDScript. 규칙 숫자는 `*_rules.gd`에 모여 있어요. 게임 내용 요약은 [GAME_SPEC.md](GAME_SPEC.md).

## 1. 디렉터리
| 경로 | 내용 |
|---|---|
| `scenes/title/` | loading_screen(첫 화면, 설정 미리 받기) · title_screen · chapter_select(무대 고르기: 안내 `StageInfo`·큰 `Btn_서바이버`=전투 시작·캐릭터/옷장/레이드/미션 줄) · mission_tabs(미션 탭) · attendance_ui · ranking · profile · shop(숨김) |
| `scenes/survivor/` | **메인 게임**. survivor.gd(화면·입력·UI) · survivor_rules.gd(모든 규칙·데이터) · skill_fx.gd(스킬 효과 3D 모양 모음: `SkillFx.put(parent, "ice", pos)`·`mesh(id)`·`mat()`, 전부 코드로 만든 메시 하나짜리라 가벼움, 사라지기는 `Kit.fade`, 새 모양은 `_build`와 `warm_up`에 추가, 확인 tests/skill_motion_shots.gd(끝에 evo를 붙이면 진화 모습)) · view3d_survivor.gd(3D 그리기; 영웅 위치 표시 `_build_hero_mark`·`_update_hero_mark` = 발밑 고리+머리 위 화살표, no_depth_test라 스킬에 안 가려짐, 확인 tests/hero_visible_shots.gd) · hero_models.gd(캐릭터 3D·Gag 몸짓) · icon3d.gd(스킬 아이콘) · death_portrait.gd(결과 창 쓰러진 영웅 3D 그림, `DeathPortrait.make(hid,size)`, 눈은 Kit.eye의 meta `eye_r`로 찾아 X자 처리, 확인 tests/death_shots.gd) · hero_select(영웅 카드 `HeroRow`, 능력치 칸 `_draw_stats`, 줄 높이 `TOP_H`+`STAT_H`+`BTN_H`, 옆으로 한 장씩 넘김 `_scroll`·`_snap`·`_go_page`, 원형 3D 대기 무대 `_build_ring`·`_process`, 스킬 타일 `SkillTile`·룬 보석 `RuneGem`·3D 그림은 보이는 카드 근처만 `_icons_near`) · hero_stats.gd(`HeroStats.of(hid)` = 실제 판과 같은 순서로 `Rules` 꾸며 능력치·전투력 계산, 확인 tests/hero_stats_shots.gd) · forge · wardrobe · skill_card · runes.gd(룬 데이터) · rune_ui.gd · item_nav.gd · result_items.gd(결과 창 주운 아이템 칸: `ResultItems.entries()`·`make()`, 데이터는 rules.runes_got·outfits_got·eaten + survivor.gd `_new_runes`·`_new_outfits`, `show_panel(..., extra, items)`로 끼움, 확인 tests/result_items_test.gd·result_items_shots.gd) |
| `scenes/story/story_book.gd` | 세로 그림 이야기책 + 장별 놀이 |
| `scenes/chapter1~8/` | 옛 가로 놀이판(메뉴에서 안 열림). stageN.gd / stageN_rules.gd / view3d_chN.gd |
| `scripts/` | 공통: save_data(Save) · remote_config · power_saver(프레임 제한·절전 모드·스틱 감도/데드존·효과 줄이기) · cloud_save · play_update · ads · ad_config · attendance · screen_mode · game_session · app_version · chapters · stage_base |
| `scripts/art/` | cute.gd(Cute: 색·버튼·창·touch_scroll·paper) · title_logo · flag_icon · prince · backdrop |
| `scripts/view3d/` | kit3d(툰+크레용 셰이더, 입체 음영·반질 점은 `TOON_CODE`, 스르르 사라지기는 꼭 `Kit.fade(node,t)`: gl_compatibility는 `GeometryInstance3D.transparency`를 무시함) · stage_view · side_view · dragon_3d · prince_3d · village_scene |
| `scripts/audio/sound.gd` | 효과음·배경음(재생/합성 곡 이름 = 무대 music 키) |
| `scripts/battle/` | 옛 5~7장 싸움 공통 |
| `config/` | remote_config.json(원격 설정) + README.md(키 설명) |
| `android-plugin/` | 직접 만든 플러그인: ddong-admob · ddong-pgs(플레이 게임즈 저장) · ddong-update(인앱 업데이트). 빌드 `tools/build_*_plugin.sh`, 결과는 `addons/ddong_*` |
| `tools/` | build_android.sh · build_play_aab.sh · make_icon · music/compose.py(오케스트라 곡 합성, TENSION 표로 서바이버 곡만 템포↑·낮은 현 반복·4마디 고조 얹음 — 2026-12-06 긴장감) |
| `tests/` | 자동 확인(`*_test.gd`)과 캡처 도우미(`*_shots.gd`) |
| `docs/` | 이 문서들 + skill-attack-types · rune-system · play-in-app-update · play-games-setup · admob-setup · privacy-policy |

## 2. 서바이버 핵심 (`scenes/survivor/survivor_rules.gd`, 약 2,500줄)
| 찾는 것 | 위치(상수·함수) |
|---|---|
| 무대 10곳 데이터 | `const STAGES` (name·mult·coin·props·music·final·boss_line), `set_stage()`, `is_dragon_stage()`, `is_god_stage()`, `stage_mult()` |
| 무대별 보스 이름·색 | `STAGE_BOSSES`, `MID_BOSSES`(1분 단위), `BOSS_NAMES`, `boss_name()` |
| 캐릭터 | `HEROES`, `HERO_KITS`(캐릭터별 스킬 6개), `HERO_PASSIVES`, `HERO_WEAPONS`(이름·맛), `GOD_INFO`(각성), `set_hero()` |
| 스킬 정의 | `WEAPONS`, `BASE_WEAPONS`, 발사·효과는 `_weapons()` → `_new_weapons()` / `_unique_weapons()`, 투사체 `_shoot()`/`_move_shots()`, 범위 `_strike()`/`_strike_pop()` |
| 스킬 설명·피해 표 | `weapon_desc()`, `upgrade_text()`, `skill_power()`, `skill_hit()`, `DMG_LINE`, `damage_report()` |
| 능력치·특성 | `PASSIVES`, `TRAITS`, `trait_choices()`, `_apply_trait()` |
| 레벨업 | `xp_needed()`, `choose(i)` |
| 한 틱 | `tick(delta, move)` → `_spawn`, `_move_enemies`, `_weapons`, 이벤트 배열(ev) 반환 |
| 적 | `spawn_enemy()`, `damage()`, `_on_kill()`, `power_mult()`(무한 모드), `overtime()` |
| 보스 | `boss()`, `BOSS_CATCHUP_DIST`(먼 보스 따라오기) |
| 각성 | `awaken()`, `god_need()`(각성 횟수별 필요 처치 수), `_god_burst()`, `GOD_*` |
| 부활 | `can_revive()`, `revive()` (원격 설정 revive_*) |
| 성장 | `HERO_LV_MAX=100`, `HERO_GROWTH`, `SKILL_LV_MAX=50`, 초월 `SKILL_STAR_MAX=5`/`HERO_STAR_MAX=3`(`skill_star`, `hero_star`, `apply_hero_star()`, 비용 `skill_star_cost()`/`hero_star_cost()`, 저장 `Save.skill_star/hero_star/star_up_*`, 3D 오라 `view3d_survivor.set_hero_star`), `SKILL_DMG_PER=0.05`, `skill_lv_cost()`(강화 똥전은 원격 `upgrade_cost_mult` 1.2 곱, 캐릭터 Lv·스킬·옷 강화 공통), `apply_skill_levels()`, `apply_hero_level()` |
| 코믹 부적 | 데이터·미션·끼우기 scenes/survivor/charms.gd(`ORDER`·`DATA`·`owned`·`equipped`·`equip`, 미션 숫자는 `Titles` 카운터 재사용, 새 카운터 `storms`), 3D 모양 charm_models.gd, 창 charm_ui.gd(`CharmUI.open`)·단추 hero_select.gd `_open_charm`, 판 안 survivor_rules.gd "코믹 부적" 부분(`apply_charm`·`_charm_tick`·`_charm_rescue`·`_charm_storm`·`_charm_block`·`charm_dmg`; 피해 3곳에 `_charm_block`, tick 끝에 `_charm_rescue`, 똥전은 `earned_coins`), 연출 view3d_survivor.gd `on_charm_tissue/signal/bidet/pop`·`_charm_follow`, 이벤트 survivor.gd `charm_*`, 저장 `charm_<영웅>`(survivor 칸), 원격 `charm_*`·`switches.charms`, 확인 tests/charms_test.gd·charms_shots.gd, 표 docs/charms.md |
| 옷 세트·칭호 | 세트 `OUTFIT_SETS`·`set_status()`·`set_of_hero()`·`fx_text()`·`apply_equip`이 `set_info`에 담아 `_add_fx`로 적용(survivor_rules.gd), 옷장 맨 위 `SetBox`(wardrobe.gd), 판 시작 개그 `_set_gag()`(survivor.gd). 칭호 scripts/titles.gd(`LIST`·`record_run`·`equipped`·`current_fx`, 저장 `[titles]`), 화면 scenes/title/titles_ui.gd(처음 화면 `Btn_미션`→탭 `scenes/title/mission_tabs.gd`로 매일·칭호 오감, 빨간 점 `MissionTabs.has_news()`), 결과 `_new_titles`, 적용 `apply_title`. 원격 set_power·title_power·switches.sets/titles, 문서 docs/outfit-sets-titles.md, 확인 tests/titles_test.gd·set_shots.gd·titles_shots.gd |
| 옷 세트·칭호 | 세트 `OUTFIT_SETS`·`set_status()`·`set_of_hero()`·`fx_text()`·`apply_equip`이 `set_info`에 담아 `_add_fx`로 적용(survivor_rules.gd), 옷장 맨 위 `SetBox`(wardrobe.gd), 판 시작 개그 `_set_gag()`(survivor.gd). 칭호 scripts/titles.gd(`LIST`·`record_run`·`equipped`·`current_fx`, 저장 `[titles]`), 화면 scenes/title/titles_ui.gd(처음 화면 `Btn_미션`→탭 `scenes/title/mission_tabs.gd`로 매일·칭호 오감, 빨간 점 `MissionTabs.has_news()`), 매일 미션 화면 scenes/title/daily_ui.gd, 결과 `_new_titles`, 적용 `apply_title`. 매일 미션 scripts/daily_missions.gd(`POOL`(12개, "set": true는 서로 다른 영웅 수)·`todays()`·`claim()`·`record()`·`bump()`(레이드·옷 강화, raid_select/wardrobe에서 부름)·`record_run_extra()`(survivor.gd `_finish`: 영웅·원거리 처치), 저장 `[daily]`, 화면은 daily_ui.gd(칭호 화면과 분리)), 원격 set_power·title_power·daily_reward_mult·switches.sets/titles/daily, 문서 docs/outfit-sets-titles.md, 확인 tests/titles_test.gd·set_shots.gd·titles_shots.gd |
| 대장간·옷장 | (지옥 옷: EQUIP `hell:true`, `is_hell_outfit()`, 출처 hell_mid/hell_final, 모양 hero_models `_hard_gear`) `FORGE`, `forge_cost()`, `EQUIP`(영웅당 9벌, retired=옛 공용, 모양은 hero_models `_equip_models`, 모자는 영웅 `_top`에 맞춰 1.3배), `EQUIP_SLOTS`, `retired_equip()`, 환불 `Save.migrate_equip_split`, 옷 드랍 `_outfit_drop()`·`outfit_source()`(옷값→나오는 곳)·땅 아이템 kind `outfit`·`Save.grant_equip()`(구매 `buy_equip`은 없앰), 확률 원격 `outfit_p_mid/final/high`, 옷 강화 `outfit_max_lv()`·`outfit_up_cost()`·`outfit_mult()`·`outfit_desc()`·`equip_fx()`(등급별 FLAT_REGEN/FLAT_HP)·`apply_equip(ids, levels)`, 저장 `Save.equip_level/buy_equip_up`(키 `eq_lv_<id>`), 원격 `outfit_up_gain/cost`, 화면 wardrobe.gd `_up()`, 메뉴 영웅 옷 입히기 `HeroModels.worn_ids(hid)`·`make_dressed(hid)`(hero_select·chapter_select·ranking), 어려움 전용 옷 `is_hard_outfit()`·EQUIP의 `hard:true`·`outfit_source` hard_mid/hard_final·`_outfit_roll()`(원격 `outfit_p_hard_*`)·모양 hero_models `_hard_gear`, 옷장 목록 스크롤 `RowScroll`, 어려움 전용 룬 `Runes.is_hard()`·rid 끝 "!"·`HARD_VALUES`·`hard_odds()`·`plan_run(…, hard)`·저장 키 `rune_<kind>_<g>h`, 확인 tests/hard_outfit_shots.gd |확인 tests/menu_dressed_shots.gd |
| 설사·냄새 상태 | `_soak()`, `_stink()`, `DOT_*`, `SOAK_*` |
| 균형 | survivor_rules.gd `HERO_INNATE`(통특성)·`HERO_POWER`(영웅별 기본 피해 보정)·`STAGES[].coin`(무대 똥전 배수), 점검 tests/balance_sim.gd(봇 시뮬)·tests/balance_test.gd(표 확인), 표·규칙 docs/BALANCE.md |
| 똥 폭풍 3단계 (탑: survivor_rules `tower_storm_stage()`·`tower_storm_rate()`, 층-1 단계, 원격 tower_storm·tower_storm_mult, 같은 "storm" 이벤트·연출 재사용, 시험 tests/tower_test) | survivor_rules.gd `storm_time()`(1단계 시작)·`storm_stage_at(t)`·`storm_rate_at(t)`(단계별 피해, 3단계는 분마다 +25%), `storm_stage` 변수, tick의 "storm" 이벤트(stage). 화면 survivor.gd `storm_label`(시간 카드 아래, 최고 기록 글자 자리 대신 "똥폭풍 N단계"). 원격 설정 storm_start_min·storm_step_min·storm_dmg1~3·storm_late_min/mult(9분 이후 3단계 배수). 8분 이후 적 강화는 survivor_rules `spawn` 근처 late_* (late_start_min·late_hp_mult·late_dmg_mult). 가장자리 연출: scripts/art/storm_edge.gdshader(uniform level 0~3) + survivor.gd `_show_storm_tint(stage)`가 hud_root 맨 뒤 ColorRect에 얹고 level을 1.5초 트윈. 폭풍 카메라 멀어짐: view3d_survivor.gd `_storm_zoom`(_place_camera). 시험 survivor_rules_test, 캡처 tests/storm_shots.gd·tests/storm_edge_shots.gd |
| 보스 스킬 | survivor_rules.gd `BOSS_SKILLS`·`boss_skill_zones`(모양 circle/donut/lane)·`_boss_skill_tick`(이벤트 bskill_warn/bskill_fire), 그림 view3d_survivor.gd `bskill_warn/fire/clear`·`_bskill_impact`(터질 때 3D 충격파·파편)(+ `_sync_boss` 떨림), 이벤트 처리 survivor.gd, 원격 설정 boss_skill_dmg·boss_skill_cd·switches.boss_skill, 표 docs/boss-skills.md, 확인 tests/boss_skill_test.gd. 두 번째 스킬 = BOSS_SKILLS `*_b`(skill_n으로 번갈아), 원거리 똥 = `_archer_ok/_archer_step/_eshots_tick`(eshots 목록, 이벤트 eshot_warn/eshot/eshot_cancel)·view3d `eshot_warn/_sync_eshots`, 원격 archer_*·boss_skill_extra*, 확인 tests/archer_test.gd, 캡처 tests/archer_boss_shots.gd. 포격 똥(범위 원거리) = `_mortar_ok/_mortar_step`(이벤트 mortar_warn/mortar_fire, 그림은 bskill 재사용, 원격 mortar_*, 캡처 tests/mortar_shots.gd) |
| 스테미나 | `scripts/stamina.gd`(회복 계산 `current()`·`seconds_to_next()`·`spend()`·`add()`, 광고 충전 `_ad_used`, 시작 단추가 부르는 `Stamina.gate(self, then)`과 부족 창), 표시 `scripts/stamina_badge.gd`(`StaminaBadge.make(pos)`, 안쪽 클래스 `Bolt`=직접 그린 번개; stamina.gd와 서로 preload 하면 순환이라 badge 쪽은 load). 문 지키는 곳: chapter_select 전투 시작·hero_select 시작·wardrobe·forge 시작 단추(레이드 `_go_fight`는 안 지킴). 표시 붙인 곳: title_screen `_add_mode_buttons` 끝·chapter_select 제목 옆. 원격 stamina_*·switches.stamina, 시험 tests/stamina_test.gd, 캡처 tests/stamina_shots.gd |
| 레이드 | 보스 표 `RAID_BOSSES`(kind→원격 설정 칸·동그라미 수·반지름), `raid_pick`(창에서 고른 보스)·`start_raid(kind)`·`raid_rings`(동시 예고), 두 번째 보스 "octo" 모델 `scripts/view3d/octo_3d.gd`, 고르기 `raid_select.gd` ORDER, 처음 화면 단추 `title_screen.gd` RaidButton, 새 보스는 이 표+BOSS_NAMES+모델+raid_select ORDER에 더하기. survivor_rules.gd `raid_mode`(창이 켜는 한 번짜리 깃발)·`start_raid()`·`_raid_tick`·`_raid_slam`·"mutant" 적(체력은 Remote raid_boss_hp, 배수 안 곱함)·`outcome()` WIN/LOSE. 화면 survivor.gd `_finish_raid`·`toggle_pause`(포기하기)·`raid_warn` 이벤트, 보스 모델 `scripts/view3d/mutant_3d.gd`(전투 view3d `_make_mutant`와 레이드 창 그림이 같은 모델을 씀)·예고 동그라미 view3d `raid_warn`. 창 `scenes/survivor/raid_select.gd`(두 칸 카드 `_info_card`/`_row`, 아이콘 `RaidIcon` 안쪽 클래스(kind: heart·warn·skull·clock·chest·crown·ticket·gift·video·sword·arrow_l/r·sparkle), 하늘 `RaidSky`; 상태별 캡처 tests/raid_shots.gd, 캡처 screens/raid-ui), 저장 Save `raid_begin(kind)/raid_end/raid_tries_today(kind)`(횟수는 보스마다 따로, 돌연변이는 옛 키 date·tries 그대로)(무료 1번 뒤엔 Ads place "raid" 광고, 클리어하면 Runes.add 고급 룬), 곡 raid(compose.py t_raid), 체력 계산 tests/raid_sim.gd |
| 오늘의 황당 규칙 | 규칙표·도장·보상: `scripts/odd_day.gd`(RULES 7개·STAMP_REWARDS·`clear(id)`·`today_rule()`·`fake_today/fake_weekday` 시험용). 판: survivor_rules.gd "오늘의 황당 규칙" 구역(`odd`·`start_odd`·`odd_modify`·`odd_spawn_mult`·`_odd_tick`(똥비)·얼음 바닥은 tick 이동 부분, `Rules.odd_mode`·`from_odd` 정적 변수, 시간 지나면 outcome WIN). 화면 survivor.gd `odd_id`·`_finish_odd`·`_odd_give_up`. 창 `scenes/survivor/odd_select.gd`(3D 그림 `scripts/view3d/odd_3d.gd`, 도장판), 처음 화면 단추 title_screen.gd `_add_odd_button`, 캐릭터 고르기 hero_select `_from_odd`. 아이템 떨어짐 연출 view3d_survivor `_sync_items`의 `fall`. 시험 tests/odd_day_test.gd·캡처 tests/odd_day_shots.gd. 도장 전용 몸 색 skins.gd `stamp: true`. 번역은 assets/i18n/en·ja.json |
| 합체 필살기 | 표·도감 저장: `scripts/combos.gd`(LIST 16개, `partner_of`, `mark_seen`, 저장 [combo] seen_<id>). 규칙: survivor_rules.gd "합체 필살기" 구역(`_combo_tick`(tick 끝)·`_combo_fire`·`combo_next`·`_combo_hint`(새 스킬 카드 글), "combo" 이벤트). 화면: survivor.gd 이벤트 "combo"(이름 impact·첫 발견 설명·`mark_seen`), view3d_survivor.gd `combo_fire`, 3D 조각 `scripts/view3d/combo_fx.gd`. 수집 화면 "합체" 탭 collection_ui.gd `_build_combos`. 원격 switches.combos·combo_cd·combo_dmg. 시험 tests/combo_test.gd·캡처 tests/combo_shots.gd |
| 무한의 탑 | 층을 하나씩 올라가는 모드, 층 수는 끝없음. 규칙은 survivor_rules.gd "무한의 탑" 구역: `tower`·`start_tower(층)`·`tower_floor`·`_tower_tick`(보통 층 `tower_floor_sec`초 버티기, 5층마다 중간 보스·10층마다 대마왕을 잡아야 다음 층, 보스 층은 `tower_boss_timeout` 뒤 사라지고 통과)·`_tower_clear`(졸개 쓸림·체력 `tower_heal` 회복·`tower_floor` 이벤트)·`tower_power()`(1+직선 `tower_lin`+가속 `tower_acc`·층^1.7, 끝없이 세짐, 거기에 `tower_streak()`: 이번 도전에서 연속으로 올라간 층 `tower_streak_floors`(3)개마다 `tower_streak_mult`(1.4)배씩 곱, 15단계에서 멈춤)·`tower_pace()`(10에서 멈춤)·`tower_cond`(빠른 적·떼거리·단단한 적 중 한 가지, `tower_modify`)·체크포인트(10층 깨면 `tower_checkpoint_new`). 탑에서는 `overtime()`=0이라 똥폭풍·무한 모드·광고 부활·포위 공격이 없어요. 체크포인트 때 `tower_snapshot`(층·영웅·레벨·고른 카드 `tower_picks`)을 Save `tower_set_snapshot`([tower] snap)에 저장하고 같은 영웅·같은 층 시작이면 `_tower_restore`가 그대로 다시 적용해요(저장 없거나 다른 영웅이면 `tower_catchup_lv`만큼 레벨을 미리 올려 카드를 골라요). 화면 survivor.gd `tower_run`·`_finish_tower`(똥전 `tower_coin_floor`×깬 층, 최고 기록을 넘으며 처음 지난 `tower_rune_every`층마다 룬 1개)·`_tower_give_up`·HUD 층 표시·`tower_floor` 이벤트. 창 `scenes/survivor/tower_select.gd`(레이드 창의 하늘·아이콘을 빌려 씀, 3D 돌탑 `scripts/view3d/tower_3d.gd`), 캐릭터 고르기는 hero_select `_from_tower`, 처음 화면 TowerButton(title_screen.gd). 저장 Save `tower_begin/tower_end/tower_tries_today/tower_best/tower_start_floor`([tower]), 하루 `tower_daily_limit`(무료 `tower_free`, 나머지 Ads place "tower"), 원격 switches.tower. 시험 tests/tower_test.gd·균형 tests/tower_sim.gd·캡처 tests/tower_shots.gd · 순위표: rank.gd `TOWER_STAGE`(10)·`submit_tower`(점수=층수, 서버 Code.gs도 10번 허용), ranking.gd 맨 끝 쪽 `_is_tower()`, 탑 창 "순위표" 단추는 `Rules.rank_from_tower` 를 켜고 ranking 을 열면 `_tower_only`(탑만, 닫으면 탑 창) |
| 룬 | `scenes/survivor/runes.gd`: `GRADES`, `KINDS`, `LEGENDS`, `odds(stage)`, `plan_run()`, `pick_up()`, `merge()`, `fx_of()` / UI는 `rune_ui.gd` |
- 새 스킬 추가 순서: WEAPONS(barbell 아령 던지기=원거리 시작 무기, 또는 _unique_weapons 분기) → HERO_KITS → weapon_desc/DMG_LINE → view3d_survivor(모양, LOOK_SIZE) → icon3d(아이콘) → docs/skill-attack-types.md.
- 새 무대 추가: STAGES에 항목 + view3d_survivor props 장식 + sound.gd 곡 + (final이면 보스 분기).

## 3. 저장·원격·플러그인
| 파일 | 역할 |
|---|---|
| `scripts/save_data.gd` (`Save`) | `get_value/set_value`(user://save.cfg, 섹션 progress·survivor·meta), `survivor_coins`, `skill_level`, `hero_level`, `forge_level`, `equipped`, `export_text/import_text`, `progress_score`(클라우드 비교), `grant_tester_gift`. 테스트는 `Save.path` 바꿔 씀 |
| `scripts/cloud_save.gd` (오토로드 CloudSave) | 플레이 게임즈 업로드/내려받기·로그인 재시도. 플러그인 `DdongPgs`. 설정 `cloud_config.gd` |
| `scripts/name_filter.gd` | 닉네임 비속어 검사 `is_bad()`(욕설·비하·성적 표현·초성·띄어쓰기·숫자/기호 우회, '똥' '방귀'는 허용). profile.gd 저장 때와 save_data.set_nickname이 부름. 시험 name_filter_test |
| `scripts/leaderboard.gd` | 세계 순위표(플레이 게임즈 순위표): 점수 올리기(submit, 판 끝에 survivor.gd가 부름)·불러오기·읽기. 플러그인 `submit_score`·`load_board`·신호 `board_loaded/failed`. ID는 `cloud_config.gd` BOARD_IDS(시즌 1)·BOARD_SETS(시즌별 묶음, 원격 설정 leaderboard_season 으로 고름, 비면 앞 시즌), 이 기기 기록은 `save_data.gd` sync_board_season 이 시즌 오르면 비움. 화면 `scenes/title/ranking.gd`(탭 없이 한 화면: 구글 연동이면 세계 순위 목록+내 줄 파란 테두리, 아니거나 못 불러오면 이 기기 기록). 순위표 화면을 열면 옛 기록도 올림, 비면 3초 뒤 한 번 다시 불러옴, 아래 작은 진단 줄(올리기 결과·불러온 인원, 원격 설정 switches.leaderboard_debug 로 끔). 시험 leaderboard_test |
| `scripts/coupon.gd` · `scenes/title/coupon_ui.gd` | 쿠폰: 서버(구글 Apps Script, `tools/coupon-server/Code.gs`)에 코드·기기 번호를 물어 보상을 받고 상한으로 자름, 틀리면 60초 쉬기. 주소는 원격 설정 `coupon_url`(비면 단추 없음). 창 `CouponUI.open`, 처음 화면 아래 작은 단추 줄(`_small_row`). 설명 docs/coupon.md, 시험 coupon_test + fake_coupon_server.py |
| `scripts/gift.gd` | 운영 선물(2026-12-18): 켤 때 `action=gifts`로 이 기기 번호 앞 보류 선물을 받아 적용(`apply_list`, 한 건 상한 10만·한 번에 5개·받은 번호 `gift/done`에 저장)하고 `gift_ack`로 알림. 안내 창은 title_screen `_on_gifts`, 번호 표시·복사는 쿠폰 창. 서버는 ops-server `Gift` 모듈(`?page=gift`). 설명 docs/gift-by-id.md, 시험 gift_test + fake_gift_server.py |
| `scripts/rank.gd` | 서버 순위표(2026-12-11): `Rank.submit`(판 끝, survivor.gd, 서명 `make_sig` 달아 서버 `tools/rank-server/Code.gs`로, 실패하면 save [rank] pending에 무대·난이도별 최고만 모아 `flush`가 처음 화면/다음 판에 재시도, 지난 주 건 버림(주 번호 `_ym`=월요일 날짜 일수))·`load_board`+`parse`(순위표 화면)·`claim_reward`(끝난 시즌 보상, 처음 화면 `_on_season_reward` 창, 서버 '수령' 탭+save claimed 로 한 번). 주소 `rank_url`, 스위치 `rank_server`, `rank_epoch`·`season_reward_*`. 켜지면 `leaderboard.gd`(구글)는 안 씀(폴백). 화면 `ranking.gd` `_fill_server`·`시즌 보상` 단추. 설명 docs/rank-server.md, 시험 rank_test + fake_rank_server.py(서버 금칙어가 name_filter와 같은지도 확인) |
| `scripts/stats.gd` | 익명 통계: `Stats.count("ad_revive"/"run")`로 날짜별 횟수를 save [stats] pending에 모으고, 처음 화면이 원격 설정을 받은 뒤 `Stats.flush`가 서버(`tools/stats-server/Code.gs`, 구글 시트)로 보내요(성공하면 비움, 실패하면 남김). 광고는 `ads.gd` `_end`, 판은 `survivor.gd` `_setup`에서 셈. 주소 `stats_url`, 스위치 `stats`. 운영 화면 = Code.gs `dashData`+`DASH_HTML`(비밀번호 `PASSWORD`). 설명 docs/stats.md, 시험 stats_test + fake_stats_server.py |
| `scripts/remote_config.gd` (`Remote`) | `fetch/refetch`, `num(key)`, `on(switch)`, `boss_hp_mult`, `attend_rewards`, `notice`, `update_available`. 범위·키 목록 `NUMBERS/SWITCHES`. 파일 틀리면 전체 무시 |
| `scripts/play_update.gd` (오토로드 PlayUpdate) | 인앱 즉시 업데이트, 플러그인 `DdongUpdate` |
| `scripts/ads.gd` + `ad_config.gd` | 보상형 광고 `show_rewarded(parent, place, done)`, places: revive·double_coins·reroll·raid·tower·stamina. 진짜 ID 적용(`USE_TEST_ADS=false`), 원격 switches.test_ads 로 시험 광고 전환. 광고 호출은 ads.gd 한 곳 |
| `scripts/events.gd` | 이벤트 목록 `LIST`, `claim(id)` 한 번만, `open_list()` (원격 설정 events_open). 화면 `scenes/title/events_ui.gd`, 시험 tests/events_test.gd |
| `scripts/attendance.gd` | 30일 출석 `claim()`, `sync_season()` |
| `scripts/app_version.gd` | `VERSION_CODE`·`VERSION_NAME`(export_presets.cfg와 같아야 함, 빌드 스크립트가 자동으로 맞춤). 처음 화면 오른쪽 아래 `VersionLabel`이 "v0.25.19 (137)"로 보여 줌 |

## 4. 꼭 지킬 규칙
| 규칙 | 방법 |
|---|---|
| 꽉 찬 화면 | 새 메뉴 화면은 `ScreenMode.fit(self)`(가운데·바탕 끝까지). 서바이버 HUD는 `pin_edges`로 위/아래 끝 |
| 팝업 스크롤 | 새 ScrollContainer 목록엔 `Cute.touch_scroll(root)` 호출(안 하면 Panel/Button이 터치를 막음) |
| 글꼴 | Jua + Symbols-DejaVuBold fallback. 글꼴에 없는 기호 금지(•·×→∞ 외 새 기호는 확인) |
| 글씨 크기 | 작은 글씨는 키운 값 기준(PR #46), 글자 겹침은 긴 폰 fit 덮어쓰기 주의(PR #75) |
| 게임 화면 문구 | "원작/제안" 같은 출처 표시 넣지 않기 |
| 진화 연출 | 글자 넣지 않기 |
| 어린이 앱 | 성적 연상 모양 금지(뚫어뻥·간헐천 등 둥글게) |
| 헤드리스 | 3D는 `can_show()`가 거짓이면 생략(더미 렌더러). 테스트 입력은 `get_final_transform()`으로 좌표 변환 |
| 개인정보 | 원격 설정·저장소에 이름·광고 ID·비밀번호 넣지 않기. 업로드 열쇠는 저장소 밖 |

## 5. 테스트 실행
Godot 4.7 바이너리: GitHub 릴리스 `Godot_v4.7-stable_linux.x86_64.zip`.
```
godot --headless --path . -s tests/<이름>_test.gd     # 끝에 "모든 확인 통과" 가 나와야 함
godot --headless --path . --import                    # 처음 한 번
```
- 공통 `tests/test_base.gd`(TestBase: `_run()`을 채움, 실패 수 집계). SCRIPT ERROR가 떠도 "통과"가 찍힐 수 있으니 `| grep -i "error"`로 함께 확인.
- 창 오터치 방지: `Cute.input_shield(창)`(투명 방패, 원격 설정 ui_input_lock)·`Cute.input_locked`. show_panel·레벨업 카드·룬·레이드 창에 적용, 카드 뒤 손가락 이어짐은 survivor.gd `_held_idx`
- 주요 테스트: input_lock_test, survivor_test, survivor_rules_test, rune_test, story_test, story_touch_test, touch_scroll_test, remote_config_test, cloud_save_test, leaderboard_test, play_update_test, ads_test, attendance_test, tester_gift_test, stage1~8_test, battle_test, smoke_test, sound_test.
- 긴 실행(전체 테스트·빌드)은 클라우드에서 바로(주인님 결정).

## 6. 캡처 도우미 (창 모드, xvfb)
```
xvfb-run godot --path . --resolution 720x1280 -s tests/<이름>_shots.gd -- <저장 폴더>
```
- 종류: screenshots(전체) · font_shots · title_bright_shots · attendance_shots · rune_shots · stage67_shots · story_shots · evo_shots(진화) · gag_shots(몸짓) · gags_shots(개그 7가지) · wardrobe_shots · odds_shots(옷 확률 창) · kid_awaken_shots · overlap_shots · loading_shots · update_shots · skill_gallery.
- 결과는 프로젝트 파일 `ddong-empire-game/screens/…`에 올려 주인님께 보여 줌.

## 7. 빌드·출시 (AAB만, 폰 시험용 APK는 안 만듦)
| 단계 | 방법 |
|---|---|
| 버전 올리기 | `export_presets.cfg` version/code·name + `scripts/app_version.gd VERSION_CODE·VERSION_NAME`(PR로 머지). 지금 124, 다음 125 이상. 폰에 실제로 보인 뒤에만 원격 latest_version_code 올리기 |
| 빌드 | `GODOT=<godot4.7> UPLOAD_KS=<p12> UPLOAD_KS_PASS=<비번> tools/build_play_aab.sh <출력폴더 미리 만들기>/ddong-empire-vX-play.aab` (그래들) |
| 준비물 | Godot 4.7 + 내보내기 템플릿(GitHub 릴리스), JDK 17, Android SDK(sdkmanager: platforms;android-36 · build-tools;36.1.0 · ndk;29.0.14206865), gradle 8.14.3(`GRADLE_DIST_URL=file://`) |
| 흔한 실패 | 처음 내보내기가 import 직후 한 번 실패 → 다시 실행. maven 429 → 재시도 |
| 열쇠 | 업로드 열쇠는 프로젝트 파일 `ddong-empire-game/signing/`(저장소에 절대 넣지 않기). 플레이 앱 서명 사용 |
| 결과물 | 프로젝트 파일 `ddong-empire-game/play-store/`. 업로드는 주인님이 Play Console에서 직접 |
| 플러그인 다시 빌드 | `tools/build_pgs_plugin.sh`, `tools/build_update_plugin.sh` (애드몹 플러그인은 build_android.sh 그래들 빌드에 포함) |

## 8. 작업 습관 (토큰 아끼기)
- 한 번에 한 기능. 큰 파일(survivor_rules 2,500줄, view3d_survivor 2,500줄, story_book 1,600줄)은 `grep -n`으로 함수 위치 찾아 그 부분만 읽기.
- PR: 브랜치 `claude/project-thread-*`, 확인 없이 머지(자동 권한에 막히면 질문).

- 떨어진 아이템 3D 모양·이름표: view3d_survivor.gd `_make_item`·`make_rune`·`_item_label`, 화면 밖 핀 item_nav.gd, 룬 획득 글자 survivor.gd `_on_rune` (2026-12-02). 공격력·방어력 콩: survivor_rules.gd atk_bean·def_bean·bean_atk_mult·bean_def_mult(2026-12-11)

## 똥건 (2026-12-02 [제안])
| 찾는 것 | 위치 |
|---|---|
| 능력치·키트·무기 6개 정의 | survivor_rules.gd HEROES["ddonggun"], HERO_KITS, WEAPONS(headbutt…musclearmor), DMG_LINE |
| 근육 게이지·처치 회복 | survivor_rules.gd `MUSCLE_*` 상수, `muscle_lv`(부위 단계), `muscle_use`(운동량), `muscle_gauge`, `_muscle_fill`, `muscle_next`, `muscle_title`, `_on_kill`, `damage_mult`, `_ar`, 총알 튕김 `_eshots_tick`(이벤트 `deflect`), 커짐 이벤트 `muscle` ; 몸: hero_models.gd `_build_muscle`(머리·몸통·다리 묶음), `set_muscle`, `_muscle_pose`, 옷은 `gear_part`·`gear_on_muscle` ; 연출: view3d_survivor `on_muscle`·`on_deflect` ; 결과 창: survivor.gd `_muscle_badge`, death_portrait `muscle` ; 확인: tests/ddonggun_muscle_shots.gd·ddonggun_muscle_game_shots.gd ; 화면 표시: survivor.gd `muscle_bar`·`muscle_text`(_build_hud/_refresh_hud, 똥건일 때만), 설명은 HEROES.skill(hero_select 세 줄) |
| 스킬 동작 | survivor_rules.gd tick 안 `# 똥건 [제안]` 블록, 똥파리는 flies 블록의 `orbit_flies` |
| 3D 모습·각성 | hero_models.gd `_build_ddonggun`, `_build_god_form` ddonggun |
| 스킬 그림 | icon3d.gd build() 안 headbutt·tackle·pushup·dungfly·mob·musclearmor 전용 그림 |
| 스킬 3D 연출(12-03) | survivor_rules.gd 이벤트 headbutt·shoulder·ring fx pushup → survivor.gd 이벤트 처리 → view3d_survivor.gd on_headbutt·on_shoulder·_pushup_fx(몸 움직임 _lunge) |
| 확인 | tests/survivor_rules_test.gd(똥건 5개), 스킬 캡처 tests/ddonggun_skill_shots.gd, 캡처 도우미 tests/ddonggun_shots.gd·ddonggun_game_shots.gd |

## 똥연 (2026-12-03 [제안], 외계 똥)
| 찾는 것 | 위치 |
|---|---|
| 능력치·키트·통특성·기본 피해 보정·각성·특성 카드·성장 | survivor_rules.gd HEROES["ddongyeon"], HERO_KITS, HERO_INNATE, HERO_POWER(1.9), GOD_INFO, `_god_special`("ddongyeon": UFO 광선 4개), TRAITS["trait_ddongyeon"], HERO_GROWTH |
| 스킬 6개 정의·동작 | WEAPONS(saber·ufo·satellite·stardust·psychic·gravity), `_unique_weapons`의 `# 똥연` 블록, 별 위성은 flies 블록(`orbit_flies`, fkey "satellite"), 중력은 puddle `pull`(puddle 루프), DMG_LINE |
| 룬 | runes.gd `# 똥연` 6줄 |
| 3D 모습·각성·대기 모션 | hero_models.gd `_build_ddongyeon`(가시·왕관·브이 팔·광선검 `_saber`/`_vee`), `_build_god_form` ddongyeon, Gag `_idle` "ddongyeon"(광선검 돌리기→브이) |
| 스킬 그림 | icon3d.gd build() saber·ufo·satellite·stardust·psychic·gravity, `_badge` ddongyeon(보라 배지) |
| 날아가는 모양 | view3d_survivor.gd `_look_mesh` "saberwave"·"star"(테두리 선 없음), LOOK_SIZE |
| 스킬 3D 연출 | on_saber(+fx "saber_swing"), on_drop "ufo"·`_pop_fx` "ufo"(fx "ufo_beam"), on_ring_fx "psychic", puddle style "gravity"(`_build_floor_skill`), 별 위성 모양(set_hero_fx) |
| 확인 | tests/survivor_rules_test.gd(똥연 3개), 캡처 tests/ddongyeon_shots.gd(models·icons·skills·game·idle) |

- 각성 보스 상한: survivor_rules.gd `_boss_awaken_limit` (damage()에서 보스에게만 호출), `awaken_n`, 원격 설정 awaken_boss_cap·awaken_boss_dmg, 시뮬 tests/awaken_boss_sim.gd

| 영웅 해금 무대 조건 | survivor_rules.gd `HEROES[].stage`·`hero_need_stage`·`hero_stage_ok`; remote_config.gd `hero_stage`·switch `hero_stage_lock`; hero_select.gd `_stage_ok`·`_pick`; 확인 tests/hero_stage_lock_test.gd |

| 개그 연출 7가지 | scripts/gags.gd(대사·칭호·`on()`), hero_models.gd Gag `lose`·`cheer`·`surprise`·`_lose_anim`·`_alt`(대기 둘째 판), survivor_rules.gd `fart_blast`(spin_t·hat_off)·`SPIN_TIME`·`outfit_drop_fx`, view3d_survivor.gd `_sync_enemies`(뱅글)·`_hat_fly`·`on_outfit_drop`·`gag_lose/cheer/surprise`, survivor.gd `_boss_quip`·`_add_hero_bubble`·`_finish`(쓰러짐 1.5초)·`_fart_n`·`_taken`(칭호), 원격 설정 switches.gags; 확인 tests/gags_test.gd, 캡처 tests/gags_shots.gd. 새 개그 8가지(2026-12-11): `Gags.more()`·switches.gags_more, survivor.gd `_more_gags`·`_more_cd`(시작·1분·위기)·gem/boss kill/방귀 `_fart_n%5`, loading_screen.gd `_show_tip`(FUNNY_TIPS), daily_ui.gd `_claim_quip`, 캡처 tests/gags_more_shots.gd |
- scripts/art/menu_backdrop.gd: 메뉴 공통 움직이는 배경 (add_child(MenuBackdrop.new())). Cute.glass(): 유리 카드 스타일, Cute._press_anim(): 단추 눌림 애니메이션(style_button이 자동으로 달아요). 처음 화면 꾸밈은 title_screen.gd _soften_title().

## 어려움 난이도 (2026-12-06)
- 저장: `Save.survivor_hard_open()`(10번 무대 클리어, `clear_survivor_stage`가 마지막 무대도 저장), `survivor_hard()`/`set_survivor_hard()`, 어려움 무대 순서 해금 `hard_stages_open()`(저장 키 hard_stages_open, 순위표의 어려움 클리어 기록으로 보정)·`clear_hard_stage(i, count)`(survivor.gd "endless" 이벤트에서 호출), 순위 `survivor_board(stage, hard)`(기록 칸 `hard: true`)
- 규칙: `SurvivorRules.hard`/`set_hard()`/`hard_mult(key)` → 체력·공격력·스폰·똥전·경험치·옷 드랍에 곱함. 룬 드랍은 `Runes.plan_run(..., drop_mult)`
- 화면: `scenes/title/chapter_select.gd` 난이도 단추, `ranking.gd` 난이도 전환, 결과 창 `survivor.gd`
- 순위표: `Leaderboard.board_id/available/submit/load_board(stage, hard)`, ID는 `CloudConfig.BOARD_IDS_HARD`(비면 구글 건너뜀)
- 원격: 숫자 `hard_hp_mult hard_dmg_mult hard_spawn_mult hard_coin_mult hard_xp_mult hard_drop_mult`, 스위치 `hard_mode`
- 테스트: `tests/hard_mode_test.gd`, 화면 캡처 `tests/hard_stage_shots.gd`, 시뮬 `tests/balance_sim.gd -- hard=1`

- 장갑·갑옷 위치(2026-12-06): `hero_models.gd` 의 `_hand_spots(hero)`(영웅별 손 자리, 장갑은 팔 노드에 매닮, hero meta glove_nodes 로 정리)·`_glove_on_hands`·`_armor_spot(hero)`. 새 영웅을 넣으면 `_hand_spots`·`_armor_spot` 에 한 줄 추가. 확인 도우미 tests/glove_shots.gd (인자: 폴더 [h|armor|acc0~2]).

## 사용자 레벨 (2026-12-06)
- scripts/user_level.gd: 경험치→레벨(info), add_xp(똥전 지급), atk_mult/hurt_mult, 옛 기록 보정, 필요량 곡선 바뀔 때 레벨 유지용 한 번 재계산(_rescale). 총 경험치는 [survivor] ulv_xp.
- survivor_rules.gd set_hero 에서 user_atk/user_hurt 를 한 번 읽어 damage_mult·피격 세 곳(일반 접촉, 레이드 링, 보스 스킬)에 곱해요.
- survivor.gd _finish 가 add_xp, _show_result 가 결과 줄·축하(LevelUI). scenes/title/level_ui.gd = 알약·바·축하. 확인 tests/user_level_test.gd, 캡처 tests/user_level_shots.gd. 2026-12-11: LevelUI.effect_text 로 "공격 +N% · 받는 피해 -N%"를 내 이름·나라 창 레벨 카드·결과 창·레벨업 축하에 표시 (user_level_bonus 그대로).

- 처음 화면 아래 작은 단추 줄 `_small_row`(title_screen.gd): `Btn_미션`·`Btn_순위표`·`Btn_쿠폰`·`Btn_설정`. `_open_settings()`가 소리 설정·`Btn_구글저장`·`CloudNote`를 담은 `SettingsPanel` 창을 열어요. 캡처 도우미 tests/title_simple_shots.gd
- 무대 고르기 위쪽 칸: scripts/art/stage_backdrop3d.gd 가 무대(1~10)마다 3D 배경(땅·먼 풍경·무대 장식·하늘 꾸밈)을 그려요 (chapter_select._story_hero_view). 확인 tests/stage_backdrop_shots.gd

## 영어 번역 (2026-12-10 주인님 "영어 번역도 같이")
- 방식: 코드에는 한국어 글을 그대로 두고, 실행 중에 영어로 바꿔 보여줘요. 한국어 글 → 영어는 `assets/i18n/en.json` (약 2,000줄).
- `scripts/i18n.gd` (I18n): `t(s)` 번역, `lang()`/`set_lang()`, 통째로 찾기 → `%d`/`%s` 틀 맞추기 → 조각 찾기 → 줄별 순서. 결과는 캐시.
- `scripts/i18n_translation.gd`: Godot 번역 서버에 "en"으로 등록. Label/Button/RichTextLabel 글은 저절로 번역되고 `label.text`는 한국어 그대로 읽혀요.
- `scripts/lang_boot.gd` (자동 불러오기 `LangBoot`): 켤 때 I18n 준비, 영어면 버튼·한 줄 글씨가 칸보다 길 때 글씨를 줄여 줘요(최소 50%).
- 직접 번역해야 하는 곳(Label이 아닌 곳): `draw_string`·`get_string_size`·Label3D → `Cute.t(...)` / `I18n.t(...)`. 칸 고정 글은 `Cute.fit_width`, `Cute.fit_wrap`, `Cute.fit_size`(영어는 최소 크기 60%).
- 언어 저장: `user://lang.cfg` (클라우드 저장과 별개). 기본은 기기 언어가 한국어면 한국어, 아니면 영어. 설정 창의 `Btn_언어`로 바꾸면 장면을 다시 불러와요.
- 원격 공지: `notice_en`(영어 기기용, 없으면 `notice`).
- 새 글을 넣을 때: 한국어 글을 코드에 쓰고 `tools/i18n/extra.txt`(`한국어|English`) 또는 en_parts에 영어를 더한 뒤 `python3 tools/i18n/build.py`. 확인은 `tests/i18n_test.gd`(한국어 섞임 0, 자리표시자 수 같음)와 `tests/i18n_shots.gd`·`i18n_popups.gd`·`i18n_more_shots.gd`(남은 한국어를 `==> [..]`로 찍음).
- 용어: 똥=Poop, 똥전=Poop Coins, 똥 왕자=Poop Prince. 영웅: Tiny, Zippy, Puffy, Frosty, Rocky, Goldpoo King, Mighty, Cosmo.

| 장난 방귀 강화(2026-12-13 [제안]) | survivor_rules.gd `fart_radius`(공격 범위 능력치 반영, 최대 fart_area_cap)·`fart_blast`(피해 fart_dmg, 방귀 똥 ×fart_gassy_mult), 원격 설정 fart_dmg·fart_gassy_mult·fart_area_cap; 확인 tests/survivor_rules_test.gd |

## 일본어 번역 (2026-12-15 "일본어 번역도 만들어둬")
- 영어와 같은 방식에 표만 하나 더: `assets/i18n/ja.json`(한국어 글 → 일본어, 약 2,500줄). 지금 말의 표 하나만 불러와요(`I18n._load`가 `_lang`을 봐요). `I18n.set_lang("ja")`, `is_ja()`, `is_foreign()`(한국어 아님: 글 길이 맞추기용), `next_lang()`·`lang_button_text()`가 설정 창 단추에서 쓰여요.
- 원본: `tools/i18n/ja.txt`(`한국어 글|日本語`, 줄바꿈 `\n`) → `python3 tools/i18n/build_ja.py` → ja.json. 새 글은 영어 extra.txt와 ja.txt에 **같은 한국어 글**로 둘 다 더하고 `build.py`·`build_ja.py`를 둘 다 돌려요(영어에 있는데 일본어에 없으면 build_ja.py가 알려 줘요).
- 글꼴: Jua에 가나·한자가 없어서 `MPLUSRounded1c-Bold-subset.ttf`(가나·JIS 1수준 한자·번역표 글자)를 `Jua-Regular.ttf.import`의 fallbacks에 넣었어요. 글자를 바꾸면 tests/i18n_test.gd 가 "모든 글자가 글꼴에 있어요"로 확인해요(없으면 부분 집합을 다시 만들어야 해요: `pyftsubset`로 chars 목록 지정).
- `scripts/lang_boot.gd`: 말을 바꿔도 되게 node_added 를 늘 연결, 일본어는 줄바꿈 라벨을 글자 단위로도 접히게(AUTOWRAP_WORD_SMART). `Cute.wrap_lines`는 일본어면 글자 단위. 처음 화면 로고는 `title_logo.gd` `_line_layout_ja`. 원격 공지는 `notice_ja`(없으면 `notice_en`).
- 확인: `tests/i18n_shots.gd`·`i18n_popups.gd`·`i18n_more_shots.gd` 를 `-- <폴더> ja` 로 돌려 캡처와 남은 한국어를 봐요.

## 영웅 x 무대 궁합 (2026-12-13)
survivor_rules.gd `STAGE_AFFINITY`(영웅→{무대번호: 배수})·`STAGE_SHORT`·`affinity()`(레이드·스위치 끔이면 1.0)·`stage_affinity_of`·`affinity_names`. 피해는 `hit` 쪽 `dmg *= affinity()`, 받는 피해 4곳은 `/ affinity()`. 원격 remote_config.gd 스위치 `stage_affinity`·숫자 `affinity_scale`. 표시: survivor_rules.gd `affinity_badge`, chapter_select.gd `AffinityNote`, survivor.gd `affinity_label`·`_on_play_started`, hero_select.gd HeroRow `_draw_stats`, survivor.gd `_intro_pages`. 확인 tests/survivor_rules_test.gd 맨 앞.
survivor_rules.gd `STAGE_AFFINITY`(영웅→{무대번호: 배수})·`STAGE_SHORT`·`affinity()`(레이드·스위치 끔이면 1.0)·`stage_affinity_of`·`affinity_names`. 피해는 `hit` 쪽 `dmg *= affinity()`, 받는 피해 4곳은 `/ affinity()`. 원격 remote_config.gd 스위치 `stage_affinity`·숫자 `affinity_scale`. 표시: hero_select.gd HeroRow `_draw_stats`, survivor.gd `_intro_pages`. 확인 tests/survivor_rules_test.gd 맨 앞.

## 수집 (2026-12-13 [제안], 오빠 "죄다 넣어줘")
| 찾는 것 | 위치 |
|---|---|
| 수집 화면(탭: 도감·…) | scenes/title/collection_ui.gd(`_sections()`에 한 줄 + `_build_xxx`로 탭 추가), 스테이지 선택 화면 맨 아래 `Btn_수집`(chapter_select.gd, 뒤로가기 옆; 처음 화면에서는 뺌), 캐릭터 고르기 `모양` 단추는 hero_select.gd `_open_skin`+scenes/survivor/skin_ui.gd(`SkinUI.open`, 수집 화면의 `SkinCard`·`HeroPreview` 재사용), 확인 tests/hero_skin_shots.gd |
| 도감 | scripts/codex.gd(`entries()` 57칸, `state`, `record_run`, 보상 원격 codex_coin_minion/mid/final/raid, 스위치 codex), 칸 id는 survivor_rules.gd `codex_id()`·`codex_seen`(spawn_enemy/_on_kill), 판 끝 survivor.gd `_finish`가 기록해 결과 창에 알림, 저장은 save.cfg [codex] |
| 도감 3D 모형 | scripts/view3d/codex_models.gd (`make_view` 한 칸씩 UPDATE_ONCE, 못 만난 똥은 어두운 그림자). 새 수집 그림도 이 방식으로 3D |
| 확인·캡처 | tests/codex_test.gd, tests/collection_shots.gd |
- 무대 전용 옷(2026-12-13 수집 2/6 [제안]): survivor_rules.gd EQUIP의 `tstage`·`theme` 항목(영웅당 10벌, 칸마다 2벌, id `칸_t무대번호_영웅`), `is_theme_outfit()`, `outfit_source()`="t무대번호"(그 무대 마지막 보스만 떨굼, 원격 outfit_p_theme), 모양 hero_models.gd `_theme_gear`(모자·신발·목걸이, 장갑·갑옷은 col 공통), 수집 화면 '옷' 탭(collection_ui.gd `_build_outfits`, 영웅별 3D 모습·칸별 진행률), 캡처 tests/theme_outfit_shots.gd. 지옥(어려움) 전용 옷은 `hard` 항목이라 따로 유지.


## 지옥 난이도 (2026-12-13)
- 규칙: `survivor_rules.gd` `hell`·`set_hard(on, on_hell)`·`diff()`(0/1/2), `hard_mult(key)`가 지옥이면 `hell_*` 값을 읽음 (hard_hp_mult → hell_hp_mult).
- 저장: `save_data.gd` `survivor_hell_open()`·`survivor_hell()`·`set_survivor_hell()`·`hell_stages_open()`·`clear_hell_stage()`·`diff_stages_open()`, 기록 `hell: true`(보드 키 접두 `x`), `survivor_board(stage, hard, hell)`.
- 룬: `runes.gd` `is_hell()`·`HELL_VALUES`·`hell_odds()`, `plan_run(..., hard, hell)`.
- 화면: `chapter_select.gd`(난이도 단추 셋), `ranking.gd`(난이도 돌려보기), `view3d_survivor.gd`(검붉은 안개).
- 서버 순위표: `rank.gd`의 난이도 인자가 int(0/1/2), `tools/rank-server/Code.gs`가 hard=2 처리 (고치면 Apps Script는 "새 배포"가 아니라 "새 버전").
- 부적 15가지(2026-12-13 수집 3/6 [제안]): charms.gd ORDER·DATA(새 9가지는 `fx` 능력치 + 미션 카운터 key/need, 목표는 x charm_mission_mult), survivor_rules.gd `STAT_CHARMS`(charms.gd fx와 같아야 함, tests/charms_test가 확인)·`apply_charm`이 `_add_fx`, 원격 charm_stat_mult, 3D 모양 charm_models.gd, 캡처 tests/charms15_shots.gd
- 배지(2026-12-13 수집 4/6 [제안]): scripts/badges.gd(`GROUPS` 11종 x 동·은·금 = 33개, `metric(key)`가 칭호 카운터·도감·옷·부적·사용자 레벨·무대 진행을 읽음, `check_new()`는 판 끝(survivor.gd _finish)에서 새 배지 저장·알림, `showcase()`·`toggle_show()` 진열대 3개, 저장 [badges]), 3D 메달 scripts/view3d/badge_models.gd(`make_view`), 수집 '배지' 탭·진열대 scenes/title/collection_ui.gd(`_build_badges`), 프로필 진열 scenes/title/profile.gd(BadgeShelf), 스위치 badges, 확인 tests/badges_test.gd, 캡처 tests/badge_shots.gd
- 무대 스티커(2026-12-13 수집 5/6 [제안]): scripts/stickers.gd(무대 10 x 3개 x 난이도 3 = 90개, `record_run`이 판 끝에 survivor.gd `_finish`에서 불림, 조건은 클리어·`kill_need`마리·중간 보스 4마리(rules `codex_seen`의 b무대_종류==2), 저장 [stickers] "s무대_난이도_번호"), 3D 모양 scripts/view3d/sticker_models.gd, 수집 '스티커' 탭(collection_ui.gd StickerRow), 무대 고르기 안내 상자의 '스티커 n/3'(chapter_select.gd), 스위치 stickers, 확인 tests/stickers_test.gd·캡처 tests/badge_shots.gd
- 똥 모양 스킨(2026-12-13 수집 6/6 [제안]): scripts/skins.gd(`LIST` 18개 = 몸 색 12 + 장식 6, 등급·`roll(src,have,rng)` 드랍·`odds_lines()` 확률 공개·영웅마다 색 1+장식 1 `toggle`, 몸 색 `fx`(2026-12-15: `color_fx(hid)`·`fx_text`·원격 skin_fx_mult, 판 시작 survivor.gd → rules.apply_skin_fx), 저장 [skins], 금똥왕은 제외 `NO_SKIN`), 영웅 3D 적용 hero_models.gd `make()`가 HeroPoop `skin_color/skin_cols/skin_deco` 설정 → `_ready`에서 색·`SkinModels.deco`, 장식 모양·미리보기 scripts/view3d/skin_models.gd, 드랍 survivor_rules.gd `_skin_drop`(보스 처치 때 옷과 따로 굴림, `skin_have`·`skins_got`)·survivor.gd가 판 끝에 `Skins.grant`, 수집 '모양' 탭 collection_ui.gd(`_build_skins`, 영웅 ◀▶ 미리보기), 원격 skin_p_mid·skin_p_final·switch skins, 확인 tests/skins_test.gd·캡처 tests/skin_shots.gd
- 원거리 탄 보이기(2026-12-13): view3d_survivor.gd `_sync_eshots` — 탄을 2.6배 크게, 노란 반투명 윤곽 빛 껍질+주황 빛 몸+하얀 속+꼬리 3D, 숨쉬듯 커졌다 작아짐
- 쏘는 적 표시(2026-12-13): view3d_survivor.gd `_aim_mark/_aim_cleanup` — 겨누는(wind>0) 원거리 똥 머리 앞에 금빛 3D 활+시위+화살, 포격 똥은 대포통, 머리 위 깜빡이는 빨간 구슬. 예고 줄은 가늘게(r 5)·길이 560. 캡처 tests/archer_boss_shots.gd

- scripts/collection_bonus.gd: 수집 보유 효과(도감 공격·배지 방어·스티커 똥전·모양 경험치). survivor_rules set_hero가 읽고, scenes/title/collection_ui.gd _show_bonus()가 합계 창을 그려요.

- 별·다른 영웅 드랍(2026-12-15): survivor_rules.gd `STAR_FX`·`STAR_TIER_FX`·`apply_equip(ids, levels, stars)`·`use_star_revive`·`outfit_pool_other`·`outfit_dups`, runes.gd `STAR_FX`·`legend_stars`·`plan_run`·`pick_up`, scripts/star_badge.gd(별 그림·`hero_boost`), 저장 `eq_dup_<id>`, 옷장 별(wardrobe.gd EquipRow), 룬 주머니(rune_ui.gd StarMark). 설명 docs/stars.md, 확인 tests/other_drop_test.gd, 캡처 tests/outfit_star_shots.gd.
| 각성 영웅별 연출 | view3d_survivor.gd `GOD_COL`·`_god_bit_node(hid)`(영웅별 3D 조각)·`GOD_BIT_MOVE`(중력·빙글·수명)·`_god_bit`·`_god_muzzle`(스킬이 나가는 순간, 새 shot에 `god_seen` 표시)·`_god_accent`(터짐)·`_god_wave_fx`(각성 시작 충격, fx kind `godwave`/`drift`). 영웅 추가 시 두 곳에 모양 넣기. 광역 소리 survivor.gd `"ring"` 이벤트. 확인 tests/awaken_wave_shots.gd |
| 진화 스킬 모양 | survivor_rules.gd `_shoot`에서 진화 무기면 `sh.evo`, `_evo_flush`(무기별 pop/ring/drop 이벤트에 `evo`), `_drop`·`_land_drops`도 evo 전달. view3d_survivor.gd `_evo_shell`(`_evo_shell_mesh` 금빛 가시 날개 MultiMesh, 날아가는 진화 스킬 둘레)·꼬리 금빛·`on_evo_mark`(범위 진화 터짐의 금빛 가시 별). survivor.gd "ring"/"pop" 이벤트에서 호출. 확인 tests/evo_look_shots.gd |

## 펫 (2026-12-19 아드님 아이디어 [제안])
| 찾는 것 | 위치 |
|---|---|
| 데이터·뽑기·저장 | scripts/pets.gd: `LIST`(8종, 등급·효과 fx), `GRADE_W`(55/30/12/3), `roll`·`grant`(새 펫 Lv1·중복 Lv+1·최고 Lv5면 똥전 환급)·`pull_paid`·`pull_ad`·`ad_left`·`equipped`·`toggle`·`fx()`(Lv 배수 1+0.25×(Lv-1) × 원격 pet_fx_mult)·`odds_lines`. 저장 save.cfg [pets] lv_<id>·equipped·ad_date·ad_n |
| 창 | scenes/survivor/pet_ui.gd `PetUI.open(parent)` (뽑기 두 단추·확률 보기·결과 창·펫 카드 `PetCard`), 열기 단추 chapter_select.gd `Btn_펫`(뒤로가기·펫·수집 세 칸) |
| 3D 모양 | scripts/view3d/pet_models.gd `make(id)`·`make_view(id, size, known)`, 날개는 root meta "wings" |
| 판 안 | survivor.gd가 `rules.apply_skin_fx(Pets.fx())`로 능력치 더하고 `view3d.set_pet(Pets.equipped())`, 따라다님 view3d_survivor.gd `set_pet`·`_pet_follow` |
| 원격 | 스위치 `pets`, 숫자 pet_cost(600)·pet_ad_daily(1)·pet_max_refund(300)·pet_fx_mult, 광고 자리 "pet"(ads.gd PLACES, ad_config.gd 공통 단위) |
| 확인 | tests/pets_test.gd, 캡처 tests/pet_shots.gd (-- 폴더 [ko/en/ja]) |
새 펫: Pets.LIST + pet_models.gd `make` 분기 + i18n 이름(extra.txt·ja.txt).
- 스킬 몸동작·임팩트(2026-12-22): view3d_survivor.gd `_cast()`·`_step_cast()`(영웅별 용수철 `CAST_FEEL`), 투사체 꼬리 `_streaks`, 맞는 순간 `_hit_star()`, 맞은 적 눌림 `_put_hit()`. 가장자리 매끈하게(MSAA 2x)는 power_saver.gd `apply()`에서 절전·효과 줄이기면 끔. 연속 장면 캡처 tests/skill_motion_shots.gd
- 영웅 걷기·대기(2026-12-23): hero_models.gd HeroPoop `WALK`(영웅별 걸음 빠르기·통통·뒤뚱·숙임·눌림), `walk`(0 대기~1 걷기)로 섞음. 동작이 바뀔 때는 Gag `_smooth()`가 이어 줌. 똥 왕자는 prince_3d.gd `walk`. 끊김 검사 tests/hero_motion_test.gd, 연속 장면 캡처 tests/hero_motion_shots.gd
