extends "res://scenes/survivor/survivor_rules.gd"
## 룬 점검용: 룬 효과가 스킬마다 실제로 불리는지 세어요 (tests/rune_matrix_test.gd가 써요)
var hit_calls := {}
var giant_calls := {}
var peak_shots := {}
var peak_pierce := {}
var fires := {}


func _ar() -> float:
	if _rune(_src, "giant") > 0.0:
		giant_calls[_src] = int(giant_calls.get(_src, 0)) + 1
	return super._ar()


func _rune_on_hit(e: Dictionary, amount: float, ev: Array, sid: String) -> void:
	hit_calls[sid] = int(hit_calls.get(sid, 0)) + 1
	super._rune_on_hit(e, amount, ev, sid)


func _rune_shots() -> void:
	super._rune_shots()
	var cnt := {}
	for sh in shots:
		var s := String(sh.get("src", ""))
		cnt[s] = int(cnt.get(s, 0)) + 1
		peak_pierce[s] = maxi(int(peak_pierce.get(s, 0)), int(sh.pierce))
	for s in cnt:
		peak_shots[s] = maxi(int(peak_shots.get(s, 0)), int(cnt[s]))


func _ready_weapon(id: String, base: float, delta: float) -> bool:
	var ok: bool = super._ready_weapon(id, base, delta)
	if ok:
		fires[id] = int(fires.get(id, 0)) + 1
	return ok
