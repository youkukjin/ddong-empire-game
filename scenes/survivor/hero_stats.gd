extends RefCounted
## 캐릭터 고르기 화면에 보여 주는 능력치·전투력 (2026-12-11 주인님 "캐릭터 고를 때 전투력 표시, 공격력 방어력도 다 보이게").
## 실제 판을 시작할 때(survivor.gd)와 같은 순서로 규칙 객체를 꾸며서 읽어요. 그래서 화면 숫자 = 게임 계산이에요.
## 전투력 = 시작 스킬 전투력(Lv5 한 방 피해 x (1+강화x5%) x 10, 끼운 룬 % 더함, docs/skill-attack-types.md) x 공격 배수(damage_mult)
const Save := preload("res://scripts/save_data.gd")
const Rules := preload("res://scenes/survivor/survivor_rules.gd")
const Runes := preload("res://scenes/survivor/runes.gd")
const Charms := preload("res://scenes/survivor/charms.gd")
const Titles := preload("res://scripts/titles.gd")


## {hp, atk(%), def(받는 피해 줄임 %), area(%), speed_atk(공격 속도 %), crit(%), move(%), power(전투력)}
static func of(hid: String) -> Dictionary:
	var r := Rules.new()
	r.set_hero(hid)
	r.apply_hero_level(Save.hero_level(hid))
	r.apply_hero_star(Save.hero_star(hid))
	var eq: Array = []
	var eq_lv := {}
	var eq_star := {}
	for slot in Rules.EQUIP_SLOTS:
		var eid := Save.equipped(slot, hid)
		if eid != "" and Save.equip_owned(eid):
			eq.append(eid)
			eq_lv[eid] = Save.equip_level(eid)
			eq_star[eid] = Save.equip_dup(eid)
	r.apply_equip(eq, eq_lv, eq_star)
	r.apply_title(Titles.current_fx(), Titles.power())
	r.apply_charm(Charms.equipped(hid))
	var atk: float = r.damage_mult() * Remote_num("hero_dmg_mult")
	var wid := String(Rules.HEROES[hid].weapon)
	var rp := Runes.power_pct(hid, wid)
	var base := Rules.skill_power(wid, Save.skill_level(hid, wid), Save.skill_star(hid, wid)) * (100 + rp) / 100
	return {
		"hp": int(round(r.max_hp)),
		"atk": int(round(atk * 100.0)),
		"def": int(round((1.0 - maxf(0.4, 1.0 - r.bonus.armor) * r.user_hurt) * 100.0)),
		"area": int(round(r.bonus.area * 100.0)),
		"rate": int(round(100.0 / maxf(r.bonus.cool, 0.01))),
		"crit": int(round(r.crit_chance() * 100.0)),
		"move": int(round(r.bonus.speed * 100.0)),
		"power": int(round(float(base) * atk)),
	}


static func Remote_num(k: String) -> float:
	return preload("res://scripts/remote_config.gd").num(k)
